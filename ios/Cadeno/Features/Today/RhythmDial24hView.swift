import SwiftUI

// MARK: - 24 小时三层节律表盘纯数据计算与交互几何（可单元测试）

/// 三层同心轨道，与新 App Icon 三条阶梯胶囊颜色及产品功能一一对应。
enum DialLayer: Int, CaseIterable, Identifiable, Hashable, Sendable {
    case rhythm = 0   // 外环 · 蓝（#2FA4FF）：排班 & 课表底座
    case habits = 1   // 中环 · 绿（#32D583）：专注计时、运动与习惯打卡节点
    case events = 2   // 内环 · 珊瑚橙（#FF6F47）：定时日程与待办时间块

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .rhythm: "排班·课表"
        case .habits: "习惯·专注"
        case .events: "日程"
        }
    }

    var shortLabel: String {
        switch self {
        case .rhythm: "节律"
        case .habits: "习惯"
        case .events: "日程"
        }
    }

    var brandHex: String {
        switch self {
        case .rhythm: "#2FA4FF"
        case .habits: "#32D583"
        case .events: "#FF6F47"
        }
    }

    var gradientLightHex: String {
        switch self {
        case .rhythm: "#41B6FF"
        case .habits: "#42E593"
        case .events: "#FF7F57"
        }
    }

    var gradientDeepHex: String {
        switch self {
        case .rhythm: "#1F94EF"
        case .habits: "#20C371"
        case .events: "#EF5F37"
        }
    }

    var color: Color { Color(hexString: brandHex) }
}

enum DialArcKind: String, Hashable, Sendable {
    case shift
    case course
    case event
    case timer

    /// 0 = 外环蓝（排班/课表），1 = 中环绿（专注/习惯），2 = 内环珊瑚橙（日程）
    var lane: Int {
        switch self {
        case .shift, .course: DialLayer.rhythm.rawValue
        case .timer: DialLayer.habits.rawValue
        case .event: DialLayer.events.rawValue
        }
    }

    var layer: DialLayer {
        DialLayer(rawValue: lane) ?? .events
    }

    var badge: String {
        switch self {
        case .shift: "班次"
        case .course: "课程"
        case .event: "日程"
        case .timer: "专注"
        }
    }
}

/// 弧段背后的业务目标，用于直拖改时间、勾选完成或打开完整编辑抽屉。
enum DialArcTarget: Hashable, Sendable {
    case event(eventId: String, occurrenceDate: String, isRepeating: Bool, isCompleted: Bool)
    case shift(dateKey: String, shiftId: String, isOvernightContinuation: Bool)
    case course(courseId: UUID)
    case timerLog(logId: UUID, trackerId: UUID)
    case activeTimer(trackerId: UUID)

    var isTimeEditable: Bool {
        switch self {
        case .event:
            return true
        case let .shift(_, _, isOvernight):
            return !isOvernight
        case .course, .timerLog, .activeTimer:
            return false
        }
    }
}

struct DialArc: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let kind: DialArcKind
    /// 0...1440 分钟（0 = 00:00, 1440 = 24:00）
    let startMinute: Double
    let endMinute: Double
    let colorHex: String
    let symbol: String
    let timeText: String
    let target: DialArcTarget

    var durationMinutes: Double { max(0, endMinute - startMinute) }
    var isEditable: Bool { target.isTimeEditable }
    var isCompleted: Bool {
        if case let .event(_, _, _, done) = target { return done }
        return false
    }
}

/// 当日在中环（绿）上点亮的习惯打卡 / 计数 / 数值记录节点。
struct DialHabitNode: Identifiable, Hashable, Sendable {
    let id: String
    let trackerId: UUID
    let title: String
    let symbol: String
    let colorHex: String
    /// 0...1440 分钟
    let minute: Double
    let valueLabel: String
}

enum DialDragMode: Hashable, Sendable {
    case startHandle
    case endHandle
    case moveBody(initialMinute: Double)
}

enum RhythmDialMath {

    struct Summary: Hashable, Sendable {
        let arcs: [DialArc]
        let habitNodes: [DialHabitNode]
        let completedHabits: Int
        let totalHabits: Int
        let busyHours: Double
        let freeHours: Double
    }

