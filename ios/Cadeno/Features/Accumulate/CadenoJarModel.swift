import Foundation

/// 玻璃罐时间维度：本月 / 今年 / 全部。
enum JarPeriod: String, CaseIterable, Identifiable, Hashable, Sendable {
    case month = "本月"
    case year = "今年"
    case all = "全部"

    var id: String { rawValue }
}

/// 玻璃罐合并 / 拆分模式：既能将所有心情笑脸与习惯球合并进一个大玻璃罐，也能一键拆分为独立罐。
enum JarFilterScope: Hashable, Sendable {
    case combined         // 全部合并大罐（心情笑脸 + 全部习惯）
    case moodOnly         // 仅心情笑脸罐
    case habitsOnly       // 仅全部习惯总罐
    case tracker(UUID)    // 单个习惯/追踪器专属罐
}

/// 罐内球体的视觉样式键（用于离屏渲染缓存与按比例展示）。
enum JarOrbStyle: Hashable, Sendable {
    case mood(MoodLevel)
    case tracker(id: UUID, colorHex: String, symbol: String, name: String)

    var sortKey: String {
        switch self {
        case let .mood(level): "0-\(level.rawValue)"
        case let .tracker(id, _, _, _): "1-\(id.uuidString)"
        }
    }
}

/// 单项分布明细（用于点击罐顶统计胶囊弹出的液态玻璃分布卡）。
struct JarBreakdownItem: Identifiable, Hashable, Sendable {
    let id: String
    let style: JarOrbStyle
    let title: String
    let count: Int
    let costAmount: Double
    let isMood: Bool
}

/// 完整构建好的一罐统计与球列表。
struct CadenoJarData: Equatable, Sendable {
    let totalCount: Int
    let moodCount: Int
    let habitCount: Int
    let items: [JarBreakdownItem]
    let countsByStyle: [JarOrbStyle: Int]

    var isEmpty: Bool { totalCount == 0 }

    /// 按数量降序返回前 N 种球外观，用于罐顶胶囊里的微缩彩球点。
    func topStyles(limit: Int = 3) -> [JarOrbStyle] {
        items.prefix(limit).map(\.style)
    }

    /// 展开为稳定打散后的渲染球数组（超过容量上限时按最大余数法等比例示意）。
    func orbs(limit: Int) -> [JarOrbStyle] {
        let total = totalCount
        let visible = min(limit, total)
        guard visible > 0, total > 0 else { return [] }

        let shares = countsByStyle.map { style, count in
            let scaled = count * visible
            return (style: style, whole: scaled / total, remainder: scaled % total)
        }.sorted { lhs, rhs in
            if lhs.remainder == rhs.remainder { return lhs.style.sortKey < rhs.style.sortKey }
            return lhs.remainder > rhs.remainder
        }

        let extras = visible - shares.reduce(0) { $0 + $1.whole }
        var result: [JarOrbStyle] = []
        result.reserveCapacity(visible)
        for (index, share) in shares.enumerated() {
            let count = share.whole + (index < extras ? 1 : 0)
            result.append(contentsOf: repeatElement(share.style, count: count))
        }

        // 确定性打散：同一数据切回同一视图，罐内彩球与笑脸混排顺序完全一致
        var seed: UInt64 = 1
        for index in result.indices.dropFirst().reversed() {
            seed = 6364136223846793005 &* seed &+ 1
            result.swapAt(index, Int((seed >> 32) % UInt64(index + 1)))
        }
        return result
    }
}

/// 玻璃罐数据汇总与动态球径计算引擎（纯函数，可直接单测）。
enum CadenoJarBuilder {

    /// 单罐实时物理碰撞展示上限（真实总数不受此限制）。
    static let displayLimit = 360
    /// 球少时保持饱满大球，让矢量笑脸与习惯图标清晰可爱。
    static let maxDiameter = 46.0
    /// 球极多时的最小球径，仍保证笑脸五官与图标清晰辨识。
    static let minDiameter = 14.0

