import Foundation

// MARK: - 冷启动场景预设与乐高模块开关

enum ScenePreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case shiftWorker
    case student
    case lifestyle
    case allInOne

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shiftWorker: "倒班职场"
        case .student: "学生党"
        case .lifestyle: "精致生活"
        case .allInOne: "全能模式"
        }
    }

    var subtitle: String {
        switch self {
        case .shiftWorker: "循环排班、工时加班、24h 表盘与倒数日"
        case .student: "单双周课表、学习专注计时、倒数日与习惯环"
        case .lifestyle: "心情玻璃球罐、习惯环、奶茶健身追踪与生理期"
        case .allInOne: "开启全部核心模块，随时可在模块商店自由开关"
        }
    }

    var symbol: String {
        switch self {
        case .shiftWorker: "arrow.triangle.2.circlepath"
        case .student: "graduationcap.fill"
        case .lifestyle: "sparkles"
        case .allInOne: "square.grid.2x2.fill"
        }
    }

    var colorHex: String {
        switch self {
        case .shiftWorker: "#007AFF"
        case .student: "#5856D6"
        case .lifestyle: "#FF6B8A"
        case .allInOne: "#34C759"
        }
    }

    var defaultModules: EnabledModules {
        switch self {
        case .shiftWorker:
            EnabledModules(shifts: true, courses: false, menstrual: false, recurringBills: true,
                           trackers: true, moodJar: true, countdowns: true, scenePreset: .shiftWorker)
        case .student:
            EnabledModules(shifts: false, courses: true, menstrual: false, recurringBills: false,
                           trackers: true, moodJar: true, countdowns: true, scenePreset: .student)
        case .lifestyle:
            EnabledModules(shifts: false, courses: false, menstrual: true, recurringBills: true,
                           trackers: true, moodJar: true, countdowns: true, scenePreset: .lifestyle)
        case .allInOne:
            EnabledModules(shifts: true, courses: true, menstrual: true, recurringBills: true,
                           trackers: true, moodJar: true, countdowns: true, scenePreset: .allInOne)
        }
    }
}

struct EnabledModules: Codable, Hashable, Sendable {
    var shifts: Bool = true
    var courses: Bool = false
    var menstrual: Bool = false
    var recurringBills: Bool = true
    var trackers: Bool = true
    var moodJar: Bool = true
    var countdowns: Bool = true
    var scenePreset: ScenePreset = .shiftWorker

    enum CodingKeys: String, CodingKey {
        case shifts, courses, menstrual, recurringBills, trackers, moodJar, countdowns, scenePreset
    }

    init(shifts: Bool = true,
         courses: Bool = false,
         menstrual: Bool = false,
         recurringBills: Bool = true,
         trackers: Bool = true,
         moodJar: Bool = true,
         countdowns: Bool = true,
         scenePreset: ScenePreset = .shiftWorker) {
        self.shifts = shifts
        self.courses = courses
        self.menstrual = menstrual
        self.recurringBills = recurringBills
        self.trackers = trackers
        self.moodJar = moodJar
        self.countdowns = countdowns
        self.scenePreset = scenePreset
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        shifts = try c.decodeIfPresent(Bool.self, forKey: .shifts) ?? true
        courses = try c.decodeIfPresent(Bool.self, forKey: .courses) ?? false
        menstrual = try c.decodeIfPresent(Bool.self, forKey: .menstrual) ?? false
        recurringBills = try c.decodeIfPresent(Bool.self, forKey: .recurringBills) ?? true
        trackers = try c.decodeIfPresent(Bool.self, forKey: .trackers) ?? true
        moodJar = try c.decodeIfPresent(Bool.self, forKey: .moodJar) ?? true
        countdowns = try c.decodeIfPresent(Bool.self, forKey: .countdowns) ?? true
        scenePreset = (try? c.decodeIfPresent(ScenePreset.self, forKey: .scenePreset)) ?? .shiftWorker
    }
}

// MARK: - 全屏全景月历图层开关

struct CalendarLayers: Codable, Hashable, Sendable {
    var showShifts: Bool = true
    var showCourses: Bool = true
    var showMenstrual: Bool = true
    var showTrackers: Bool = true
    var showMood: Bool = true
    var showBills: Bool = true

    enum CodingKeys: String, CodingKey {
        case showShifts, showCourses, showMenstrual, showTrackers, showMood, showBills
    }