    static func build(for dateKey: String, document: ScheduleDocument, now: Date = Date()) -> Summary {
        var arcs: [DialArc] = []
        var habitNodes: [DialHabitNode] = []

        // 1. 外环（蓝）：昨日跨零点班次的今晨延续段 + 今日主班次 + 课程
        if document.enabledModules.shifts,
           let todayNum = DayNumber.of(dateKey) {
            let yesterdayKey = DayNumber.key(todayNum - 1)
            if let yRec = document.record(on: yesterdayKey), yRec.planned,
               let yShift = document.shift(yRec.shiftId), !yShift.isRest {
                let times = yRec.times(for: yShift)
                if let s = EventClock.minutes(times.start), let e = EventClock.minutes(times.end), e <= s, e > 0 {
                    arcs.append(DialArc(
                        id: "shift-prev-\(yesterdayKey)",
                        title: "\(yShift.name)（跨夜延续）",
                        kind: .shift,
                        startMinute: 0,
                        endMinute: Double(e),
                        colorHex: DialLayer.rhythm.brandHex,
                        symbol: "moon.fill",
                        timeText: "00:00–\(times.end)",
                        target: .shift(dateKey: yesterdayKey, shiftId: yShift.id, isOvernightContinuation: true)
                    ))
                }
            }

            if let rec = document.record(on: dateKey), rec.planned,
               let shift = document.shift(rec.shiftId), !shift.isRest {
                let times = rec.times(for: shift)
                if let s = EventClock.minutes(times.start), let e = EventClock.minutes(times.end) {
                    let crosses = e <= s
                    let endMin = crosses ? 1440 : e
                    if endMin > s {
                        arcs.append(DialArc(
                            id: "shift-\(dateKey)-\(shift.id)",
                            title: shift.name,
                            kind: .shift,
                            startMinute: Double(s),
                            endMinute: Double(endMin),
                            colorHex: DialLayer.rhythm.brandHex,
                            symbol: crosses ? "moon.stars.fill" : "sun.max.fill",
                            timeText: crosses ? "\(times.start)–次日 \(times.end)" : "\(times.start)–\(times.end)",
                            target: .shift(dateKey: dateKey, shiftId: shift.id, isOvernightContinuation: false)
                        ))
                    }
                }
            }
        }

        if document.enabledModules.courses {
            for course in CourseScheduleEngine.courses(on: dateKey, config: document.courseSchedule) {
                if let s = EventClock.minutes(course.startTime), let e = EventClock.minutes(course.endTime), e > s {
                    arcs.append(DialArc(
                        id: "course-\(course.id.uuidString)",
                        title: course.name,
                        kind: .course,
                        startMinute: Double(s),
                        endMinute: Double(e),
                        colorHex: DialLayer.rhythm.brandHex,
                        symbol: "graduationcap.fill",
                        timeText: "\(course.startTime)–\(course.endTime)",
                        target: .course(courseId: course.id)
                    ))
                }
            }
        }

        // 2. 中环（绿）：今日专注/健身计时弧段 + 习惯打卡/计数/数值记录星点
        var completedHabits = 0
        let activeTrackers = document.enabledModules.trackers ? document.activeTrackers : []
        if document.enabledModules.trackers {
            for tracker in activeTrackers {
                if TrackerEngine.isCompleted(for: tracker, on: dateKey, in: document.trackerLogs) {
                    completedHabits += 1
                }
            }

            let todayLogs = document.trackerLogs.filter { $0.dateKey == dateKey }
            var seenNonTimedTracker: Set<UUID> = []
            for log in todayLogs {
                guard let tracker = document.tracker(log.trackerId) else { continue }
                if let startDate = log.startTime {
                    let endDate = log.endTime ?? startDate.addingTimeInterval(log.value)
                    let startComps = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: startDate)
                    let endComps = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: endDate)
                    let s = Double((startComps.hour ?? 0) * 60 + (startComps.minute ?? 0))
                    var e = Double((endComps.hour ?? 0) * 60 + (endComps.minute ?? 0))
                    if e <= s { e = min(1440, s + max(15, log.value / 60)) }
                    let startStr = String(format: "%02d:%02d", startComps.hour ?? 0, startComps.minute ?? 0)
                    let endStr = String(format: "%02d:%02d", endComps.hour ?? 0, endComps.minute ?? 0)
                    arcs.append(DialArc(
                        id: "timer-\(log.id.uuidString)",
                        title: tracker.name,
                        kind: .timer,
                        startMinute: s,
                        endMinute: max(s + 15, e),
                        colorHex: DialLayer.habits.brandHex,
                        symbol: tracker.iconName,
                        timeText: "\(startStr)–\(endStr)",
                        target: .timerLog(logId: log.id, trackerId: tracker.id)
                    ))
                } else if !seenNonTimedTracker.contains(tracker.id) {
                    seenNonTimedTracker.insert(tracker.id)
                    let comps = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: log.timestamp)
                    var minute = Double((comps.hour ?? 9) * 60 + (comps.minute ?? 0))
                    // DemoData 等仅按天构造的午夜时间戳（00:00）散开到日间黄金时段，避免全部重叠在 00 点
                    if minute < 5 {
                        minute = Double(480 + (tracker.sortOrder % 8) * 95)
                    }
                    let dayTotal = TrackerEngine.dayTotal(for: tracker, on: dateKey, in: document.trackerLogs)
                    habitNodes.append(DialHabitNode(
                        id: "habit-\(tracker.id.uuidString)",
                        trackerId: tracker.id,
                        title: tracker.name,
                        symbol: tracker.iconName,
                        colorHex: tracker.colorHex,
                        minute: min(1420, max(20, minute)),
                        valueLabel: TrackerEngine.formattedValue(dayTotal, for: tracker)
                    ))
                }
            }

            if let active = document.activeTimer,
               ScheduleCalendar.key(active.originStart) == dateKey,
               let tracker = document.tracker(active.trackerId) {
                let sc = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: active.originStart)
                let nc = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: now)
                let s = Double((sc.hour ?? 0) * 60 + (sc.minute ?? 0))
                let e = max(s + 15, Double((nc.hour ?? 0) * 60 + (nc.minute ?? 0)))
                let startStr = String(format: "%02d:%02d", sc.hour ?? 0, sc.minute ?? 0)
                arcs.append(DialArc(
                    id: "active-timer",
                    title: "\(tracker.name)（进行中）",
                    kind: .timer,
                    startMinute: s,
                    endMinute: min(1440, e),
                    colorHex: DialLayer.habits.brandHex,
                    symbol: tracker.iconName,
                    timeText: "\(startStr)–现在",
                    target: .activeTimer(trackerId: tracker.id)
                ))
            }
        }

        // 3. 内环（珊瑚橙）：今日定时日程时间块
        let shiftDays = EventEngine.shiftDays(of: document)
        let occurrences = EventEngine.occurrences(of: document.events, on: dateKey, shiftDays: shiftDays)
        for occ in occurrences where !occ.event.isAllDay {
            if let s = EventClock.minutes(occ.event.startTime), let e = EventClock.minutes(occ.event.endTime) {
                let endMin = e > s ? e : min(1440, s + 60)
                arcs.append(DialArc(
                    id: "evt-\(occ.id)",
                    title: occ.event.title,
                    kind: .event,
                    startMinute: Double(s),
                    endMinute: Double(endMin),
                    colorHex: DialLayer.events.brandHex,
                    symbol: occ.event.symbol ?? "calendar",
                    timeText: occ.event.timeLabel,
                    target: .event(eventId: occ.event.id,
                                   occurrenceDate: occ.startKey,
                                   isRepeating: occ.event.recurrence.isRepeating,
                                   isCompleted: occ.isCompleted)
                ))
            }
        }

        // 合并占用区间计算净忙碌与自由空隙时长
        let intervals = arcs.map { ($0.startMinute, $0.endMinute) }.sorted { $0.0 < $1.0 }
        var merged: [(Double, Double)] = []
        for interval in intervals {
            if let last = merged.last, interval.0 <= last.1 {
                merged[merged.count - 1].1 = max(last.1, interval.1)
            } else {
                merged.append(interval)
            }
        }
        let busyMinutes = merged.reduce(0.0) { $0 + max(0, $1.1 - $1.0) }
        let busyHours = busyMinutes / 60.0
        let freeHours = max(0, 24.0 - busyHours)
        return Summary(
            arcs: arcs,
            habitNodes: habitNodes,
            completedHabits: completedHabits,
            totalHabits: activeTrackers.count,
            busyHours: busyHours,
            freeHours: freeHours
        )
    }

    // MARK: - 表盘坐标与拖拽调时纯数学函数

    /// 将表盘上的点击/拖拽点换算成 0..<1440 分钟（12 点钟方向为 00:00，顺时针旋转）。
    static func minute(for point: CGPoint, center: CGPoint) -> Double {
        var angle = atan2(point.y - center.y, point.x - center.x) + .pi / 2
        if angle < 0 { angle += 2 * .pi }
        return angle / (2 * .pi) * 1440.0
    }

    /// 按步长（默认 15 分钟）吸附，便于单手精准调时。
    static func snap(_ minute: Double, step: Int = 15) -> Int {
        guard step > 1 else { return max(0, min(1439, Int(minute.rounded()))) }
        let rounded = Int((minute / Double(step)).rounded()) * step
        return max(0, min(1439, rounded))
    }

    /// 计算弧段在直拖起止端点或整段平移后的新起止分钟（保持至少 15 分钟，不越过 00:00 / 23:59）。
    static func adjustedRange(originalStart: Int,
                              originalEnd: Int,
                              mode: DialDragMode,
                              pointerMinute: Double,
                              step: Int = 15) -> (start: Int, end: Int) {
        let minDuration = 15
        let safeStart = max(0, min(1439 - minDuration, originalStart))
        let safeEnd = max(safeStart + minDuration, min(1439, originalEnd))
        let duration = safeEnd - safeStart

        switch mode {
        case .startHandle:
            let nextStart = min(safeEnd - minDuration, snap(pointerMinute, step: step))
            return (max(0, nextStart), safeEnd)

        case .endHandle:
            let snapped = snap(pointerMinute, step: step)
            let nextEnd = max(safeStart + minDuration, snapped)
            return (safeStart, min(1439, nextEnd))

        case let .moveBody(initialMinute):
            // 处理跨 00:00 零点时的最短有向角差
            var delta = pointerMinute - initialMinute
            if delta > 720 { delta -= 1440 }
            if delta < -720 { delta += 1440 }
            let snappedDelta = Int((delta / Double(step)).rounded()) * step
            let nextStart = max(0, min(1439 - duration, safeStart + snappedDelta))
            return (nextStart, nextStart + duration)
        }
    }

    /// 找出紫色指针指向某一时刻时，三层轨道上正覆盖该时刻的全部弧段。
    static func activeArcs(at minute: Double, in arcs: [DialArc]) -> [DialArc] {
        arcs.filter { minute >= $0.startMinute && minute <= $0.endMinute }
            .sorted { $0.kind.lane < $1.kind.lane }
    }

    /// 根据触摸点距圆心的距离判断最接近哪一层轨道。
    static func nearestLayer(distance: CGFloat, outerR: CGFloat, midR: CGFloat, innerR: CGFloat) -> DialLayer {
        let d0 = abs(distance - outerR)
        let d1 = abs(distance - midR)
        let d2 = abs(distance - innerR)
        if d0 <= d1 && d0 <= d2 { return .rhythm }
        if d1 <= d2 { return .habits }
        return .events
    }

    /// 表盘某角度（分钟）在指定半径上的笛卡尔坐标。
    static func point(minute: Double, radius: CGFloat, center: CGPoint) -> CGPoint {
        let angle = minute / 1440.0 * 2.0 * .pi - .pi / 2
        return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
    }
}

