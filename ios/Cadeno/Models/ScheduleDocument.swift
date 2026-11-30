import Foundation

/// App 的完整统一数据模型（v3）。
///
/// 在原有 v2 排班、工时、日程与倒数日顶层字段基础上平滑扩展 v3 模块开关、日历图层、
/// 周期扩展（课表/生理期/周期耗材）、万能追踪与情绪变迁；所有新增字段均带解码兜底，
/// 确保旧版省心日历（v2）与循环班表（v1）数据无损读取与无感升级。
struct ScheduleDocument: Codable, Hashable, Sendable {
    static let version = 3
    static let legacyV2Version = 2

    var dataVersion: Int = ScheduleDocument.version
    var careerPreset: CareerPreset = .manufacturing
    var shifts: [ShiftDefinition] = []
    var tags: [DutyTag] = []
    var cycleTemplates: [CycleTemplate] = []
    var activeCycle: ActiveCycle?
    var display = CalendarDisplaySettings()
    var work = WorkSettings()
    /// "yyyy-MM" → 手动修正的当月基本工时。
    var targets: [String: Double] = [:]
    var records: [DayRecord] = []
    var events: [CalendarEvent] = []
    var countdowns: [Countdown] = []
    var reminders = ReminderSettings()
    var features = FeatureSettings() {
        didSet {
            if enabledModules.shifts != features.shiftsEnabled {
                enabledModules.shifts = features.shiftsEnabled
            }
        }
    }

    // MARK: - v3 扩展字段

    var enabledModules = EnabledModules() {
        didSet {
            if features.shiftsEnabled != enabledModules.shifts {
                features.shiftsEnabled = enabledModules.shifts
            }
        }
    }
    var calendarLayers = CalendarLayers()
    var courseSchedule: CourseScheduleConfig?
    var menstrualConfig: MenstrualCycleConfig?
    var recurringBills: [RecurringCycleItem] = []
    var trackers: [TrackerDefinition] = []
    var trackerLogs: [TrackerLog] = []
    var activeTimer: ActiveTimerSession?
    var moodMoments: [MoodMoment] = []
    var milestones: [LifeMilestone] = []

    /// 首次启动的数据：空日历 + 常用班次、模板与初始追踪器。
    static func makeDefault() -> ScheduleDocument {
        let shifts = ShiftCatalog.base()
        let shiftIds = Set(shifts.map(\.id))
        var document = ScheduleDocument()
        document.shifts = shifts
        document.tags = ShiftCatalog.baseTags()
        document.cycleTemplates = ShiftCatalog.builtInTemplates().filter {
            ShiftCatalog.starterTemplateIDs.contains($0.id)
                && $0.shiftIds.allSatisfy(shiftIds.contains)
        }
        document.trackers = TrackerTemplates.starter(for: .shiftWorker)
        return document
    }

    // MARK: - 查询

    func event(_ id: String) -> CalendarEvent? { events.first { $0.id == id } }
    func shift(_ id: String) -> ShiftDefinition? { shifts.first { $0.id == id } }
    func tag(_ id: String) -> DutyTag? { tags.first { $0.id == id } }
    func record(on date: String) -> DayRecord? { records.first { $0.date == date } }
    func tracker(_ id: UUID) -> TrackerDefinition? { trackers.first { $0.id == id } }

    var activeTrackers: [TrackerDefinition] {
        trackers.filter { !$0.isArchived }.sorted { a, b in
            a.sortOrder == b.sortOrder ? a.name < b.name : a.sortOrder < b.sortOrder
        }
    }

    /// 设置里的「记录天数」：从最早一条排班、日程、追踪或心情记录到今天的天数（含首尾）。
    func recordedDays(today: String) -> Int {
        let earliestRecord = records.lazy.map(\.date).filter { $0 <= today }.min()
        let earliestEvent = events.lazy.map(\.startDate).filter { $0 <= today }.min()
        let earliestLog = trackerLogs.lazy.map(\.dateKey).filter { $0 <= today }.min()
        let earliestMood = moodMoments.lazy.map(\.dateKey).filter { $0 <= today }.min()
        guard let first = [earliestRecord, earliestEvent, earliestLog, earliestMood].compactMap({ $0 }).min(),
              let start = DayNumber.of(first), let end = DayNumber.of(today)
        else { return 0 }
        return end - start + 1
    }

    /// 设置页与选择器里的班次顺序：内置的按固定次序，自定义的排在后面。
    var orderedShifts: [ShiftDefinition] {
        let rank = Dictionary(uniqueKeysWithValues: ShiftID.displayOrder.enumerated().map { ($1, $0) })
        return shifts.enumerated().sorted { left, right in
            let a = rank[left.element.id] ?? 99
            let b = rank[right.element.id] ?? 99
            return a == b ? left.offset < right.offset : a < b
        }.map(\.element)
    }