    init(showShifts: Bool = true,
         showCourses: Bool = true,
         showMenstrual: Bool = true,
         showTrackers: Bool = true,
         showMood: Bool = true,
         showBills: Bool = true) {
        self.showShifts = showShifts
        self.showCourses = showCourses
        self.showMenstrual = showMenstrual
        self.showTrackers = showTrackers
        self.showMood = showMood
        self.showBills = showBills
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        showShifts = try c.decodeIfPresent(Bool.self, forKey: .showShifts) ?? true
        showCourses = try c.decodeIfPresent(Bool.self, forKey: .showCourses) ?? true
        showMenstrual = try c.decodeIfPresent(Bool.self, forKey: .showMenstrual) ?? true
        showTrackers = try c.decodeIfPresent(Bool.self, forKey: .showTrackers) ?? true
        showMood = try c.decodeIfPresent(Bool.self, forKey: .showMood) ?? true
        showBills = try c.decodeIfPresent(Bool.self, forKey: .showBills) ?? true
    }
}

// MARK: - 01 节律与周期扩展（课程表 / 生理期 / 周期耗材账单）

enum WeekParity: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case odd
    case even

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "每周"
        case .odd: "单周"
        case .even: "双周"
        }
    }
}

struct CourseItem: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var location: String?
    var teacher: String?
    /// 0 = 周一 … 6 = 周日
    var weekday: Int
    /// "HH:mm"
    var startTime: String
    var endTime: String
    var weekParity: WeekParity
    var startWeek: Int
    var endWeek: Int
    var colorHex: String

    init(id: UUID = UUID(),
         name: String,
         location: String? = nil,
         teacher: String? = nil,
         weekday: Int = 0,
         startTime: String = "08:30",
         endTime: String = "10:05",
         weekParity: WeekParity = .all,
         startWeek: Int = 1,
         endWeek: Int = 18,
         colorHex: String = "#5856D6") {
        self.id = id
        self.name = name
        self.location = location
        self.teacher = teacher
        self.weekday = max(0, min(6, weekday))
        self.startTime = startTime
        self.endTime = endTime
        self.weekParity = weekParity
        self.startWeek = max(1, startWeek)
        self.endWeek = max(self.startWeek, endWeek)
        self.colorHex = colorHex
    }
}

struct CourseScheduleConfig: Codable, Hashable, Sendable {
    /// 第 1 周起始日（YYYY-MM-DD，建议周一）
    var semesterStartDate: String
    var totalWeeks: Int
    var courses: [CourseItem]

    init(semesterStartDate: String = ScheduleCalendar.todayKey,
         totalWeeks: Int = 18,
         courses: [CourseItem] = []) {
        self.semesterStartDate = semesterStartDate
        self.totalWeeks = max(1, totalWeeks)
        self.courses = courses
    }
}

struct MenstrualDayLog: Codable, Identifiable, Hashable, Sendable {
    var id: String { dateKey }
    var dateKey: String
    var isPeriod: Bool
    /// 1 = 偏少, 2 = 适中, 3 = 偏多
    var flow: Int?
    var symptoms: [String]
    var note: String?

    init(dateKey: String, isPeriod: Bool = true, flow: Int? = 2, symptoms: [String] = [], note: String? = nil) {
        self.dateKey = dateKey
        self.isPeriod = isPeriod
        self.flow = flow
        self.symptoms = symptoms
        self.note = note
    }
}

struct MenstrualCycleConfig: Codable, Hashable, Sendable {
    var averageCycleLength: Int = 28
    var averagePeriodLength: Int = 5
    /// 隐私模式：默认开启，公共月历仅显示极简淡色小点
    var privacyMode: Bool = true
    /// 记录的历次经期开始日（YYYY-MM-DD）
    var periodStartDates: [String] = []
    var logs: [MenstrualDayLog] = []

    enum CodingKeys: String, CodingKey {
        case averageCycleLength, averagePeriodLength, privacyMode, periodStartDates, logs
    }

    init(averageCycleLength: Int = 28,
         averagePeriodLength: Int = 5,
         privacyMode: Bool = true,
         periodStartDates: [String] = [],
         logs: [MenstrualDayLog] = []) {
        self.averageCycleLength = max(21, min(45, averageCycleLength))
        self.averagePeriodLength = max(2, min(10, averagePeriodLength))
        self.privacyMode = privacyMode
        self.periodStartDates = Array(Set(periodStartDates)).sorted()
        self.logs = logs
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            averageCycleLength: try c.decodeIfPresent(Int.self, forKey: .averageCycleLength) ?? 28,
            averagePeriodLength: try c.decodeIfPresent(Int.self, forKey: .averagePeriodLength) ?? 5,
            privacyMode: try c.decodeIfPresent(Bool.self, forKey: .privacyMode) ?? true,
            periodStartDates: try c.decodeIfPresent([String].self, forKey: .periodStartDates) ?? [],
            logs: try c.decodeIfPresent([MenstrualDayLog].self, forKey: .logs) ?? []
        )
    }
}

