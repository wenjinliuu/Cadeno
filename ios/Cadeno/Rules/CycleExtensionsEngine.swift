import Foundation

// MARK: - 单双周课程表引擎

enum CourseScheduleEngine {
    /// 给定日期处于第几教学周（1 基）。早于开学日或超出总周数返回 nil。
    static func academicWeek(for dateKey: String, config: CourseScheduleConfig) -> Int? {
        guard let start = DayNumber.of(config.semesterStartDate),
              let target = DayNumber.of(dateKey)
        else { return nil }
        // 对齐到开学周的周一
        let startWeekday = ScheduleCalendar.weekdayIndex(config.semesterStartDate)
        let weekOneMonday = start - startWeekday
        let diff = target - weekOneMonday
        guard diff >= 0 else { return nil }
        let week = diff / 7 + 1
        guard week >= 1 && week <= config.totalWeeks else { return nil }
        return week
    }

    /// 某天的课程列表（按上课时间升序）。
    static func courses(on dateKey: String, config: CourseScheduleConfig?) -> [CourseItem] {
        guard let config,
              let week = academicWeek(for: dateKey, config: config)
        else { return [] }
        let weekday = ScheduleCalendar.weekdayIndex(dateKey)
        let isOdd = week % 2 == 1
        return config.courses.filter { course in
            guard course.weekday == weekday,
                  week >= course.startWeek && week <= course.endWeek
            else { return false }
            switch course.weekParity {
            case .all: return true
            case .odd: return isOdd
            case .even: return !isOdd
            }
        }.sorted { $0.startTime < $1.startTime }
    }
}

// MARK: - 生理期预测与阶段引擎

enum MenstrualPhase: String, Hashable, Sendable {
    case loggedPeriod      // 已记录经期
    case predictedPeriod   // 预测经期
    case ovulationWindow   // 易孕 / 排卵期
    case follicular        // 卵泡期
    case luteal            // 黄体期

    var label: String {
        switch self {
        case .loggedPeriod: "经期中"
        case .predictedPeriod: "预计经期"
        case .ovulationWindow: "排卵期窗口"
        case .follicular: "卵泡期"
        case .luteal: "黄体期"
        }
    }

    var privacyLabel: String {
        switch self {
        case .loggedPeriod: "节律记录日"
        case .predictedPeriod: "预计节律日"
        case .ovulationWindow, .follicular, .luteal: "常态期"
        }
    }
}

enum MenstrualEngine {
    struct DayStatus: Hashable, Sendable {
        let phase: MenstrualPhase
        let cycleDay: Int?
        let isLogged: Bool
    }

    /// 判定某天的生理期阶段。
    static func status(on dateKey: String, config: MenstrualCycleConfig?) -> DayStatus? {
        guard let config else { return nil }
        let cycleLen = max(21, config.averageCycleLength)
        let periodLen = max(2, config.averagePeriodLength)

        // 1. 优先看用户明确记录的某日经期
        if let log = config.logs.first(where: { $0.dateKey == dateKey }), log.isPeriod {
            let dayInCycle = cycleDay(for: dateKey, starts: config.periodStartDates, cycleLen: cycleLen)
            return DayStatus(phase: .loggedPeriod, cycleDay: dayInCycle, isLogged: true)
        }

        // 2. 基于最近一次经期开始日推算
        guard let targetDay = DayNumber.of(dateKey),
              let latestStart = latestAnchorStart(for: targetDay, starts: config.periodStartDates)
        else { return nil }

        let diff = targetDay - latestStart
        if diff >= 0 && diff < periodLen {
            return DayStatus(phase: .loggedPeriod, cycleDay: diff + 1, isLogged: true)
        }

        // 向未来或过去按平均周期推算
        let normalizedOffset = ((diff % cycleLen) + cycleLen) % cycleLen
        let cDay = normalizedOffset + 1
        let isFutureCycle = diff >= cycleLen

        if normalizedOffset < periodLen {
            return DayStatus(phase: isFutureCycle ? .predictedPeriod : .loggedPeriod,
                             cycleDay: cDay,
                             isLogged: false)
        }
        // 排卵日通常在下次经期前 14 天左右（窗口为前 16 至前 12 天）
        let ovulationCenter = max(periodLen + 2, cycleLen - 14)
        if abs(cDay - ovulationCenter) <= 2 {
            return DayStatus(phase: .ovulationWindow, cycleDay: cDay, isLogged: false)
        }
        if cDay < ovulationCenter {
            return DayStatus(phase: .follicular, cycleDay: cDay, isLogged: false)
        }
        return DayStatus(phase: .luteal, cycleDay: cDay, isLogged: false)
    }

