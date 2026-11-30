import Foundation

/// 洞察仪表盘纯聚合引擎：四维生活节律评分环、年度热力图、气泡占比、波浪时长趋势与跨维度洞察。
enum InsightsEngine {

    // MARK: - 四维生活节律评分环

    struct RhythmDimension: Identifiable, Hashable, Sendable {
        let id: String
        let title: String
        let score: Int        // 0...100
        let colorHex: String
        let symbol: String
        let caption: String
    }

    struct RhythmScore: Hashable, Sendable {
        let overall: Int      // 0...100
        let delta: Int        // 较上月变化
        let dimensions: [RhythmDimension]
    }

    static func rhythmScore(year: Int, month: Int, document: ScheduleDocument, today: String) -> RhythmScore {
        let current = computeRawDimensions(year: year, month: month, document: document, today: today)
        let prevIndex = year * 12 + month - 1
        let prev = computeRawDimensions(year: prevIndex / 12, month: prevIndex % 12, document: document, today: today)
        let currentAvg = current.isEmpty ? 0 : Int((Double(current.map(\.score).reduce(0, +)) / Double(current.count)).rounded())
        let prevAvg = prev.isEmpty ? currentAvg : Int((Double(prev.map(\.score).reduce(0, +)) / Double(prev.count)).rounded())
        return RhythmScore(overall: currentAvg, delta: currentAvg - prevAvg, dimensions: current)
    }

    private static func computeRawDimensions(year: Int, month: Int, document: ScheduleDocument, today: String) -> [RhythmDimension] {
        let monthKey = ScheduleCalendar.monthKey(year: year, month: month)
        let daysInMonth = ScheduleCalendar.daysInMonth(year: year, month: month)
        let elapsedDays = elapsedDaysInMonth(year: year, month: month, today: today, totalDays: daysInMonth)

        // 1. 工作负荷平衡（排班开启看工时均衡度，关闭则看日程完成率）
        let workScore: Int
        let workCaption: String
        if document.enabledModules.shifts {
            let rm = ReportingMonth(year: year, month: month)
            let monthRecs = document.records(inMonth: rm)
            let workRecs = WorkHours.workRecords(document, in: monthRecs)
            let planned = workRecs.reduce(0.0) { $0 + $1.hours }
            let basic = max(1, WorkHours.target(document, months: [rm]))
            let ratio = planned / basic
            if workRecs.isEmpty {
                workScore = 70
                workCaption = "本月尚无排班"
            } else if ratio <= 1.05 {
                workScore = min(96, Int((82 + (1.0 - abs(1.0 - ratio)) * 14).rounded()))
                workCaption = String(format: "工时占比 %.0f%%", ratio * 100)
            } else {
                // 超负荷适度扣分，提醒关注恢复
                workScore = max(45, Int((90 - (ratio - 1.05) * 80).rounded()))
                workCaption = String(format: "负荷偏高 %.0f%%", ratio * 100)
            }
        } else {
            let monthPrefix = monthKey
            let completed = document.events.flatMap(\.completions).filter { $0.hasPrefix(monthPrefix) }.count
            workScore = min(95, 65 + completed * 5)
            workCaption = "已完成 \(completed) 项日程"
        }

        // 2. 身体活力（运动计时 / 喝水 / 早睡打卡活跃天数）
        let vitalityIds = Set(document.activeTrackers.filter {
            $0.iconName.contains("run") || $0.iconName.contains("drop") || $0.iconName.contains("moon")
                || $0.name.contains("健身") || $0.name.contains("运动") || $0.name.contains("早睡") || $0.name.contains("喝水")
        }.map(\.id))
        let vitalityDays = Set(document.trackerLogs.filter {
            $0.dateKey.hasPrefix(monthKey) && (vitalityIds.isEmpty || vitalityIds.contains($0.trackerId))
        }.map(\.dateKey)).count
        let vitalityScore = elapsedDays > 0 ? min(100, Int((Double(vitalityDays) / Double(max(1, elapsedDays)) * 100).rounded())) : 60
        let vitalityCaption = "活跃 \(vitalityDays) 天"

        // 3. 成长投入（学习/专注/阅读类追踪时长与次数）
        let growthTrackers = document.activeTrackers.filter {
            $0.mode == .timer || $0.name.contains("学习") || $0.name.contains("专注") || $0.name.contains("阅读")
        }
        let growthIds = Set(growthTrackers.map(\.id))
        let growthLogs = document.trackerLogs.filter { $0.dateKey.hasPrefix(monthKey) && growthIds.contains($0.trackerId) }
        let timerHours = growthLogs.filter { log in
            document.tracker(log.trackerId)?.mode == .timer
        }.reduce(0.0) { $0 + $1.value / 3600.0 }
        let growthDays = Set(growthLogs.map(\.dateKey)).count
        let growthScore = min(100, Int((Double(growthDays) / Double(max(1, elapsedDays)) * 65 + min(35, timerHours * 2.5)).rounded()))
        let growthCaption = timerHours > 0 ? String(format: "专注 %.1fh", timerHours) : "记录 \(growthDays) 天"

        // 4. 情绪温度（当月心情球均分折算 0...100）
        let monthMoods = document.moodMoments.filter { $0.dateKey.hasPrefix(monthKey) }
        let moodScore: Int
        let moodCaption: String
        if monthMoods.isEmpty {
            moodScore = 72
            moodCaption = "待投心情球"
        } else {
            let avg = monthMoods.reduce(0.0) { $0 + $1.mood.score } / Double(monthMoods.count)
            moodScore = max(20, min(100, Int((avg / 5.0 * 100).rounded())))
            moodCaption = String(format: "均温 %.1f/5 · %d 颗", avg, monthMoods.count)
        }

        return [
            RhythmDimension(id: "work", title: "工作负荷", score: workScore, colorHex: "#007AFF", symbol: "briefcase.fill", caption: workCaption),
            RhythmDimension(id: "vitality", title: "身体活力", score: vitalityScore, colorHex: "#34C759", symbol: "figure.run", caption: vitalityCaption),
            RhythmDimension(id: "growth", title: "成长投入", score: growthScore, colorHex: "#5856D6", symbol: "book.fill", caption: growthCaption),
            RhythmDimension(id: "mood", title: "情绪温度", score: moodScore, colorHex: "#FFB020", symbol: "sun.max.fill", caption: moodCaption),
        ]
    }

