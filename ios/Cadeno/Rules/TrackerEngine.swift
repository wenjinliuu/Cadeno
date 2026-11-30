import Foundation

/// 万能追踪器聚合与统计引擎（纯函数，无 UI 依赖）。
enum TrackerEngine {

    /// 某追踪器在某天的全部流水。
    static func logs(for trackerId: UUID, on dateKey: String, in allLogs: [TrackerLog]) -> [TrackerLog] {
        allLogs.filter { $0.trackerId == trackerId && $0.dateKey == dateKey }
    }

    /// 某追踪器在指定月份（"yyyy-MM"）内的流水。
    static func logs(for trackerId: UUID, inMonth monthKey: String, in allLogs: [TrackerLog]) -> [TrackerLog] {
        allLogs.filter { $0.trackerId == trackerId && $0.dateKey.hasPrefix(monthKey) }
    }

    /// 某追踪器在指定年份（"yyyy"）内的流水。
    static func logs(for trackerId: UUID, inYear year: Int, in allLogs: [TrackerLog]) -> [TrackerLog] {
        let prefix = "\(year)-"
        return allLogs.filter { $0.trackerId == trackerId && $0.dateKey.hasPrefix(prefix) }
    }

    /// 某天的累计值（check 返回完成次数，counter 返回总次数，timer 返回总秒数，metric 返回累计数值）。
    static func dayTotal(for tracker: TrackerDefinition, on dateKey: String, in allLogs: [TrackerLog]) -> Double {
        logs(for: tracker.id, on: dateKey, in: allLogs).reduce(0) { $0 + $1.value }
    }

    /// 某天是否视为「已完成 / 达标」（用于同心圆习惯环、连击统计与微图标显示）。
    static func isCompleted(for tracker: TrackerDefinition, on dateKey: String, in allLogs: [TrackerLog]) -> Bool {
        let total = dayTotal(for: tracker, on: dateKey, in: allLogs)
        switch tracker.mode {
        case .check, .counter:
            return total > 0
        case .timer:
            let goalSeconds = (tracker.dailyGoal ?? 1) * 60
            return total >= goalSeconds || (tracker.dailyGoal == nil && total > 0)
        case .metric:
            if let goal = tracker.dailyGoal, goal > 0 {
                return total >= goal
            }
            return total > 0
        }
    }

    /// 连续打卡天数。若开启 `skipRestDaysForStreak` 且当天排班为休息日，则不中断连击。
    static func currentStreak(for tracker: TrackerDefinition,
                              today: String,
                              document: ScheduleDocument) -> Int {
        guard let todayNumber = DayNumber.of(today) else { return 0 }
        var streak = 0
        var cursor = todayNumber

        // 如果今天还没打卡，允许从昨天起算当前保持中的连击
        if !isCompleted(for: tracker, on: today, in: document.trackerLogs) {
            cursor -= 1
        }

        for _ in 0..<365 {
            let key = DayNumber.key(cursor)
            if isCompleted(for: tracker, on: key, in: document.trackerLogs) {
                streak += 1
            } else if tracker.skipRestDaysForStreak, isRestDay(key, in: document) {
                // 休息日跳过，不断连击
            } else {
                break
            }
            cursor -= 1
        }
        return streak
    }

    private static func isRestDay(_ dateKey: String, in document: ScheduleDocument) -> Bool {
        guard let record = document.record(on: dateKey),
              let shift = document.shift(record.shiftId)
        else { return false }
        return shift.isRest
    }

    /// 月度汇总统计。
    struct MonthSummary: Hashable, Sendable {
        let activeDays: Int
        let totalValue: Double
        let totalCount: Int
        let totalCost: Double
        let topTags: [(tag: String, count: Int)]

        static func == (lhs: MonthSummary, rhs: MonthSummary) -> Bool {
            lhs.activeDays == rhs.activeDays && lhs.totalValue == rhs.totalValue
                && lhs.totalCount == rhs.totalCount && lhs.totalCost == rhs.totalCost
                && lhs.topTags.map(\.tag) == rhs.topTags.map(\.tag)
                && lhs.topTags.map(\.count) == rhs.topTags.map(\.count)
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(activeDays)
            hasher.combine(totalValue)
            hasher.combine(totalCount)
            hasher.combine(totalCost)
        }
    }