// MARK: - 24 小时三层清透玻璃指针节律表盘（无卡片底，直接呈现于纯白 / 纯黑画布）

struct RhythmDial24hView: View {
    let dateKey: String
    let document: ScheduleDocument
    let onAdjustTimeline: () -> Void
    let onCreateEventAt: (Int) -> Void
    let onEditEventId: (String, String) -> Void
    let onToggleEventCompletion: (String, String) -> Void
    let onCommitEventTime: (String, Int, Int) -> Void
    let onCommitShiftTime: (String, Int, Int) -> Void
    let onOpenShiftEditor: () -> Void
    let onOpenTimer: () -> Void
    let onOpenHabits: () -> Void
    let onOpenMood: () -> Void
    let onOpenCountdown: (Countdown) -> Void

    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedArcID: String?
    @State private var focusedLayer: DialLayer?
    /// 用户主动拨动紫色玻璃针或点按空白时段时的目标分钟（nil 表示跟随真实时钟实时微转）
    @State private var scrubbedMinute: Double?
    /// 拖动弧段或起止端点时的实时预览区间（未松手前即时反馈，松手落盘）
    @State private var liveDragPreview: (arcID: String, start: Int, end: Int)?
    @State private var activeDrag: ActiveDialDrag?
    @State private var hapticQuarterTick: Int = -1

    private enum ActiveDialDrag: Equatable {
        case pointer
        case arc(arc: DialArc, mode: DialDragMode)
    }

    // 316pt 大表盘核心几何：三层同心胶囊轨道 + 中央净空读数区 + 宽松报时刻度边距
    private let dialSize: CGFloat = 316
    private var center: CGPoint { CGPoint(x: dialSize / 2, y: dialSize / 2) }
    private let outerRadius: CGFloat = 115
    private let middleRadius: CGFloat = 92
    private let innerRadius: CGFloat = 70