struct RecurringCycleItem: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var iconName: String
    var colorHex: String
    /// 按固定天循环（如每 14 天换双周抛隐形眼镜、每 90 天换滤芯）
    var intervalDays: Int?
    /// 按每月几号循环（如每月 5 号交房租，1–31）
    var dayOfMonth: Int?
    /// 起始参考日期（YYYY-MM-DD）
    var startDate: String
    var amount: Double?
    var lastCompletedDate: String?
    var note: String?

    init(id: UUID = UUID(),
         name: String,
         iconName: String = "arrow.triangle.2.circlepath.circle.fill",
         colorHex: String = "#00C7BE",
         intervalDays: Int? = 30,
         dayOfMonth: Int? = nil,
         startDate: String = ScheduleCalendar.todayKey,
         amount: Double? = nil,
         lastCompletedDate: String? = nil,
         note: String? = nil) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.intervalDays = intervalDays
        self.dayOfMonth = dayOfMonth
        self.startDate = startDate
        self.amount = amount
        self.lastCompletedDate = lastCompletedDate
        self.note = note
    }
}

// MARK: - 03 万能追踪与计时（Universal Tracker）

enum TrackerMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case check      // 打卡型（早睡、背单词）
    case counter    // 计数事件型（喝奶茶、喝咖啡）
    case timer      // 计时专注型（学习专注、健身）
    case metric     // 数值目标型（喝水 ml、体重 kg）

    var id: String { rawValue }

    var label: String {
        switch self {
        case .check: "打卡"
        case .counter: "计数"
        case .timer: "计时"
        case .metric: "数值"
        }
    }

    var detail: String {
        switch self {
        case .check: "每日完成打卡，支持连击与习惯环"
        case .counter: "一键 +1 累计，可选标签与轻花销"
        case .timer: "实时专注/运动计时，反写 24h 表盘"
        case .metric: "步进累计数值与每日目标达成"
        }
    }

    var symbol: String {
        switch self {
        case .check: "checkmark.circle.fill"
        case .counter: "plus.circle.fill"
        case .timer: "timer"
        case .metric: "chart.line.uptrend.xyaxis"
        }
    }
}

struct TrackerDefinition: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var iconName: String
    var colorHex: String
    var mode: TrackerMode
    var unit: String?
    var dailyGoal: Double?
    var stepValue: Double?
    var showInHabitRing: Bool
    var showInCalendarCell: Bool
    var showAsGlassJar: Bool
    var enableCostField: Bool
    var presetTags: [String]
    var isArchived: Bool
    var skipRestDaysForStreak: Bool
    var sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, name, iconName, colorHex, mode, unit, dailyGoal, stepValue
        case showInHabitRing, showInCalendarCell, showAsGlassJar, enableCostField
        case presetTags, isArchived, skipRestDaysForStreak, sortOrder
    }

    init(id: UUID = UUID(),
         name: String,
         iconName: String,
         colorHex: String,
         mode: TrackerMode,
         unit: String? = nil,
         dailyGoal: Double? = nil,
         stepValue: Double? = nil,
         showInHabitRing: Bool = false,
         showInCalendarCell: Bool = true,
         showAsGlassJar: Bool = false,
         enableCostField: Bool = false,
         presetTags: [String] = [],
         isArchived: Bool = false,
         skipRestDaysForStreak: Bool = false,
         sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.mode = mode
        self.unit = unit
        self.dailyGoal = dailyGoal
        self.stepValue = stepValue
        self.showInHabitRing = showInHabitRing
        self.showInCalendarCell = showInCalendarCell
        self.showAsGlassJar = showAsGlassJar
        self.enableCostField = enableCostField
        self.presetTags = presetTags
        self.isArchived = isArchived
        self.skipRestDaysForStreak = skipRestDaysForStreak
        self.sortOrder = sortOrder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID(),
            name: try c.decode(String.self, forKey: .name),
            iconName: try c.decodeIfPresent(String.self, forKey: .iconName) ?? "star.fill",
            colorHex: try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "#007AFF",
            mode: (try? c.decode(TrackerMode.self, forKey: .mode)) ?? .check,
            unit: try c.decodeIfPresent(String.self, forKey: .unit),
            dailyGoal: try c.decodeIfPresent(Double.self, forKey: .dailyGoal),
            stepValue: try c.decodeIfPresent(Double.self, forKey: .stepValue),
            showInHabitRing: try c.decodeIfPresent(Bool.self, forKey: .showInHabitRing) ?? false,
            showInCalendarCell: try c.decodeIfPresent(Bool.self, forKey: .showInCalendarCell) ?? true,
            showAsGlassJar: try c.decodeIfPresent(Bool.self, forKey: .showAsGlassJar) ?? false,
            enableCostField: try c.decodeIfPresent(Bool.self, forKey: .enableCostField) ?? false,
            presetTags: try c.decodeIfPresent([String].self, forKey: .presetTags) ?? [],
            isArchived: try c.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false,
            skipRestDaysForStreak: try c.decodeIfPresent(Bool.self, forKey: .skipRestDaysForStreak) ?? false,
            sortOrder: try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        )
    }
}

