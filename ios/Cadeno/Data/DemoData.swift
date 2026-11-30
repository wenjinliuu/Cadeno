import Foundation

/// 截图与界面自查用的示例数据。
///
/// 只有带 `--demo-data` 启动参数时才会用到，正常运行永远读用户自己的数据，也不会写回磁盘。
enum DemoData {

    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("--demo-data")
    }

    /// 一份丰满的「日律 · Cadeno」示例数据：4白2休4夜2休排班、今日日程、倒数日、
    /// 万能追踪器与多周记录（含今日计时弧段）、当月心情玻璃球、里程碑与周期耗材。
    static func document(today: Date = Date()) -> ScheduleDocument {
        var document = CareerPresets.apply(.manufacturing, to: .makeDefault())
        document.enabledModules = ScenePreset.shiftWorker.defaultModules
        document.trackers = TrackerTemplates.starter(for: .shiftWorker)

        let parts = ScheduleCalendar.calendar.dateComponents([.year, .month, .day], from: today)
        let year = parts.year ?? 2026
        let month = (parts.month ?? 1) - 1
        let startYear = month == 0 ? year - 1 : year
        let startMonth = month == 0 ? 11 : month - 1
        let startDate = ScheduleCalendar.key(year: startYear, month: startMonth, day: 1)

        let template = document.cycleTemplates.first { $0.id == "tpl-four-two" }
            ?? document.cycleTemplates[0]
        let cycle = ActiveCycle(id: "cycle-demo",
                                name: template.name,
                                startDate: startDate,
                                shiftIds: template.shiftIds)
        document = CycleGenerator.replace(document, with: cycle, throughYear: year + 1)

        let todayKey = ScheduleCalendar.key(today)
        let tagIds = document.tags.prefix(2).map(\.id)
        for index in document.records.indices {
            let record = document.records[index]
            guard document.shift(record.shiftId)?.countsAsWork == true else { continue }
            if record.date < todayKey { document.records[index].completed = true }
            if let tagId = tagIds.first, record.date.hasSuffix("3") || record.date.hasSuffix("8") {
                document.records[index].tagIds = [tagId]
            }
        }
        document.display.showTags = true

        // 倒数日
        let todayNum = DayNumber.of(todayKey) ?? 0
        document.countdowns = [
            Countdown(id: "cd-demo-1", title: "年度体检", date: DayNumber.key(todayNum + 18),
                      kind: .countdown, color: AccentHex.vividCyan, pinned: true, symbol: "heart.text.square"),
            Countdown(id: "cd-demo-2", title: "跨年旅行", date: DayNumber.key(todayNum + 31),
                      kind: .countdown, color: AccentHex.vividOrange, pinned: true, symbol: "airplane"),
        ]

        // 今日示例日程（映射至 24h 节律表盘）
        document.events = [
            CalendarEvent(id: "evt-demo-1", title: "交接班例会", startDate: todayKey,
                          isAllDay: false, startTime: "08:30", endTime: "09:15",
                          color: AccentHex.navy, symbol: "person.2.fill"),
            CalendarEvent(id: "evt-demo-2", title: "晚上超市采买", startDate: todayKey,
                          isAllDay: false, startTime: "20:30", endTime: "21:20",
                          color: AccentHex.vividGreen, symbol: "cart.fill"),
        ]

        // 周期耗材提醒
        document.recurringBills = [
            RecurringCycleItem(name: "更换双周抛隐形眼镜", iconName: "eye.fill", colorHex: "#32ADE6",
                               intervalDays: 14, startDate: DayNumber.key(todayNum - 12)),
            RecurringCycleItem(name: "净水器滤芯检查", iconName: "drop.triangle.fill", colorHex: "#00C7BE",
                               intervalDays: 90, startDate: DayNumber.key(todayNum - 75)),
        ]

        // 过去 21 天的追踪器流水与心情玻璃球（固定确定性分布，确保快照测试稳定）
        let moods: [MoodLevel] = [.radiant, .calm, .okay, .calm, .tired, .radiant, .calm, .okay, .radiant, .low, .calm, .radiant]
        let teaTags = [["霸王茶姬", "三分糖"], ["喜茶", "少冰"], ["茶百道", "去冰"]]
        var logs: [TrackerLog] = []
        var moments: [MoodMoment] = []

        for offset in 0..<21 {
            let dayKey = DayNumber.key(todayNum - offset)
            let dayDate = ScheduleCalendar.date(from: dayKey) ?? today

            // 早睡打卡（高频连击）
            if offset % 4 != 3 {
                logs.append(TrackerLog(trackerId: TrackerTemplates.earlySleepID, dateKey: dayKey,
                                       timestamp: dayDate, value: 1, tags: ["23点前"]))
            }
            // 喝水数值
            if offset < 14 {
                let ml: Double = offset == 0 ? 1500 : (offset % 3 == 0 ? 1750 : 2000)
                logs.append(TrackerLog(trackerId: TrackerTemplates.waterID, dateKey: dayKey,
                                       timestamp: dayDate, value: ml))
            }
            // 健身计时（隔天一次，含今日晚间 18:10–19:00 弧段）
            if offset % 2 == 0 {
                let start = EventClock.date(key: dayKey, time: "18:10")
                let end = EventClock.date(key: dayKey, time: "19:00")
                logs.append(TrackerLog(trackerId: TrackerTemplates.workoutID, dateKey: dayKey,
                                       timestamp: end, startTime: start, endTime: end,
                                       value: 50 * 60, tags: [offset % 4 == 0 ? "力量训练" : "慢跑"]))
            }
            // 学习专注计时（今日 21:30–22:25 与隔日专注）
            if offset % 3 == 0 || offset == 1 {
                let start = EventClock.date(key: dayKey, time: "21:30")
                let end = EventClock.date(key: dayKey, time: "22:25")
                logs.append(TrackerLog(trackerId: TrackerTemplates.focusID, dateKey: dayKey,
                                       timestamp: end, startTime: start, endTime: end,
                                       value: 55 * 60, tags: ["深度工作"]))
            }
            // 喝奶茶计数 + 轻花销
            if offset == 0 || offset == 4 || offset == 9 || offset == 15 {
                let pick = teaTags[offset % teaTags.count]
                logs.append(TrackerLog(trackerId: TrackerTemplates.milkTeaID, dateKey: dayKey,
                                       timestamp: dayDate, value: 1, costAmount: offset == 4 ? 24 : 21,
                                       tags: pick))
            }
            // 心情玻璃球
            if offset < 14 && offset % 5 != 4 {
                let level = moods[offset % moods.count]
                moments.append(MoodMoment(dateKey: dayKey, timestamp: dayDate, mood: level,
                                          note: offset == 0 ? "今天节奏很顺，下班去跑了个步。" : "",
                                          tags: offset % 2 == 0 ? ["运动爽"] : ["下班自由"]))
            }
        }
        document.trackerLogs = logs.sorted { $0.timestamp > $1.timestamp }
        document.moodMoments = moments.sorted { $0.timestamp > $1.timestamp }

        // 人生里程碑
        document.milestones = [
            LifeMilestone(dateKey: DayNumber.key(todayNum - 24), title: "完成首次 10 公里连续跑",
                          category: .health, note: "配速 5'52\"，状态比预期稳很多"),
            LifeMilestone(dateKey: DayNumber.key(todayNum - 60), title: "启用日律建立生活节律账本",
                          category: .growth, note: "把排班、运动、专注和心情合到一起"),
        ]
        return document
    }
}