    private static func elapsedDaysInMonth(year: Int, month: Int, today: String, totalDays: Int) -> Int {
        guard let parts = ScheduleCalendar.components(from: today) else { return totalDays }
        if year < parts.year || (year == parts.year && month < parts.month) { return totalDays }
        if year == parts.year && month == parts.month { return max(1, parts.day) }
        return 1
    }

    // MARK: - Edoku 风格年度活跃热力图

    enum HeatmapFilter: String, CaseIterable, Identifiable, Sendable {
        case all = "全部"
        case trackers = "追踪"
        case mood = "心情"
        case shifts = "排班"
        var id: String { rawValue }
    }

    struct HeatmapDay: Identifiable, Hashable, Sendable {
        let dateKey: String
        let intensity: Int    // 0...4
        var id: String { dateKey }
    }

    /// 生成指定年份（或过去 20 周紧凑网格）的活跃热力数据。
    static func heatmapDays(endingAt today: String, weeks: Int = 20, filter: HeatmapFilter, document: ScheduleDocument) -> [HeatmapDay] {
        guard let endNum = DayNumber.of(today) else { return [] }
        // 对齐到本周周日，让每列都是周一到周日 7 格
        let weekday = ScheduleCalendar.weekdayIndex(today)
        let gridEnd = endNum + (6 - weekday)
        let totalCells = weeks * 7
        let gridStart = gridEnd - totalCells + 1

        // 预建每日计数字典，避免 O(N*M)
        var trackerCountByDay: [String: Int] = [:]
        for log in document.trackerLogs { trackerCountByDay[log.dateKey, default: 0] += 1 }
        var moodByDay: [String: Int] = [:]
        for m in document.moodMoments { moodByDay[m.dateKey, default: 0] += 1 }
        var shiftWorkByDay: Set<String> = []
        for rec in document.records where rec.planned {
            if let s = document.shift(rec.shiftId), s.countsAsWork && !s.isRest {
                shiftWorkByDay.insert(rec.date)
            }
        }

        return (gridStart...gridEnd).map { num in
            let key = DayNumber.key(num)
            guard num <= endNum else { return HeatmapDay(dateKey: key, intensity: 0) }
            let raw: Int
            switch filter {
            case .all:
                raw = trackerCountByDay[key, default: 0] + moodByDay[key, default: 0] + (shiftWorkByDay.contains(key) ? 1 : 0)
            case .trackers:
                raw = trackerCountByDay[key, default: 0]
            case .mood:
                raw = moodByDay[key, default: 0] * 2
            case .shifts:
                raw = shiftWorkByDay.contains(key) ? 3 : 0
            }
            let level = min(4, raw)
            return HeatmapDay(dateKey: key, intensity: level)
        }
    }