    static func monthSummary(for tracker: TrackerDefinition,
                             monthKey: String,
                             in allLogs: [TrackerLog]) -> MonthSummary {
        let filtered = logs(for: tracker.id, inMonth: monthKey, in: allLogs)
        let activeDays = Set(filtered.map(\.dateKey)).count
        let totalValue = filtered.reduce(0) { $0 + $1.value }
        let totalCost = filtered.compactMap(\.costAmount).reduce(0, +)
        var tagCounts: [String: Int] = [:]
        for log in filtered {
            for tag in log.tags where !tag.isEmpty {
                tagCounts[tag, default: 0] += 1
            }
        }
        let sortedTags = tagCounts.sorted { a, b in
            a.value == b.value ? a.key < b.key : a.value > b.value
        }.map { (tag: $0.key, count: $0.value) }
        return MonthSummary(activeDays: activeDays,
                            totalValue: totalValue,
                            totalCount: filtered.count,
                            totalCost: totalCost,
                            topTags: sortedTags)
    }

    /// 格式化展示值（如 "6 杯"、"18.5h"、"1500 ml"、"12 天"）。
    static func formattedValue(_ rawValue: Double, for tracker: TrackerDefinition) -> String {
        switch tracker.mode {
        case .check:
            return "\(Int(rawValue.rounded())) \(tracker.unit ?? "天")"
        case .counter:
            let unit = tracker.unit ?? "次"
            if abs(rawValue.rounded() - rawValue) < 0.01 {
                return "\(Int(rawValue.rounded())) \(unit)"
            }
            return String(format: "%.1f %@", rawValue, unit)
        case .timer:
            return formattedDuration(seconds: rawValue)
        case .metric:
            let unit = tracker.unit ?? ""
            let num: String
            if abs(rawValue.rounded() - rawValue) < 0.01 {
                num = "\(Int(rawValue.rounded()))"
            } else {
                num = String(format: "%.1f", rawValue)
            }
            return unit.isEmpty ? num : "\(num) \(unit)"
        }
    }

    static func formattedDuration(seconds: Double) -> String {
        let totalMinutes = Int((seconds / 60).rounded())
        if totalMinutes < 60 {
            return "\(max(0, totalMinutes))m"
        }
        let hours = Double(totalMinutes) / 60.0
        if abs(hours.rounded() - hours) < 0.05 {
            return "\(Int(hours.rounded()))h"
        }
        return String(format: "%.1fh", hours)
    }

    static func formattedClock(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    /// 同心圆习惯环数据：最多取 6 个勾选 `showInHabitRing` 的活跃追踪器，返回每个追踪器在当月每天（1...days）的完成状态。
    struct HabitRingTrack: Identifiable, Hashable, Sendable {
        let tracker: TrackerDefinition
        /// 索引 0 对应 1 号
        let completedDays: [Bool]
        var id: UUID { tracker.id }
        var completedCount: Int { completedDays.filter { $0 }.count }
    }

    static func habitRings(year: Int, month: Int, document: ScheduleDocument) -> [HabitRingTrack] {
        let ringTrackers = Array(document.activeTrackers.filter(\.showInHabitRing).prefix(6))
        let days = ScheduleCalendar.daysInMonth(year: year, month: month)
        return ringTrackers.map { tracker in
            let flags = (1...days).map { day in
                let key = ScheduleCalendar.key(year: year, month: month, day: day)
                return isCompleted(for: tracker, on: key, in: document.trackerLogs)
            }
            return HabitRingTrack(tracker: tracker, completedDays: flags)
        }
    }

    /// 某天在全屏月历格内需要展示的微图标追踪器（已按排序过滤有记录的）。
    static func calendarCellTrackers(on dateKey: String, document: ScheduleDocument) -> [TrackerDefinition] {
        guard document.enabledModules.trackers, document.calendarLayers.showTrackers else { return [] }
        let loggedIds = Set(document.trackerLogs.filter { $0.dateKey == dateKey }.map(\.trackerId))
        guard !loggedIds.isEmpty else { return [] }
        return document.activeTrackers.filter { $0.showInCalendarCell && loggedIds.contains($0.id) }
    }
}