struct TrackerLog: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var trackerId: UUID
    /// "YYYY-MM-DD"
    var dateKey: String
    var timestamp: Date
    /// Timer 模式起止时间，用于自动反写今日 24h 节律表盘
    var startTime: Date?
    var endTime: Date?
    /// check=1, counter=次数, timer=秒数, metric=数值
    var value: Double
    var costAmount: Double?
    var tags: [String]
    var note: String?

    init(id: UUID = UUID(),
         trackerId: UUID,
         dateKey: String,
         timestamp: Date = Date(),
         startTime: Date? = nil,
         endTime: Date? = nil,
         value: Double,
         costAmount: Double? = nil,
         tags: [String] = [],
         note: String? = nil) {
        self.id = id
        self.trackerId = trackerId
        self.dateKey = dateKey
        self.timestamp = timestamp
        self.startTime = startTime
        self.endTime = endTime
        self.value = value
        self.costAmount = costAmount
        self.tags = tags
        self.note = note
    }
}

enum TimerStyle: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case stopwatch
    case countdown
    case pomodoro

    var id: String { rawValue }

    var label: String {
        switch self {
        case .stopwatch: "正计时"
        case .countdown: "倒计时"
        case .pomodoro: "番茄钟"
        }
    }
}

struct ActiveTimerSession: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var trackerId: UUID
    /// 本次计时最初启动的时刻（落盘为 TrackerLog.startTime）
    var originStart: Date
    /// 当前运行段的起点
    var segmentStart: Date
    /// 已暂停前累计的秒数
    var accumulatedSeconds: TimeInterval
    var isPaused: Bool
    var style: TimerStyle
    /// 倒计时 / 番茄钟目标秒数
    var targetSeconds: TimeInterval?
    var note: String?

    init(id: UUID = UUID(),
         trackerId: UUID,
         now: Date = Date(),
         style: TimerStyle = .stopwatch,
         targetSeconds: TimeInterval? = nil,
         note: String? = nil) {
        self.id = id
        self.trackerId = trackerId
        self.originStart = now
        self.segmentStart = now
        self.accumulatedSeconds = 0
        self.isPaused = false
        self.style = style
        self.targetSeconds = targetSeconds
        self.note = note
    }

    func elapsed(at now: Date = Date()) -> TimeInterval {
        if isPaused { return max(0, accumulatedSeconds) }
        return max(0, accumulatedSeconds + now.timeIntervalSince(segmentStart))
    }

    func remaining(at now: Date = Date()) -> TimeInterval? {
        guard let targetSeconds else { return nil }
        return max(0, targetSeconds - elapsed(at: now))
    }
}

// MARK: - 04 情绪与生活变迁（Mood & Moments）