    // MARK: - 情绪与事件占比气泡球

    struct BubbleItem: Identifiable, Hashable, Sendable {
        let id: String
        let title: String
        let valueLabel: String
        let weight: Double
        let colorHex: String
        let symbol: String
    }

    static func moodBubbles(monthKey: String, document: ScheduleDocument) -> [BubbleItem] {
        let moods = document.moodMoments.filter { $0.dateKey.hasPrefix(monthKey) }
        guard !moods.isEmpty else { return [] }
        var counts: [MoodLevel: Int] = [:]
        for m in moods { counts[m.mood, default: 0] += 1 }
        return MoodLevel.allCases.compactMap { level in
            guard let c = counts[level], c > 0 else { return nil }
            return BubbleItem(id: "mood-\(level.rawValue)",
                              title: level.shortLabel,
                              valueLabel: "\(c) 次",
                              weight: Double(c),
                              colorHex: level.colorHex,
                              symbol: level.symbol)
        }.sorted { $0.weight > $1.weight }
    }

    static func trackerBubbles(monthKey: String, document: ScheduleDocument) -> [BubbleItem] {
        document.activeTrackers.compactMap { tracker in
            let summary = TrackerEngine.monthSummary(for: tracker, monthKey: monthKey, in: document.trackerLogs)
            guard summary.totalCount > 0 else { return nil }
            let weight: Double = tracker.mode == .timer ? max(1, summary.totalValue / 1800.0) : Double(summary.totalCount)
            return BubbleItem(id: "trk-\(tracker.id.uuidString)",
                              title: tracker.name,
                              valueLabel: TrackerEngine.formattedValue(summary.totalValue, for: tracker),
                              weight: weight,
                              colorHex: tracker.colorHex,
                              symbol: tracker.iconName)
        }.sorted { $0.weight > $1.weight }
    }

    // MARK: - 周/月堆叠波浪时长趋势

    struct WavePoint: Identifiable, Hashable, Sendable {
        let id: String
        let bucketLabel: String
        let bucketIndex: Int
        let category: String
        let hours: Double
        let colorHex: String
    }

    /// 过去 6 周的「排班工时 / 专注与运动时长」堆叠趋势点。
    static func weeklyWaveSeries(endingAt today: String, weeks: Int = 6, document: ScheduleDocument) -> [WavePoint] {
        guard let endNum = DayNumber.of(today) else { return [] }
        let weekday = ScheduleCalendar.weekdayIndex(today)
        let currentMonday = endNum - weekday

        var points: [WavePoint] = []
        for offset in (0..<weeks).reversed() {
            let idx = weeks - 1 - offset
            let monday = currentMonday - offset * 7
            let sunday = monday + 6
            let startKey = DayNumber.key(monday)
            let endKey = DayNumber.key(sunday)
            let label = String(startKey.suffix(5)).replacingOccurrences(of: "-", with: "/")

            // 学习专注时长
            let focusHours = document.trackerLogs.filter { log in
                log.dateKey >= startKey && log.dateKey <= endKey
                    && document.tracker(log.trackerId)?.mode == .timer
                    && !(document.tracker(log.trackerId)?.name.contains("健身") ?? false)
                    && !(document.tracker(log.trackerId)?.name.contains("运动") ?? false)
            }.reduce(0.0) { $0 + $1.value / 3600.0 }

            // 健身运动时长
            let workoutHours = document.trackerLogs.filter { log in
                log.dateKey >= startKey && log.dateKey <= endKey
                    && document.tracker(log.trackerId)?.mode == .timer
                    && ((document.tracker(log.trackerId)?.name.contains("健身") ?? false)
                        || (document.tracker(log.trackerId)?.name.contains("运动") ?? false))
            }.reduce(0.0) { $0 + $1.value / 3600.0 }

            points.append(WavePoint(id: "focus-\(idx)", bucketLabel: label, bucketIndex: idx,
                                    category: "学习专注", hours: focusHours, colorHex: "#5856D6"))
            points.append(WavePoint(id: "workout-\(idx)", bucketLabel: label, bucketIndex: idx,
                                    category: "健身运动", hours: workoutHours, colorHex: "#34C759"))
        }
        return points
    }