    func records(in range: ClosedRange<String>) -> [DayRecord] {
        records.filter { range.contains($0.date) }
    }

    func records(inMonths months: [ReportingMonth]) -> [DayRecord] {
        let keys = Set(months.map(\.key))
        return records.filter { keys.contains($0.monthKey) }
    }

    func records(inMonth month: ReportingMonth) -> [DayRecord] {
        records.filter { $0.monthKey == month.key }
    }

    // MARK: - 修改

    mutating func upsert(_ record: DayRecord) {
        if let index = records.firstIndex(where: { $0.date == record.date }) {
            records[index] = record
        } else {
            records.append(record)
            records.sort { $0.date < $1.date }
        }
    }

    mutating func removeRecord(on date: String) {
        records.removeAll { $0.date == date }
    }
}

/// 与设计文档中 `CadenoStoreV3` 名称保持一致的语义别名。
typealias CadenoStoreV3 = ScheduleDocument

extension ScheduleDocument {
    enum CodingKeys: String, CodingKey {
        case dataVersion, careerPreset, shifts, tags, cycleTemplates, activeCycle, display, work, targets, records
        case events, countdowns, reminders, features
        case enabledModules, calendarLayers, courseSchedule, menstrualConfig, recurringBills
        case trackers, trackerLogs, activeTimer, moodMoments, milestones
    }

    /// 逐字段兜底解码：v2 存盘文件无缝升级到 v3，且保持 `features.shiftsEnabled` 与 `enabledModules.shifts` 一致。
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        let rawVersion = try container.decodeIfPresent(Int.self, forKey: .dataVersion) ?? ScheduleDocument.legacyV2Version
        dataVersion = max(rawVersion, ScheduleDocument.version)
        careerPreset = try container.decodeIfPresent(CareerPreset.self, forKey: .careerPreset) ?? .manufacturing
        shifts = try container.decode([ShiftDefinition].self, forKey: .shifts)
        tags = try container.decodeIfPresent([DutyTag].self, forKey: .tags) ?? []
        cycleTemplates = try container.decodeIfPresent([CycleTemplate].self, forKey: .cycleTemplates) ?? []
        activeCycle = try container.decodeIfPresent(ActiveCycle.self, forKey: .activeCycle)
        display = try container.decodeIfPresent(CalendarDisplaySettings.self, forKey: .display) ?? CalendarDisplaySettings()
        work = try container.decodeIfPresent(WorkSettings.self, forKey: .work) ?? WorkSettings()
        targets = try container.decodeIfPresent([String: Double].self, forKey: .targets) ?? [:]
        records = try container.decodeIfPresent([DayRecord].self, forKey: .records) ?? []
        events = (try? container.decodeIfPresent([CalendarEvent].self, forKey: .events)) ?? []
        countdowns = (try? container.decodeIfPresent([Countdown].self, forKey: .countdowns)) ?? []
        reminders = (try? container.decodeIfPresent(ReminderSettings.self, forKey: .reminders)) ?? ReminderSettings()
        features = (try? container.decodeIfPresent(FeatureSettings.self, forKey: .features)) ?? FeatureSettings()

        if let decodedModules = try? container.decodeIfPresent(EnabledModules.self, forKey: .enabledModules) {
            enabledModules = decodedModules
            features.shiftsEnabled = decodedModules.shifts
        } else {
            // 来自 v2 文件：继承原有的 shiftsEnabled 偏好
            enabledModules = EnabledModules(shifts: features.shiftsEnabled)
        }

        calendarLayers = (try? container.decodeIfPresent(CalendarLayers.self, forKey: .calendarLayers)) ?? CalendarLayers()
        courseSchedule = try? container.decodeIfPresent(CourseScheduleConfig.self, forKey: .courseSchedule)
        menstrualConfig = try? container.decodeIfPresent(MenstrualCycleConfig.self, forKey: .menstrualConfig)
        recurringBills = (try? container.decodeIfPresent([RecurringCycleItem].self, forKey: .recurringBills)) ?? []

        if container.contains(.trackers) {
            trackers = (try? container.decodeIfPresent([TrackerDefinition].self, forKey: .trackers)) ?? []
        } else {
            // 首次从 v2 无感升级时，补齐一组常用追踪器模版
            trackers = TrackerTemplates.starter(for: enabledModules.scenePreset)
        }
        trackerLogs = (try? container.decodeIfPresent([TrackerLog].self, forKey: .trackerLogs)) ?? []
        activeTimer = try? container.decodeIfPresent(ActiveTimerSession.self, forKey: .activeTimer)
        moodMoments = (try? container.decodeIfPresent([MoodMoment].self, forKey: .moodMoments)) ?? []
        milestones = (try? container.decodeIfPresent([LifeMilestone].self, forKey: .milestones)) ?? []
    }
}