enum MoodLevel: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case radiant
    case calm
    case okay
    case tired
    case low

    var id: String { rawValue }

    var label: String {
        switch self {
        case .radiant: "超开心"
        case .calm: "惬意平静"
        case .okay: "平淡如常"
        case .tired: "有点累"
        case .low: "低落烦躁"
        }
    }

    var shortLabel: String {
        switch self {
        case .radiant: "开心"
        case .calm: "平静"
        case .okay: "平常"
        case .tired: "疲惫"
        case .low: "低落"
        }
    }

    var symbol: String {
        switch self {
        case .radiant: "sun.max.fill"
        case .calm: "leaf.fill"
        case .okay: "cloud.sun.fill"
        case .tired: "moon.zzz.fill"
        case .low: "cloud.rain.fill"
        }
    }

    /// 3D 玻璃球主色与高光辅色
    var colorHex: String {
        switch self {
        case .radiant: "#FFB020"
        case .calm: "#34C759"
        case .okay: "#4DA8FF"
        case .tired: "#9B7BFF"
        case .low: "#FF6B7A"
        }
    }

    var highlightHex: String {
        switch self {
        case .radiant: "#FFE799"
        case .calm: "#A8F5BE"
        case .okay: "#BCE3FF"
        case .tired: "#D8C8FF"
        case .low: "#FFB8C0"
        }
    }

    var score: Double {
        switch self {
        case .radiant: 5
        case .calm: 4
        case .okay: 3
        case .tired: 2
        case .low: 1
        }
    }

    static let presetTags = ["好天气", "下班自由", "美食治愈", "运动爽", "睡饱了", "夜班熬人", "效率拉满", "小确幸"]
}

struct MoodMoment: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var dateKey: String
    var timestamp: Date
    var mood: MoodLevel
    var note: String
    var tags: [String]

    init(id: UUID = UUID(),
         dateKey: String = ScheduleCalendar.todayKey,
         timestamp: Date = Date(),
         mood: MoodLevel,
         note: String = "",
         tags: [String] = []) {
        self.id = id
        self.dateKey = dateKey
        self.timestamp = timestamp
        self.mood = mood
        self.note = note
        self.tags = tags
    }
}

enum MilestoneCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case career
    case health
    case growth
    case life
    case travel

    var id: String { rawValue }

    var label: String {
        switch self {
        case .career: "职场"
        case .health: "健康"
        case .growth: "成长"
        case .life: "生活"
        case .travel: "旅行"
        }
    }

    var symbol: String {
        switch self {
        case .career: "briefcase.fill"
        case .health: "heart.fill"
        case .growth: "star.fill"
        case .life: "house.fill"
        case .travel: "airplane"
        }
    }

    var colorHex: String {
        switch self {
        case .career: "#007AFF"
        case .health: "#34C759"
        case .growth: "#AF52DE"
        case .life: "#FF9500"
        case .travel: "#32ADE6"
        }
    }
}

struct LifeMilestone: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var dateKey: String
    var title: String
    var category: MilestoneCategory
    var iconName: String
    var colorHex: String
    var note: String?

    init(id: UUID = UUID(),
         dateKey: String = ScheduleCalendar.todayKey,
         title: String,
         category: MilestoneCategory = .life,
         iconName: String? = nil,
         colorHex: String? = nil,
         note: String? = nil) {
        self.id = id
        self.dateKey = dateKey
        self.title = title
        self.category = category
        self.iconName = iconName ?? category.symbol
        self.colorHex = colorHex ?? category.colorHex
        self.note = note
    }
}

// MARK: - 内置追踪器模版库

enum TrackerTemplates {
    /// 固定 UUID，确保预设与示例数据稳定可测
    static let milkTeaID = UUID(uuidString: "A1000000-0000-4000-8000-000000000001")!
    static let workoutID = UUID(uuidString: "A1000000-0000-4000-8000-000000000002")!
    static let focusID = UUID(uuidString: "A1000000-0000-4000-8000-000000000003")!
    static let earlySleepID = UUID(uuidString: "A1000000-0000-4000-8000-000000000004")!
    static let waterID = UUID(uuidString: "A1000000-0000-4000-8000-000000000005")!
    static let coffeeID = UUID(uuidString: "A1000000-0000-4000-8000-000000000006")!
    static let vitaminID = UUID(uuidString: "A1000000-0000-4000-8000-000000000007")!
    static let readingID = UUID(uuidString: "A1000000-0000-4000-8000-000000000008")!
    static let weightID = UUID(uuidString: "A1000000-0000-4000-8000-000000000009")!
    static let meditationID = UUID(uuidString: "A1000000-0000-4000-8000-000000000010")!

    /// 默认初始启用的一组追踪器（按不同场景可增减）
    static func starter(for preset: ScenePreset = .shiftWorker) -> [TrackerDefinition] {
        switch preset {
        case .shiftWorker:
            [workout, earlySleep, milkTea, focus, water]
        case .student:
            [focus, earlySleep, reading, workout, milkTea]
        case .lifestyle:
            [milkTea, workout, earlySleep, water, coffee]
        case .allInOne:
            [milkTea, workout, focus, earlySleep, water]
        }
    }