    // MARK: - 跨维度周期洞察条（本地确定性规则，基于真实数据）

    struct RhythmInsight: Identifiable, Hashable, Sendable {
        let id: String
        let symbol: String
        let colorHex: String
        let title: String
        let detail: String
    }

    static func generateInsights(monthKey: String, document: ScheduleDocument) -> [RhythmInsight] {
        var result: [RhythmInsight] = []

        // 洞察 1：夜班/工作日 vs 休息日的心情温差
        let monthMoods = document.moodMoments.filter { $0.dateKey.hasPrefix(monthKey) }
        if !monthMoods.isEmpty && document.enabledModules.shifts {
            var restScores: [Double] = []
            var nightScores: [Double] = []
            for m in monthMoods {
                if let rec = document.record(on: m.dateKey), let shift = document.shift(rec.shiftId) {
                    if shift.isRest { restScores.append(m.mood.score) }
                    else if shift.crossesMidnight || shift.name.contains("夜") { nightScores.append(m.mood.score) }
                }
            }
            if !restScores.isEmpty && !nightScores.isEmpty {
                let rAvg = restScores.reduce(0, +) / Double(restScores.count)
                let nAvg = nightScores.reduce(0, +) / Double(nightScores.count)
                if rAvg > nAvg + 0.4 {
                    result.append(RhythmInsight(
                        id: "night-mood",
                        symbol: "moon.stars.fill",
                        colorHex: "#9B7BFF",
                        title: "夜班后记得安排轻量恢复",
                        detail: String(format: "本月夜班日情绪均分 %.1f，低于休息日的 %.1f，夜班后适合留出 30 分钟补觉或拉伸。", nAvg, rAvg)
                    ))
                }
            }
        }

        // 洞察 2：运动日与情绪温度的联动
        if let workout = document.activeTrackers.first(where: { $0.name.contains("健身") || $0.name.contains("运动") }) {
            let workoutDays = Set(document.trackerLogs.filter { $0.trackerId == workout.id && $0.dateKey.hasPrefix(monthKey) }.map(\.dateKey))
            let workoutMoods = monthMoods.filter { workoutDays.contains($0.dateKey) }
            if !workoutMoods.isEmpty {
                let wAvg = workoutMoods.reduce(0.0) { $0 + $1.mood.score } / Double(workoutMoods.count)
                result.append(RhythmInsight(
                    id: "workout-mood",
                    symbol: "figure.run",
                    colorHex: "#34C759",
                    title: "运动显著拉升当日心情",
                    detail: String(format: "本月共运动 %d 天，有运动的日子心情均分达到 %.1f / 5.0。", workoutDays.count, wAvg)
                ))
            }
        }

        // 洞察 3：消费型计数追踪器（如奶茶/咖啡）花销汇总
        for tracker in document.activeTrackers where tracker.enableCostField {
            let summary = TrackerEngine.monthSummary(for: tracker, monthKey: monthKey, in: document.trackerLogs)
            if summary.totalCount > 0 {
                let topTag = summary.topTags.first.map { "最常点「\($0.tag)」" } ?? ""
                let costPart = summary.totalCost > 0 ? String(format: "累计 ¥%.0f", summary.totalCost) : ""
                let detail = ["本月共记录 \(summary.totalCount) \(tracker.unit ?? "次")", costPart, topTag]
                    .filter { !$0.isEmpty }.joined(separator: "，") + "。"
                result.append(RhythmInsight(
                    id: "cost-\(tracker.id.uuidString)",
                    symbol: tracker.iconName,
                    colorHex: tracker.colorHex,
                    title: "\(tracker.name)月度小账单",
                    detail: detail
                ))
                break
            }
        }

        if result.isEmpty {
            result.append(RhythmInsight(
                id: "starter-tip",
                symbol: "sparkles",
                colorHex: "#007AFF",
                title: "持续积攒解锁跨维度洞察",
                detail: "记录几天的班次、运动/专注计时与心情球后，这里会自动总结你的作息与情绪周期规律。"
            ))
        }
        return result
    }
}