    static func build(document: ScheduleDocument,
                      scope: JarFilterScope,
                      period: JarPeriod,
                      focusedMonthKey: String,
                      focusedYear: Int) -> CadenoJarData {
        let yearPrefix = String(format: "%04d-", focusedYear)
        func matchesPeriod(_ dateKey: String) -> Bool {
            switch period {
            case .month: dateKey.hasPrefix(focusedMonthKey)
            case .year: dateKey.hasPrefix(yearPrefix)
            case .all: true
            }
        }

        var countsByStyle: [JarOrbStyle: Int] = [:]
        var moodCounts: [MoodLevel: Int] = [:]
        var trackerCounts: [UUID: Int] = [:]
        var trackerCosts: [UUID: Double] = [:]
        var totalMood = 0
        var totalHabit = 0

        let includeMood: Bool = switch scope {
        case .combined, .moodOnly: document.enabledModules.moodJar
        case .habitsOnly, .tracker: false
        }

        let targetTrackerID: UUID? = switch scope {
        case let .tracker(id): id
        default: nil
        }

        let includeHabits: Bool = switch scope {
        case .combined, .habitsOnly, .tracker: document.enabledModules.trackers
        case .moodOnly: false
        }

        // 1. 心情笑脸球
        if includeMood {
            for moment in document.moodMoments where matchesPeriod(moment.dateKey) {
                let style = JarOrbStyle.mood(moment.mood)
                countsByStyle[style, default: 0] += 1
                moodCounts[moment.mood, default: 0] += 1
                totalMood += 1
            }
        }

        // 2. 习惯与万能追踪球（打卡/计数/计时每条记录 1 颗；数值型按日聚合每天 1 颗防止刷屏）
        if includeHabits {
            let trackerMap = Dictionary(uniqueKeysWithValues: document.trackers.map { ($0.id, $0) })
            var metricDaysSeen: Set<String> = []

            for log in document.trackerLogs where matchesPeriod(log.dateKey) {
                if let targetTrackerID, log.trackerId != targetTrackerID { continue }
                guard let tracker = trackerMap[log.trackerId], !tracker.isArchived else { continue }

                if tracker.mode == .metric {
                    let dayToken = "\(tracker.id.uuidString)|\(log.dateKey)"
                    guard metricDaysSeen.insert(dayToken).inserted else { continue }
                }

                let style = JarOrbStyle.tracker(id: tracker.id,
                                                colorHex: tracker.colorHex,
                                                symbol: tracker.iconName,
                                                name: tracker.name)
                countsByStyle[style, default: 0] += 1
                trackerCounts[tracker.id, default: 0] += 1
                if let cost = log.costAmount, cost > 0 {
                    trackerCosts[tracker.id, default: 0] += cost
                }
                totalHabit += 1
            }
        }

        var items: [JarBreakdownItem] = []
        for level in MoodLevel.allCases {
            if let count = moodCounts[level], count > 0 {
                items.append(JarBreakdownItem(
                    id: "mood-\(level.rawValue)",
                    style: .mood(level),
                    title: level.label,
                    count: count,
                    costAmount: 0,
                    isMood: true
                ))
            }
        }
        for tracker in document.activeTrackers {
            if let count = trackerCounts[tracker.id], count > 0 {
                items.append(JarBreakdownItem(
                    id: "tracker-\(tracker.id.uuidString)",
                    style: .tracker(id: tracker.id, colorHex: tracker.colorHex, symbol: tracker.iconName, name: tracker.name),
                    title: tracker.name,
                    count: count,
                    costAmount: trackerCosts[tracker.id, default: 0],
                    isMood: false
                ))
            }
        }
        items.sort { lhs, rhs in
            if lhs.count == rhs.count { return lhs.style.sortKey < rhs.style.sortKey }
            return lhs.count > rhs.count
        }

        return CadenoJarData(
            totalCount: totalMood + totalHabit,
            moodCount: totalMood,
            habitCount: totalHabit,
            items: items,
            countsByStyle: countsByStyle
        )
    }

    // MARK: - 动态球径几何算法（与 lottery-ios JarBuilder 同源）

    /// 估算给定球径在圆角罐体内六角错列可容纳的球槽数，并在顶部预留呼吸留白。
    static func slots(diameter: Double, width: Double, height: Double, corner: Double = 30) -> Int {
        guard diameter > 0, width > 0, height > 0 else { return 0 }
        let columns = Int(width / diameter)
        let pileHeight = height - max(12, diameter * 0.9)
        guard columns > 0, pileHeight >= diameter else { return 0 }
        let rowHeight = diameter * sqrt(3) / 2
        let rows = 1 + Int((pileHeight - diameter) / rowHeight)
        let curvedRows = min(rows, Int(ceil(corner / rowHeight)))
        let cornerLoss = curvedRows * 2 * Int(ceil(corner / diameter))
        return max(0, rows * columns - rows / 2 - cornerLoss)
    }

    static func capacity(width: Double, height: Double, corner: Double = 30) -> Int {
        min(displayLimit, max(1, slots(diameter: minDiameter, width: width, height: height, corner: corner)))
    }

    /// 随球数动态平滑缩放球径：球少饱满圆润、球多自然收细铺满整罐不溢出。
    static func radius(count: Int, width: Double, height: Double, corner: Double = 30) -> Double {
        guard count > 0, width > 0, height > 0 else { return 0 }
        let largest = min(maxDiameter, width * 0.24, height * 0.24)
        var diameter = largest
        while diameter > minDiameter && slots(diameter: diameter, width: width, height: height, corner: corner) < count {
            let next = max(minDiameter, diameter * 0.91)
            if slots(diameter: next, width: width, height: height, corner: corner) >= displayLimit {
                var low = next, high = diameter
                for _ in 0..<12 {
                    let mid = (low + high) / 2
                    if slots(diameter: mid, width: width, height: height, corner: corner) >= displayLimit {
                        low = mid
                    } else {
                        high = mid
                    }
                }
                return low / 2
            }
            if abs(next - diameter) < 0.01 { break }
            diameter = next
        }
        return diameter / 2
    }
}