    static var catalog: [TrackerDefinition] {
        [milkTea, workout, focus, earlySleep, water, coffee, vitamin, reading, weight, meditation]
    }

    static let milkTea = TrackerDefinition(
        id: milkTeaID, name: "喝奶茶", iconName: "cup.and.saucer.fill", colorHex: "#E07A5F",
        mode: .counter, unit: "杯", dailyGoal: nil, stepValue: 1,
        showInHabitRing: false, showInCalendarCell: true, showAsGlassJar: true, enableCostField: true,
        presetTags: ["霸王茶姬", "喜茶", "茶百道", "三分糖", "少冰", "去冰"], sortOrder: 0
    )

    static let workout = TrackerDefinition(
        id: workoutID, name: "健身运动", iconName: "figure.run", colorHex: "#34C759",
        mode: .timer, unit: "分钟", dailyGoal: 45, stepValue: 15,
        showInHabitRing: true, showInCalendarCell: true, showAsGlassJar: true, enableCostField: false,
        presetTags: ["力量训练", "慢跑", "拉伸", "核心", "骑行"], sortOrder: 1
    )

    static let focus = TrackerDefinition(
        id: focusID, name: "学习专注", iconName: "book.fill", colorHex: "#5856D6",
        mode: .timer, unit: "分钟", dailyGoal: 60, stepValue: 25,
        showInHabitRing: true, showInCalendarCell: true, showAsGlassJar: true, enableCostField: false,
        presetTags: ["深度工作", "备考", "英语", "阅读笔记"], sortOrder: 2
    )

    static let earlySleep = TrackerDefinition(
        id: earlySleepID, name: "早睡", iconName: "moon.stars.fill", colorHex: "#007AFF",
        mode: .check, unit: "天", dailyGoal: 1, stepValue: 1,
        showInHabitRing: true, showInCalendarCell: true, showAsGlassJar: false, enableCostField: false,
        presetTags: ["23点前", "泡脚助眠"], skipRestDaysForStreak: true, sortOrder: 3
    )

    static let water = TrackerDefinition(
        id: waterID, name: "喝水", iconName: "drop.fill", colorHex: "#32ADE6",
        mode: .metric, unit: "ml", dailyGoal: 2000, stepValue: 250,
        showInHabitRing: true, showInCalendarCell: false, showAsGlassJar: false, enableCostField: false,
        presetTags: ["温水", "茶水"], sortOrder: 4
    )

    static let coffee = TrackerDefinition(
        id: coffeeID, name: "喝咖啡", iconName: "mug.fill", colorHex: "#8B5E3C",
        mode: .counter, unit: "杯", dailyGoal: nil, stepValue: 1,
        showInHabitRing: false, showInCalendarCell: true, showAsGlassJar: true, enableCostField: true,
        presetTags: ["冰美式", "生椰拿铁", "瑞幸", "手冲"], sortOrder: 5
    )

    static let vitamin = TrackerDefinition(
        id: vitaminID, name: "吃维生素", iconName: "pills.fill", colorHex: "#FF9500",
        mode: .check, unit: "天", dailyGoal: 1, stepValue: 1,
        showInHabitRing: true, showInCalendarCell: false, showAsGlassJar: false, enableCostField: false,
        presetTags: ["维D", "鱼油", "综合维C"], sortOrder: 6
    )

    static let reading = TrackerDefinition(
        id: readingID, name: "阅读", iconName: "text.book.closed.fill", colorHex: "#FF2D55",
        mode: .check, unit: "天", dailyGoal: 1, stepValue: 1,
        showInHabitRing: true, showInCalendarCell: true, showAsGlassJar: false, enableCostField: false,
        presetTags: ["纸质书", "电子书", "30分钟"], sortOrder: 7
    )

    static let weight = TrackerDefinition(
        id: weightID, name: "体重", iconName: "scalemass.fill", colorHex: "#AF52DE",
        mode: .metric, unit: "kg", dailyGoal: nil, stepValue: 0.2,
        showInHabitRing: false, showInCalendarCell: false, showAsGlassJar: false, enableCostField: false,
        presetTags: ["晨起空腹"], sortOrder: 8
    )

    static let meditation = TrackerDefinition(
        id: meditationID, name: "冥想呼吸", iconName: "wind", colorHex: "#00C7BE",
        mode: .timer, unit: "分钟", dailyGoal: 15, stepValue: 10,
        showInHabitRing: true, showInCalendarCell: false, showAsGlassJar: false, enableCostField: false,
        presetTags: ["睡前放松", "正念"], sortOrder: 9
    )
}