    /// 距离下一次预计经期还有几天（若今天就在经期中返回 0）。
    static func daysUntilNextPeriod(today: String, config: MenstrualCycleConfig?) -> Int? {
        guard let config,
              let todayNum = DayNumber.of(today),
              let lastStartKey = config.periodStartDates.sorted().last,
              let lastStart = DayNumber.of(lastStartKey)
        else { return nil }
        let cycleLen = max(21, config.averageCycleLength)
        let periodLen = max(2, config.averagePeriodLength)
        let diff = todayNum - lastStart
        if diff >= 0 && diff < periodLen { return 0 }
        if diff < 0 { return -diff }
        let cyclesPassed = diff / cycleLen
        let nextStart = lastStart + (cyclesPassed + 1) * cycleLen
        return max(0, nextStart - todayNum)
    }

    private static func latestAnchorStart(for targetDay: Int, starts: [String]) -> Int? {
        let nums = starts.compactMap(DayNumber.of).sorted()
        guard !nums.isEmpty else { return nil }
        // 取不晚于 targetDay 的最近一次；若目标早于全部记录则取最早一次
        return nums.last(where: { $0 <= targetDay }) ?? nums.first
    }

    private static func cycleDay(for dateKey: String, starts: [String], cycleLen: Int) -> Int? {
        guard let target = DayNumber.of(dateKey),
              let anchor = latestAnchorStart(for: target, starts: starts)
        else { return nil }
        let diff = target - anchor
        guard diff >= 0 else { return nil }
        return (diff % cycleLen) + 1
    }
}

// MARK: - 周期性生活账单与耗材更换引擎

enum RecurringCycleEngine {
    /// 推算该条目从 `referenceDate`（含）起的下一次到期日。
    static func nextDueDate(for item: RecurringCycleItem, referenceDate: String) -> String? {
        guard let refNum = DayNumber.of(referenceDate) else { return nil }

        if let dayOfMonth = item.dayOfMonth, (1...31).contains(dayOfMonth) {
            guard let parts = ScheduleCalendar.components(from: referenceDate) else { return nil }
            let daysThisMonth = ScheduleCalendar.daysInMonth(year: parts.year, month: parts.month)
            let clamped = min(dayOfMonth, daysThisMonth)
            let candidate = ScheduleCalendar.key(year: parts.year, month: parts.month, day: clamped)
            if candidate >= referenceDate && item.lastCompletedDate != candidate {
                return candidate
            }
            let nextMonthIndex = parts.year * 12 + parts.month + 1
            let ny = nextMonthIndex / 12
            let nm = nextMonthIndex % 12
            let nextClamped = min(dayOfMonth, ScheduleCalendar.daysInMonth(year: ny, month: nm))
            return ScheduleCalendar.key(year: ny, month: nm, day: nextClamped)
        }

        let interval = max(1, item.intervalDays ?? 30)
        let anchorKey = item.lastCompletedDate ?? item.startDate
        guard let anchor = DayNumber.of(anchorKey) else { return nil }
        var due = item.lastCompletedDate != nil ? anchor + interval : anchor
        while due < refNum {
            due += interval
        }
        return DayNumber.key(due)
    }

    /// 某一天是否有该周期项到期。
    static func isDue(_ item: RecurringCycleItem, on dateKey: String) -> Bool {
        guard let targetNum = DayNumber.of(dateKey) else { return false }

        if let dayOfMonth = item.dayOfMonth, (1...31).contains(dayOfMonth) {
            guard let parts = ScheduleCalendar.components(from: dateKey) else { return false }
            let clamped = min(dayOfMonth, ScheduleCalendar.daysInMonth(year: parts.year, month: parts.month))
            return parts.day == clamped
        }

        let interval = max(1, item.intervalDays ?? 30)
        let anchorKey = item.lastCompletedDate ?? item.startDate
        guard let anchor = DayNumber.of(anchorKey) else { return false }
        let first = item.lastCompletedDate != nil ? anchor + interval : anchor
        guard targetNum >= first else { return false }
        return (targetNum - first) % interval == 0
    }

    /// 距离下次到期还有几天（0 = 今天到期）。
    static func daysRemaining(for item: RecurringCycleItem, today: String) -> Int? {
        guard let due = nextDueDate(for: item, referenceDate: today),
              let todayNum = DayNumber.of(today),
              let dueNum = DayNumber.of(due)
        else { return nil }
        return dueNum - todayNum
    }
}