    private func radius(for layer: DialLayer) -> CGFloat {
        switch layer {
        case .rhythm: outerRadius
        case .habits: middleRadius
        case .events: innerRadius
        }
    }

    private func strokeWidth(for layer: DialLayer) -> CGFloat {
        switch layer {
        case .rhythm: 16.5
        case .habits: 15.5
        case .events: 14.5
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let summary = RhythmDialMath.build(for: dateKey, document: document, now: ctx.date)
            let displayArcs = resolvedArcs(from: summary.arcs)
            let selectedArc = displayArcs.first { $0.id == selectedArcID }
            let liveMinutes = exactMinute(from: ctx.date)
            let pointerMinutes = scrubbedMinute ?? liveMinutes
            let activeUnderPointer = RhythmDialMath.activeArcs(at: pointerMinutes, in: displayArcs)

            VStack(spacing: 14) {
                // 顶部两枚表盘外围微组件（左：今日排班/课表 · 右：习惯进度）
                topComplicationsRow(summary: summary)

                // 核心 24 小时三层圆形表盘（直接浮于纯白/纯黑画布，无卡片外框）
                ZStack {
                    dialCanvas(
                        arcs: displayArcs,
                        habitNodes: summary.habitNodes,
                        selectedID: selectedArcID,
                        focusedLayer: focusedLayer
                    )
                    .frame(width: dialSize, height: dialSize)
                    .contentShape(Circle())
                    .onTapGesture { location in
                        handleTap(at: location, in: displayArcs)
                    }

                    // 紫色清透玻璃指针（实时微转，且可直接按住针体 360° 顺滑拨动，不与页面纵向滚动冲突）
                    purpleGlassPointer(at: pointerMinutes, isScrubbing: scrubbedMinute != nil || activeDrag == .pointer)
                        .frame(width: dialSize, height: dialSize)

                    // 选中可编辑弧段的起止触控拖拽手柄（高优先级圆周拖动手势，360° 不被 ScrollView 抢占）
                    if let arc = selectedArc, arc.isEditable {
                        arcDragHandles(for: arc)
                            .frame(width: dialSize, height: dialSize)
                    }

                    // 表盘中央净空读数区
                    centerReadout(
                        now: ctx.date,
                        summary: summary,
                        selectedArc: selectedArc,
                        pointerMinutes: pointerMinutes,
                        activeUnderPointer: activeUnderPointer
                    )
                    .frame(width: 112, height: 112)
                    .allowsHitTesting(false)
                }
                .frame(width: dialSize, height: dialSize)
                .coordinateSpace(name: "CadenoDialSpace")
                .sensoryFeedback(.selection, trigger: hapticQuarterTick)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dialAccessibilityLabel(summary: summary, selectedArc: selectedArc, pointerMinutes: pointerMinutes))
                .accessibilityHint("轻点三层弧段选中并拖动起止端点调时，按住紫色玻璃针可旋转查看任意时刻，点空白处可新建日程")

                // 底部两枚表盘外围微组件（左：今日心情笑脸球 · 右：临近倒数日或快捷新建）
                bottomComplicationsRow(summary: summary)

                // 动态浮层条：选中弧段时进入直拖调时/快捷编辑条；拨动指针时进入此刻快捷新建条；平时展示三层色标图例
                dynamicInspectorStrip(
                    selectedArc: selectedArc,
                    pointerMinutes: pointerMinutes,
                    activeUnderPointer: activeUnderPointer
                )
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - 四角外围微组件（融合排班 / 习惯 / 心情 / 倒数日，均带 >=44pt 触控热区）

    private func topComplicationsRow(summary: RhythmDialMath.Summary) -> some View {
        let todayRecord = document.record(on: dateKey)
        let todayShift = todayRecord.flatMap { $0.planned ? document.shift($0.shiftId) : nil }
        let todayCourses = document.enabledModules.courses
            ? CourseScheduleEngine.courses(on: dateKey, config: document.courseSchedule)
            : []

        return GlassGroup(spacing: 10) {
            HStack(spacing: 10) {
                if document.enabledModules.shifts {
                    Button(action: onOpenShiftEditor) {
                        HStack(spacing: 7) {
                            if let shift = todayShift, let rec = todayRecord {
                                Circle()
                                    .fill(Palette.brandBlue)
                                    .frame(width: 8, height: 8)
                                Text(shift.name)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.primary)
                                let range = rec.fullRange(for: shift)
                                if !range.isEmpty {
                                    Text(range)
                                        .font(.caption2.weight(.medium))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Image(systemName: "calendar.badge.plus")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.brandBlue)
                                Text("安排班次")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandBlue, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel(todayShift.map { "今日班次：\($0.name)，点按调整" } ?? "今日未排班，点按安排班次")
                } else if !todayCourses.isEmpty {
                    Button(action: onAdjustTimeline) {
                        HStack(spacing: 6) {
                            Image(systemName: "graduationcap.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Palette.brandBlue)
                            Text("今日 \(todayCourses.count) 节课")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandBlue, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("今日 \(todayCourses.count) 节课程，查看时间轴")
                }

                Spacer(minLength: 4)

                if document.enabledModules.trackers && summary.totalHabits > 0 {
                    Button(action: onOpenHabits) {
                        HStack(spacing: 7) {
                            miniHabitRing(done: summary.completedHabits, total: summary.totalHabits)
                            Text("\(summary.completedHabits)/\(summary.totalHabits) 习惯")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandGreen, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("今日习惯已完成 \(summary.completedHabits) 项，共 \(summary.totalHabits) 项，点按快速打卡")
                }
            }
        }
    }

    private func bottomComplicationsRow(summary: RhythmDialMath.Summary) -> some View {
        let todayMood = document.moodMoments.first { $0.dateKey == dateKey }
        let nearestCountdown = document.enabledModules.countdowns
            ? CountdownMath.sorted(document.countdowns, today: dateKey).first
            : nil

        return GlassGroup(spacing: 10) {
            HStack(spacing: 10) {
                if document.enabledModules.moodJar {
                    Button(action: onOpenMood) {
                        HStack(spacing: 7) {
                            if let latest = todayMood {
                                MoodSmileyOrb(mood: latest.mood, size: 22)
                                Text(latest.mood.shortLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                            } else {
                                Image(systemName: "face.smiling")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Palette.orange)
                                Text("记心情")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: todayMood.map { Color(hexString: $0.mood.colorHex) } ?? Palette.orange, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel(todayMood.map { "今日心情：\($0.mood.label)，点按再记一颗笑脸球" } ?? "记录今日心情笑脸球")
                }

                Spacer(minLength: 4)

                if let active = document.activeTimer, let tracker = document.tracker(active.trackerId) {
                    Button(action: onOpenTimer) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Palette.brandGreen)
                                .frame(width: 7, height: 7)
                            Text("\(tracker.name)计时中")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandGreen, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("查看正在进行的\(tracker.name)计时")
                } else if let (cd, status) = nearestCountdown {
                    Button {
                        onOpenCountdown(cd)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: cd.symbol ?? "hourglass")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.brandCoral)
                            Text(cd.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(status.isToday ? "今天" : "\(status.days)天")
                                .font(.caption2.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Palette.brandCoral)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandCoral, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("倒数日 \(cd.title)，\(status.isToday ? "就是今天" : "还有 \(status.days) 天")")
                } else {
                    Button {
                        onCreateEventAt(RhythmDialMath.snap(exactMinute(from: Date()) + 30, step: 30))
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Palette.brandCoral)
                            Text("记日程")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .glassPill(tint: Palette.brandCoral, interactive: true)
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("快捷新建今日日程")
                }
            }
        }
    }

    private func miniHabitRing(done: Int, total: Int) -> some View {
        let ratio = total > 0 ? Double(done) / Double(total) : 0
        return ZStack {
            Circle()
                .stroke(Palette.brandGreen.opacity(0.22), lineWidth: 2.6)
            Circle()
                .trim(from: 0, to: max(0.05, ratio))
                .stroke(Palette.brandGreen, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 16, height: 16)
        .accessibilityHidden(true)
    }

    // MARK: - 表盘核心 Canvas（三层同心胶囊轨道 + 24h 精密刻度 + 习惯星点）

    private func dialCanvas(arcs: [DialArc],
                            habitNodes: [DialHabitNode],
                            selectedID: String?,
                            focusedLayer: DialLayer?) -> some View {
        let isDark = colorScheme == .dark
        return Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)

            // 1. 24 小时精致外圈刻度与 00/06/12/18 报时文字
            for hour in 0..<24 {
                let angle = Double(hour) / 24.0 * 2.0 * .pi - .pi / 2
                let major = hour % 6 == 0
                let mid = hour % 3 == 0 && !major
                let tickInner = outerRadius + 13
                let tickOuter = outerRadius + (major ? 20 : (mid ? 17.5 : 15.5))
                var tick = Path()
                tick.move(to: CGPoint(x: c.x + cos(angle) * tickInner, y: c.y + sin(angle) * tickInner))
                tick.addLine(to: CGPoint(x: c.x + cos(angle) * tickOuter, y: c.y + sin(angle) * tickOuter))
                context.stroke(
                    tick,
                    with: .color(Color.primary.opacity(major ? 0.45 : (mid ? 0.22 : 0.12))),
                    style: StrokeStyle(lineWidth: major ? 1.8 : 1.0, lineCap: .round)
                )

                if major {
                    let labelR = outerRadius + 32
                    let pt = CGPoint(x: c.x + cos(angle) * labelR, y: c.y + sin(angle) * labelR)
                    let text = Text(String(format: "%02d", hour))
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                    context.draw(text, at: pt, anchor: .center)
                }
            }

            // 2. 三层标志性同心轨道底槽（始终保留外蓝 / 中绿 / 内珊瑚橙三层秩序感）
            for layer in DialLayer.allCases {
                let r = radius(for: layer)
                let w = strokeWidth(for: layer)
                let dimmed = focusedLayer != nil && focusedLayer != layer
                let baseAlpha: Double = isDark ? 0.17 : 0.11
                let track = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                context.stroke(
                    track,
                    with: .color(layer.color.opacity(dimmed ? baseAlpha * 0.45 : baseAlpha)),
                    style: StrokeStyle(lineWidth: w, lineCap: .round)
                )
            }

            // 3. 中环（绿）当日已打卡习惯微光珠点
            let habitDimmed = (focusedLayer != nil && focusedLayer != .habits) || (selectedID != nil)
            for node in habitNodes {
                let pt = RhythmDialMath.point(minute: node.minute, radius: middleRadius, center: c)
                let dotR: CGFloat = 5.2
                let rect = CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Palette.brandGreen.opacity(habitDimmed ? 0.35 : 0.95))
                )
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(Color.white.opacity(isDark ? 0.45 : 0.85)),
                    lineWidth: 1.4
                )
            }

            // 4. 三层胶囊弧段（图标同源渐层 + 柔和镜面内高光）
            for arc in arcs {
                let layer = arc.kind.layer
                let r = radius(for: layer)
                let baseW = strokeWidth(for: layer)
                let isSelected = selectedID == arc.id
                let layerDimmed = focusedLayer != nil && focusedLayer != layer
                let dimmed = (selectedID != nil && !isSelected) || layerDimmed

                let startAngle = Angle.radians(arc.startMinute / 1440.0 * 2.0 * .pi - .pi / 2)
                // 极短事件保留可见最小弧度，呈现饱满胶囊端点
                let minSpan = 14.0
                let effectiveEnd = max(arc.startMinute + minSpan, arc.endMinute)
                let endAngle = Angle.radians(min(1440.0, effectiveEnd) / 1440.0 * 2.0 * .pi - .pi / 2)

                var path = Path()
                path.addArc(center: c, radius: r, startAngle: startAngle, endAngle: endAngle, clockwise: false)

                let opacity: Double = arc.isCompleted
                    ? (dimmed ? 0.20 : 0.48)
                    : (dimmed ? 0.24 : 0.94)

                let lightCol = Color(hexString: layer.gradientLightHex).opacity(opacity)
                let deepCol = Color(hexString: layer.gradientDeepHex).opacity(opacity)

                if isSelected {
                    // 选中态外围柔光晕
                    context.stroke(
                        path,
                        with: .color(layer.color.opacity(0.26)),
                        style: StrokeStyle(lineWidth: baseW + 8, lineCap: .round)
                    )
                }

                context.stroke(
                    path,
                    with: .linearGradient(
                        Gradient(colors: [lightCol, deepCol]),
                        startPoint: CGPoint(x: c.x - r, y: c.y - r),
                        endPoint: CGPoint(x: c.x + r, y: c.y + r)
                    ),
                    style: StrokeStyle(lineWidth: isSelected ? baseW + 2.5 : baseW, lineCap: .round)
                )

                // 胶囊中心一道极轻镜面高光带，呼应液态玻璃图标质感
                if !dimmed {
                    context.stroke(
                        path,
                        with: .color(Color.white.opacity(isDark ? 0.16 : 0.26)),
                        style: StrokeStyle(lineWidth: max(2, baseW * 0.22), lineCap: .round)
                    )
                }
            }
        }
    }

    // MARK: - 紫色清透玻璃指针（精确 10–12pt 纤细玻璃针贯穿三层彩色轨道，支持实时微转与手指旋转）

    private func purpleGlassPointer(at minute: Double, isScrubbing: Bool) -> some View {
        let degrees = (minute / 1440.0) * 360.0
        // 指针从内环内侧起笔，完整贯穿内/中/外三层彩色轨道直至刻度外缘，完全不遮挡圆心读数
        let innerEdge = innerRadius - 14
        let outerEdge = outerRadius + 16
        let bladeLength = outerEdge - innerEdge
        let bladeWidth: CGFloat = isScrubbing ? 12 : 10
        let midOffset = -(innerEdge + bladeLength / 2)

        return ZStack {
            // 外层 40pt 隐形手指抓取区，内层严格锁定 10–12pt 清透紫玻璃细针几何，避免系统玻璃最小半径膨胀成圆盘
            ZStack {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hexString: "#B794FF").opacity(isScrubbing ? 0.72 : 0.56),
                                Palette.brandViolet.opacity(isScrubbing ? 0.66 : 0.48),
                                Color(hexString: "#6D28D9").opacity(isScrubbing ? 0.74 : 0.58),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay {
                        // 玻璃边缘镜面高光描边
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(0.92),
                                        Color(hexString: "#DDD6FE").opacity(0.42),
                                        .white.opacity(0.68),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    }
                    .overlay(alignment: .leading) {
                        // 玻璃纵脊微光高光丝
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(0.75), .white.opacity(0.14)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 2)
                            .padding(.vertical, 6)
                            .padding(.leading, 2)
                    }
                    .overlay(alignment: .top) {
                        // 外端精巧时刻晶珠（准确指向当前刻度）
                        Circle()
                            .fill(.white)
                            .frame(width: isScrubbing ? 8 : 6.5, height: isScrubbing ? 8 : 6.5)
                            .overlay(Circle().strokeBorder(Palette.brandViolet, lineWidth: 1.8))
                            .padding(.top, 3)
                    }
                    .frame(width: bladeWidth, height: bladeLength)
                    .shadow(color: Palette.brandViolet.opacity(isScrubbing ? 0.42 : 0.24), radius: isScrubbing ? 8 : 5, y: 2)
            }
            .frame(width: 40, height: bladeLength + 12)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.snappy(duration: 0.24)) {
                    selectedArcID = nil
                    scrubbedMinute = scrubbedMinute == nil ? minute : nil
                }
            }
            .highPriorityGesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .named("CadenoDialSpace"))
                    .onChanged { value in
                        activeDrag = .pointer
                        selectedArcID = nil
                        let nowMin = RhythmDialMath.minute(for: value.location, center: center)
                        let quarter = RhythmDialMath.snap(nowMin, step: 15)
                        if quarter != hapticQuarterTick { hapticQuarterTick = quarter }
                        scrubbedMinute = nowMin
                    }
                    .onEnded { _ in
                        activeDrag = nil
                    }
            )
            .offset(y: midOffset)
            .rotationEffect(.degrees(degrees))
            .animation(activeDrag == nil ? .interactiveSpring(response: 0.36, dampingFraction: 0.84) : nil, value: scrubbedMinute)
        }
    }

    // MARK: - 选中弧段起止拖拽手柄（44×44 触控热区，支持直接拖拽起止时间）

    private func arcDragHandles(for arc: DialArc) -> some View {
        let layer = arc.kind.layer
        let r = radius(for: layer)
        let startPt = RhythmDialMath.point(minute: arc.startMinute, radius: r, center: center)
        let endPt = RhythmDialMath.point(minute: arc.endMinute, radius: r, center: center)
        let midMin = (arc.startMinute + arc.endMinute) / 2.0
        let midPt = RhythmDialMath.point(minute: midMin, radius: r, center: center)

        return ZStack {
            // 中段平移手柄（拖着整条日程/班次在 24h 表盘上平滑移动）
            if arc.durationMinutes >= 45 {
                Circle()
                    .fill(layer.color.opacity(0.001))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
                    .position(midPt)
                    .highPriorityGesture(arcHandleDragGesture(arc: arc, mode: .moveBody(initialMinute: midMin)))
            }

            handleDot(color: layer.color)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .position(startPt)
                .highPriorityGesture(arcHandleDragGesture(arc: arc, mode: .startHandle))

            handleDot(color: layer.color)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .position(endPt)
                .highPriorityGesture(arcHandleDragGesture(arc: arc, mode: .endHandle))
        }
    }

    private func arcHandleDragGesture(arc: DialArc, mode: DialDragMode) -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named("CadenoDialSpace"))
            .onChanged { value in
                let baseArc: DialArc
                let activeMode: DialDragMode
                if case let .arc(existing, existingMode) = activeDrag {
                    baseArc = existing
                    activeMode = existingMode
                } else {
                    baseArc = arc
                    if case .moveBody = mode {
                        activeMode = .moveBody(initialMinute: RhythmDialMath.minute(for: value.startLocation, center: center))
                    } else {
                        activeMode = mode
                    }
                    activeDrag = .arc(arc: baseArc, mode: activeMode)
                }

                let nowMin = RhythmDialMath.minute(for: value.location, center: center)
                let next = RhythmDialMath.adjustedRange(
                    originalStart: Int(baseArc.startMinute.rounded()),
                    originalEnd: Int(baseArc.endMinute.rounded()),
                    mode: activeMode,
                    pointerMinute: nowMin,
                    step: 15
                )
                let tick = next.start * 1440 + next.end
                if tick != hapticQuarterTick { hapticQuarterTick = tick }
                liveDragPreview = (arcID: baseArc.id, start: next.start, end: next.end)
            }
            .onEnded { _ in
                if case let .arc(baseArc, _) = activeDrag,
                   let preview = liveDragPreview,
                   preview.arcID == baseArc.id {
                    commitDrag(arc: baseArc, start: preview.start, end: preview.end)
                }
                activeDrag = nil
                liveDragPreview = nil
            }
    }

    private func handleDot(color: Color) -> some View {
        Circle()
            .fill(.white)
            .frame(width: 18, height: 18)
            .overlay(Circle().strokeBorder(color, lineWidth: 3))
            .shadow(color: color.opacity(0.36), radius: 5, y: 2)
            .accessibilityHidden(true)
    }

    // MARK: - 表盘圆心净空读数

    private func centerReadout(now: Date,
                               summary: RhythmDialMath.Summary,
                               selectedArc: DialArc?,
                               pointerMinutes: Double,
                               activeUnderPointer: [DialArc]) -> some View {
        VStack(spacing: 3) {
            if let arc = selectedArc {
                Image(systemName: arc.symbol)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(arc.kind.layer.color)
                Text(arc.title)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(arc.timeText)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Text(arc.isEditable ? "拖动端点调时" : arc.kind.badge)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(arc.kind.layer.color)
            } else if scrubbedMinute != nil {
                Text("指针时刻")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(Palette.brandViolet)
                Text(EventClock.text(RhythmDialMath.snap(pointerMinutes, step: 5)))
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.brandViolet)
                if let top = activeUnderPointer.last {
                    Text(top.title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("空闲 · 可新建")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Palette.brandGreen)
                }
            } else {
                Text(clockText(from: now))
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(String(format: "自由 %.1fh", summary.freeHours))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.brandGreen)
                Text(summary.arcs.isEmpty ? "点圆环安排今日" : "共 \(summary.arcs.count) 段节律")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .multilineTextAlignment(.center)
        .animation(.snappy(duration: 0.2), value: selectedArcID)
        .animation(.snappy(duration: 0.2), value: scrubbedMinute != nil)
    }

    // MARK: - 表盘下方动态控制条（选中编辑 / 指针此刻新建 / 三层图例）

    @ViewBuilder
    private func dynamicInspectorStrip(selectedArc: DialArc?,
                                       pointerMinutes: Double,
                                       activeUnderPointer: [DialArc]) -> some View {
        if let arc = selectedArc {
            selectedArcActionBar(arc)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if let scrubbed = scrubbedMinute {
            scrubbedPointerActionBar(minute: scrubbed, activeArcs: activeUnderPointer)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            layerLegendBar
                .transition(.opacity)
        }
    }

    private func selectedArcActionBar(_ arc: DialArc) -> some View {
        let layerColor = arc.kind.layer.color
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(layerColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 1) {
                    Text(arc.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Text("\(arc.kind.badge) · \(arc.timeText)（\(HoursFormatter.compact(arc.durationMinutes / 60))h）")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button {
                    withAnimation(.snappy(duration: 0.22)) { selectedArcID = nil }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("关闭当前弧段详情")
            }

            HStack(spacing: 8) {
                if arc.isEditable {
                    Button {
                        nudgeArc(arc, deltaMinutes: -15)
                    } label: {
                        Label("提前15分", systemImage: "minus")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .glassPill(interactive: true)
                            .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())

                    Button {
                        nudgeArc(arc, deltaMinutes: 15)
                    } label: {
                        Label("推迟15分", systemImage: "plus")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .glassPill(interactive: true)
                            .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                }

                switch arc.target {
                case let .event(eventId, occDate, _, isCompleted):
                    Button {
                        onToggleEventCompletion(eventId, occDate)
                    } label: {
                        Label(isCompleted ? "未完成" : "完成", systemImage: isCompleted ? "arrow.uturn.backward" : "checkmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.brandGreen)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .glassPill(tint: Palette.brandGreen, interactive: true)
                    }
                    .buttonStyle(PressableIcon())

                    Button {
                        onEditEventId(eventId, occDate)
                    } label: {
                        Text("编辑")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(layerColor, in: Capsule())
                    }
                    .buttonStyle(PressableIcon())

                case .shift:
                    Button(action: onOpenShiftEditor) {
                        Text("改班次")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(layerColor, in: Capsule())
                    }
                    .buttonStyle(PressableIcon())

                case .timerLog, .activeTimer:
                    Button(action: onOpenTimer) {
                        Text("计时面板")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(layerColor, in: Capsule())
                    }
                    .buttonStyle(PressableIcon())

                case .course:
                    Button(action: onAdjustTimeline) {
                        Text("查看时间轴")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(layerColor, in: Capsule())
                    }
                    .buttonStyle(PressableIcon())
                }
            }
        }
        .padding(12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func scrubbedPointerActionBar(minute: Double, activeArcs: [DialArc]) -> some View {
        let snapped = RhythmDialMath.snap(minute, step: 15)
        let timeLabel = EventClock.text(snapped)
        return GlassGroup(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    scrubbedMinute = nil
                    onCreateEventAt(snapped)
                } label: {
                    Label("在 \(timeLabel) 新建日程", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 38)
                        .background(Palette.brandCoral, in: Capsule())
                }
                .buttonStyle(PressableIcon())

                if let first = activeArcs.last {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            selectedArcID = first.id
                            scrubbedMinute = nil
                        }
                    } label: {
                        Text("查看「\(first.title)」")
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 11)
                            .frame(minHeight: 38)
                            .glassPill(interactive: true)
                    }
                    .buttonStyle(PressableIcon())
                }

                Spacer(minLength: 0)

                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                        scrubbedMinute = nil
                    }
                } label: {
                    Text("回此刻")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.brandViolet)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .glassPill(tint: Palette.brandViolet, interactive: true)
                }
                .buttonStyle(PressableIcon())
            }
        }
    }

    private var layerLegendBar: some View {
        GlassGroup(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(DialLayer.allCases) { layer in
                    let active = focusedLayer == layer
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            focusedLayer = active ? nil : layer
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(layer.color)
                                .frame(width: 8, height: 8)
                            Text(layer.label)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(active ? .white : .primary)
                        }
                        .padding(.horizontal, 11)
                        .frame(minHeight: 34)
                        .background(active ? AnyShapeStyle(layer.color) : AnyShapeStyle(Palette.card), in: Capsule())
                        .contentShape(Rectangle().inset(by: -5))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("\(layer.label)轨道")
                    .accessibilityAddTraits(active ? .isSelected : [])
                }

                Spacer(minLength: 0)

                Button(action: onAdjustTimeline) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.brandViolet)
                        .frame(width: 34, height: 34)
                        .glassCircle(tint: Palette.brandViolet, interactive: true)
                        .contentShape(Rectangle().inset(by: -5))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("打开全天时间轴调时")
            }
        }
    }

    // MARK: - 表盘点按交互（选中弧段 / 点空白处移动紫色玻璃针）

    private func handleTap(at point: CGPoint, in arcs: [DialArc]) {
        let dist = hypot(point.x - center.x, point.y - center.y)
        // 点圆心：清除选中与指针偏移，平滑回到此刻
        if dist < 50 {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                selectedArcID = nil
                scrubbedMinute = nil
                focusedLayer = nil
            }
            return
        }

        let tappedMin = RhythmDialMath.minute(for: point, center: center)
        let tappedLayer = RhythmDialMath.nearestLayer(
            distance: dist,
            outerR: outerRadius,
            midR: middleRadius,
            innerR: innerRadius
        )

        // 优先匹配所点轨道上的弧段，其次匹配相邻轨道
        let sameLayerHit = arcs.first {
            $0.kind.layer == tappedLayer && tappedMin >= $0.startMinute - 12 && tappedMin <= $0.endMinute + 12
        }
        let anyLayerHit = arcs.first {
            tappedMin >= $0.startMinute - 10 && tappedMin <= $0.endMinute + 10
        }

        if let hit = sameLayerHit ?? anyLayerHit {
            withAnimation(.snappy(duration: 0.24)) {
                scrubbedMinute = nil
                selectedArcID = (selectedArcID == hit.id) ? nil : hit.id
            }
        } else {
            // 点空白轨道：紫色玻璃指针优雅转到该时刻，下方弹出「在此刻新建日程」
            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                selectedArcID = nil
                scrubbedMinute = Double(RhythmDialMath.snap(tappedMin, step: 15))
            }
        }
    }

    private func nudgeArc(_ arc: DialArc, deltaMinutes: Int) {
        let duration = max(15, Int((arc.endMinute - arc.startMinute).rounded()))
        let nextStart = max(0, min(1439 - duration, Int(arc.startMinute.rounded()) + deltaMinutes))
        let nextEnd = nextStart + duration
        commitDrag(arc: arc, start: nextStart, end: nextEnd)
    }

    private func commitDrag(arc: DialArc, start: Int, end: Int) {
        switch arc.target {
        case let .event(eventId, _, _, _):
            onCommitEventTime(eventId, start, end)
        case let .shift(dateKey, _, isOvernight) where !isOvernight:
            onCommitShiftTime(dateKey, start, end)
        default:
            break
        }
    }

    private func resolvedArcs(from arcs: [DialArc]) -> [DialArc] {
        guard let preview = liveDragPreview else { return arcs }
        return arcs.map { arc in
            guard arc.id == preview.arcID else { return arc }
            let startStr = EventClock.text(preview.start)
            let endStr = EventClock.text(preview.end)
            return DialArc(
                id: arc.id,
                title: arc.title,
                kind: arc.kind,
                startMinute: Double(preview.start),
                endMinute: Double(preview.end),
                colorHex: arc.colorHex,
                symbol: arc.symbol,
                timeText: "\(startStr)–\(endStr)",
                target: arc.target
            )
        }
    }

    // MARK: - 时间与无障碍辅助

    private func exactMinute(from date: Date) -> Double {
        let c = ScheduleCalendar.calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double((c.hour ?? 0) * 60 + (c.minute ?? 0)) + Double(c.second ?? 0) / 60.0
    }

    private func clockText(from date: Date) -> String {
        let c = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    private func dialAccessibilityLabel(summary: RhythmDialMath.Summary,
                                        selectedArc: DialArc?,
                                        pointerMinutes: Double) -> String {
        if let arc = selectedArc {
            return "24小时节律表盘，已选中\(arc.kind.badge)\(arc.title)，\(arc.timeText)"
        }
        return String(format: "24小时三层节律表盘，当前时刻 %@，今日共 %d 个时段，已安排 %.1f 小时，自由空隙 %.1f 小时",
                      EventClock.text(Int(pointerMinutes)),
                      summary.arcs.count,
                      summary.busyHours,
                      summary.freeHours)
    }
}
