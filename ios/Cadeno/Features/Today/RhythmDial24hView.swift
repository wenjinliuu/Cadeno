import SwiftUI

// MARK: - 24 小时节律表盘纯数据计算与交互几何（支持 A/B/C 三套架构、重叠压缩、跨天与针尖外浮窗，可单测）

/// 三层同心轨道，与 App Icon 三条阶梯胶囊颜色及产品功能一一对应。
enum DialLayer: Int, CaseIterable, Identifiable, Hashable, Sendable {
    case rhythm = 0   // 泳道 1 / 外环蓝（#2FA4FF）
    case habits = 1   // 泳道 2 / 中环绿（#32D583）
    case events = 2   // 泳道 3 / 内环珊瑚橙（#FF6F47）

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .rhythm: return "排班·课表"
        case .habits: return "习惯·专注"
        case .events: return "日程"
        }
    }

    var shortLabel: String {
        switch self {
        case .rhythm: return "节律"
        case .habits: return "习惯"
        case .events: return "日程"
        }
    }

    var brandHex: String {
        switch self {
        case .rhythm: return "#2FA4FF"
        case .habits: return "#32D583"
        case .events: return "#FF6F47"
        }
    }

    var color: Color { Color(hexString: brandHex) }
}

enum DialArcKind: String, Hashable, Sendable {
    case shift
    case course
    case event
    case timer

    /// 0 = 蓝（排班/课表），1 = 绿（专注/习惯），2 = 珊瑚橙（日程）
    var lane: Int {
        switch self {
        case .shift, .course: return DialLayer.rhythm.rawValue
        case .timer: return DialLayer.habits.rawValue
        case .event: return DialLayer.events.rawValue
        }
    }

    var layer: DialLayer {
        DialLayer(rawValue: lane) ?? .events
    }

    var badge: String {
        switch self {
        case .shift: return "班次"
        case .course: return "课程"
        case .event: return "日程"
        case .timer: return "专注"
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
    var crossesFromPrevious: Bool = false
    var crossesToNext: Bool = false
    var spanTag: String? = nil

    var durationMinutes: Double { max(0, endMinute - startMinute) }
    var isEditable: Bool { target.isTimeEditable }
    var isCompleted: Bool {
        if case let .event(_, _, _, done) = target { return done }
        return false
    }
}

/// 当日点亮的习惯打卡 / 计数 / 数值记录节点。
struct DialHabitNode: Identifiable, Hashable, Sendable {
    let id: String
    let trackerId: UUID
    let title: String
    let symbol: String
    let colorHex: String
    /// 0...1440 分钟
    let minute: Double
    let valueLabel: String
    var isCompleted: Bool = true
}

enum DialDragMode: Hashable, Sendable {
    case startHandle
    case endHandle
    case moveBody(initialMinute: Double)
}

/// 方案 A / B 区间图着色后的泳道放置结果。
struct PlacedLaneArc: Identifiable, Hashable, Sendable {
    let arc: DialArc
    let lane: Int
    var id: String { arc.id }
}

/// 方案 C（单主宽环）径向分栏后的放置结果。
struct PlacedSubLaneArc: Identifiable, Hashable, Sendable {
    let arc: DialArc
    let col: Int
    let totalCols: Int
    var id: String { arc.id }
}

/// 并发超过上限时聚合出的 `+N` 溢出气泡簇。
struct DialOverflowCluster: Identifiable, Hashable, Sendable {
    let id: String
    let startMinute: Double
    let endMinute: Double
    let midMinute: Double
    let arcs: [DialArc]
    var count: Int { arcs.count }
}

enum RhythmDialMath {

    struct Summary: Hashable, Sendable {
        let arcs: [DialArc]
        let habitNodes: [DialHabitNode]
        let completedHabits: Int
        let totalHabits: Int
        let busyHours: Double
        let freeHours: Double
        let overtimeHours: Double
        let shiftEndMinute: Double
        let shiftArcs: [DialArc]
        let foregroundArcs: [DialArc]
    }

    static func build(for dateKey: String, document: ScheduleDocument, now: Date = Date()) -> Summary {
        var arcs: [DialArc] = []
        var habitNodes: [DialHabitNode] = []
        var shiftEndMinute: Double = 18 * 60

        // 1. 排班底座（昨日跨零点延续 + 今日主班次）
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
                        colorHex: yShift.color,
                        symbol: "moon.fill",
                        timeText: "00:00–\(times.end)",
                        target: .shift(dateKey: yesterdayKey, shiftId: yShift.id, isOvernightContinuation: true),
                        crossesFromPrevious: true,
                        spanTag: "续昨日"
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
                        shiftEndMinute = Double(endMin)
                        arcs.append(DialArc(
                            id: "shift-\(dateKey)-\(shift.id)",
                            title: shift.name,
                            kind: .shift,
                            startMinute: Double(s),
                            endMinute: Double(endMin),
                            colorHex: shift.color,
                            symbol: crosses ? "moon.stars.fill" : "sun.max.fill",
                            timeText: crosses ? "\(times.start)–次日 \(times.end)" : "\(times.start)–\(times.end)",
                            target: .shift(dateKey: dateKey, shiftId: shift.id, isOvernightContinuation: false),
                            crossesToNext: crosses,
                            spanTag: crosses ? "→次日\(times.end)" : nil
                        ))
                    }
                }
            }
        }

        // 2. 课程
        if document.enabledModules.courses {
            for course in CourseScheduleEngine.courses(on: dateKey, config: document.courseSchedule) {
                if let s = EventClock.minutes(course.startTime), let e = EventClock.minutes(course.endTime), e > s {
                    arcs.append(DialArc(
                        id: "course-\(course.id.uuidString)",
                        title: course.name,
                        kind: .course,
                        startMinute: Double(s),
                        endMinute: Double(e),
                        colorHex: course.colorHex,
                        symbol: "graduationcap.fill",
                        timeText: "\(course.startTime)–\(course.endTime)",
                        target: .course(courseId: course.id)
                    ))
                }
            }
        }

        // 3. 专注计时弧段 + 习惯星点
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
                        colorHex: tracker.colorHex,
                        symbol: tracker.iconName,
                        timeText: "\(startStr)–\(endStr)",
                        target: .timerLog(logId: log.id, trackerId: tracker.id)
                    ))
                } else if !seenNonTimedTracker.contains(tracker.id) {
                    seenNonTimedTracker.insert(tracker.id)
                    let comps = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: log.timestamp)
                    var minute = Double((comps.hour ?? 9) * 60 + (comps.minute ?? 0))
                    if minute < 5 {
                        minute = Double(480 + (tracker.sortOrder % 8) * 95)
                    }
                    let dayTotal = TrackerEngine.dayTotal(for: tracker, on: dateKey, in: document.trackerLogs)
                    let isDone = TrackerEngine.isCompleted(for: tracker, on: dateKey, in: document.trackerLogs)
                    habitNodes.append(DialHabitNode(
                        id: "habit-\(tracker.id.uuidString)",
                        trackerId: tracker.id,
                        title: tracker.name,
                        symbol: tracker.iconName,
                        colorHex: tracker.colorHex,
                        minute: min(1420, max(20, minute)),
                        valueLabel: TrackerEngine.formattedValue(dayTotal, for: tracker),
                        isCompleted: isDone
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
                    colorHex: tracker.colorHex,
                    symbol: tracker.iconName,
                    timeText: "\(startStr)–现在",
                    target: .activeTimer(trackerId: tracker.id)
                ))
            }
        }

        // 4. 今日定时日程时间块（含跨天 / 跨夜平口识别与自定义色保留）
        let shiftDays = EventEngine.shiftDays(of: document)
        let occurrences = EventEngine.occurrences(of: document.events, on: dateKey, shiftDays: shiftDays)
        for occ in occurrences where !occ.event.isAllDay {
            let endKey = DayNumber.key(occ.end)
            let startsBefore = occ.startKey < dateKey
            let endsAfter = endKey > dateKey
            let rawStart = EventClock.minutes(occ.event.startTime) ?? 540
            let rawEnd = EventClock.minutes(occ.event.endTime) ?? min(1440, rawStart + 60)

            let s: Double
            let e: Double
            var fromPrev = startsBefore
            var toNext = endsAfter
            var tag: String?

            if startsBefore && endsAfter {
                s = 0
                e = 1440
                tag = "跨天"
            } else if startsBefore {
                s = 0
                e = Double(max(30, rawEnd))
                tag = "续昨日"
            } else if endsAfter {
                s = Double(rawStart)
                e = 1440
                tag = "→次日\(occ.event.endTime)"
            } else if rawEnd < rawStart {
                // 单日填写的跨夜时段（例如 22:30–01:30）
                s = Double(rawStart)
                e = 1440
                toNext = true
                tag = "→次日\(occ.event.endTime)"
            } else {
                s = Double(rawStart)
                e = Double(rawEnd > rawStart ? rawEnd : min(1440, rawStart + 60))
                fromPrev = false
            }

            arcs.append(DialArc(
                id: "evt-\(occ.id)",
                title: occ.event.title,
                kind: .event,
                startMinute: s,
                endMinute: e,
                colorHex: occ.event.color,
                symbol: occ.event.symbol ?? "calendar",
                timeText: occ.event.timeLabel,
                target: .event(eventId: occ.event.id,
                               occurrenceDate: occ.startKey,
                               isRepeating: occ.event.recurrence.isRepeating,
                               isCompleted: occ.isCompleted),
                crossesFromPrevious: fromPrev,
                crossesToNext: toNext,
                spanTag: tag
            ))
        }

        let shiftArcs = arcs.filter { $0.kind == .shift }
        let foregroundArcs = arcs.filter { $0.kind != .shift }
        let overtimeHours = max(0, document.record(on: dateKey)?.manualOvertime ?? 0)

        // 合并前景时间块计算净忙碌与自由空隙（排班不再把整天占满）
        let measurePool = foregroundArcs.isEmpty ? arcs : foregroundArcs
        let intervals = measurePool.map { ($0.startMinute, $0.endMinute) }.sorted { $0.0 < $1.0 }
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
            freeHours: freeHours,
            overtimeHours: overtimeHours,
            shiftEndMinute: shiftEndMinute,
            shiftArcs: shiftArcs,
            foregroundArcs: foregroundArcs
        )
    }

    // MARK: - 防重叠区间图着色（方案 A：3 泳道；方案 B：2 日程泳道）

    static func assignLanes(_ arcs: [DialArc], maxLanes: Int) -> (placed: [PlacedLaneArc], overflows: [DialOverflowCluster]) {
        guard maxLanes > 0 else { return ([], groupOverflows(arcs)) }
        let sorted = arcs.sorted {
            if $0.startMinute != $1.startMinute { return $0.startMinute < $1.startMinute }
            return $0.durationMinutes > $1.durationMinutes
        }
        var laneEnds = Array(repeating: -1.0, count: maxLanes)
        var placed: [PlacedLaneArc] = []
        var overflow: [DialArc] = []

        for arc in sorted {
            if let idx = laneEnds.firstIndex(where: { $0 <= arc.startMinute + 1 }) {
                laneEnds[idx] = arc.endMinute
                placed.append(PlacedLaneArc(arc: arc, lane: idx))
            } else {
                overflow.append(arc)
            }
        }
        return (placed, groupOverflows(overflow))
    }

    // MARK: - 方案 C 连通分量径向分栏（支持细线压缩 ≤6 道 或 上限 3 道 +N）

    static func assignSubLanes(_ arcs: [DialArc], maxCols: Int) -> (placed: [PlacedSubLaneArc], overflows: [DialOverflowCluster]) {
        guard maxCols > 0 else { return ([], groupOverflows(arcs)) }
        let sorted = arcs.sorted {
            if $0.startMinute != $1.startMinute { return $0.startMinute < $1.startMinute }
            return $0.durationMinutes > $1.durationMinutes
        }
        var groups: [[DialArc]] = []
        var current: [DialArc] = []
        var currentMax = -1.0
        for arc in sorted {
            if current.isEmpty || arc.startMinute < currentMax - 1 {
                current.append(arc)
                currentMax = max(currentMax, arc.endMinute)
            } else {
                groups.append(current)
                current = [arc]
                currentMax = arc.endMinute
            }
        }
        if !current.isEmpty { groups.append(current) }

        var placed: [PlacedSubLaneArc] = []
        var overflow: [DialArc] = []
        for grp in groups {
            var colEnds: [Double] = []
            var gPlaced: [(DialArc, Int)] = []
            for arc in grp {
                if let c = colEnds.firstIndex(where: { $0 <= arc.startMinute + 1 }) {
                    colEnds[c] = arc.endMinute
                    gPlaced.append((arc, c))
                } else if colEnds.count < maxCols {
                    let c = colEnds.count
                    colEnds.append(arc.endMinute)
                    gPlaced.append((arc, c))
                } else {
                    overflow.append(arc)
                }
            }
            let totalCols = max(1, colEnds.count)
            for (arc, col) in gPlaced {
                placed.append(PlacedSubLaneArc(arc: arc, col: col, totalCols: totalCols))
            }
        }
        return (placed, groupOverflows(overflow))
    }

    private static func groupOverflows(_ items: [DialArc]) -> [DialOverflowCluster] {
        guard !items.isEmpty else { return [] }
        let sorted = items.sorted { $0.startMinute < $1.startMinute }
        var buckets: [(start: Double, end: Double, arcs: [DialArc])] = []
        for arc in sorted {
            if let lastIdx = buckets.indices.last, arc.startMinute < buckets[lastIdx].end + 30 {
                buckets[lastIdx].arcs.append(arc)
                buckets[lastIdx].end = max(buckets[lastIdx].end, arc.endMinute)
            } else {
                buckets.append((arc.startMinute, arc.endMinute, [arc]))
            }
        }
        return buckets.enumerated().map { idx, b in
            DialOverflowCluster(
                id: "ov-\(idx)-\(Int(b.start))",
                startMinute: b.start,
                endMinute: b.end,
                midMinute: (b.start + b.end) / 2.0,
                arcs: b.arcs
            )
        }
    }

    /// 针尖外侧悬浮新建胶囊的智能中心坐标（不裁边，且靠左右边沿时自动垂直避开针尖微光端点）。
    static func needleTipPillCenter(minute: Double,
                                    stageSize: CGSize,
                                    pillSize: CGSize,
                                    tipRadius: CGFloat,
                                    anchorRadius: CGFloat,
                                    verticalSafeInset: CGFloat = 24) -> CGPoint {
        let center = CGPoint(x: stageSize.width / 2, y: stageSize.height / 2)
        let tip = point(minute: minute, radius: tipRadius, center: center)
        let anchor = point(minute: minute, radius: anchorRadius, center: center)
        let halfW = pillSize.width / 2
        let halfH = pillSize.height / 2

        var cx = max(halfW + 4, min(stageSize.width - halfW - 4, anchor.x))
        var cy = max(halfH + verticalSafeInset, min(stageSize.height - halfH - verticalSafeInset, anchor.y))

        // 若夹紧后胶囊盖住针尖，先沿垂直方向挪开；顶部 00:00 / 底部 12:00 垂直空间不足时再横向避让
        if tip.x >= cx - halfW - 6 && tip.x <= cx + halfW + 6 &&
           tip.y >= cy - halfH - 6 && tip.y <= cy + halfH + 6 {
            let candidateY = tip.y >= center.y
                ? min(stageSize.height - halfH - verticalSafeInset, tip.y + halfH + 14)
                : max(halfH + verticalSafeInset, tip.y - halfH - 14)
            if abs(tip.y - candidateY) >= halfH + 6 {
                cy = candidateY
            } else {
                let goRight = tip.x <= center.x
                cx = goRight
                    ? min(stageSize.width - halfW - 4, tip.x + halfW + 14)
                    : max(halfW + 4, tip.x - halfW - 14)
            }
        }
        return CGPoint(x: cx, y: cy)
    }

    // MARK: - 表盘坐标与拖拽调时纯数学函数

    static func minute(for point: CGPoint, center: CGPoint) -> Double {
        var angle = atan2(point.y - center.y, point.x - center.x) + .pi / 2
        if angle < 0 { angle += 2 * .pi }
        return angle / (2 * .pi) * 1440.0
    }

    static func snap(_ minute: Double, step: Int = 15) -> Int {
        guard step > 1 else { return max(0, min(1439, Int(minute.rounded()))) }
        let rounded = Int((minute / Double(step)).rounded()) * step
        return max(0, min(1439, rounded))
    }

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
            var delta = pointerMinute - initialMinute
            if delta > 720 { delta -= 1440 }
            if delta < -720 { delta += 1440 }
            let snappedDelta = Int((delta / Double(step)).rounded()) * step
            let nextStart = max(0, min(1439 - duration, safeStart + snappedDelta))
            return (nextStart, nextStart + duration)
        }
    }

    static func activeArcs(at minute: Double, in arcs: [DialArc]) -> [DialArc] {
        arcs.filter { minute >= $0.startMinute && minute <= $0.endMinute }
            .sorted { $0.kind.lane < $1.kind.lane }
    }

    static func nearestLayer(distance: CGFloat, outerR: CGFloat, midR: CGFloat, innerR: CGFloat) -> DialLayer {
        let d0 = abs(distance - outerR)
        let d1 = abs(distance - midR)
        let d2 = abs(distance - innerR)
        if d0 <= d1 && d0 <= d2 { return .rhythm }
        if d1 <= d2 { return .habits }
        return .events
    }

    static func point(minute: Double, radius: CGFloat, center: CGPoint) -> CGPoint {
        let angle = minute / 1440.0 * 2.0 * .pi - .pi / 2
        return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
    }

    static func formatMinute(_ minute: Double) -> String {
        let rounded = max(0, min(1440, Int(minute.rounded())))
        if rounded == 1440 { return "24:00" }
        return String(format: "%02d:%02d", rounded / 60, rounded % 60)
    }
}

// MARK: - 24 小时可切换三套架构节律表盘（带四角液态玻璃微组件、原地气泡与针尖外侧新建浮窗）

struct RhythmDial24hView: View {
    let dateKey: String
    let document: ScheduleDocument
    let monthOvertimeHours: Double
    let onAdjustTimeline: () -> Void
    let onCreateEventRange: (Int, Int?) -> Void
    let onEditEventId: (String, String) -> Void
    let onToggleEventCompletion: (String, String) -> Void
    let onCommitEventTime: (String, Int, Int) -> Void
    let onCommitShiftTime: (String, Int, Int) -> Void
    let onOpenShiftEditor: () -> Void
    let onAssignTodayShift: (String) -> Void
    let onAddOvertime: (Double) -> Void
    let onClearOvertime: () -> Void
    let onSetCompensation: (CompensationMode) -> Void
    let onDropMood: (MoodLevel) -> Void
    let onQuickLogTracker: (TrackerDefinition) -> Void
    let onAddQuickReminder: (String, Int) -> Void
    let onOpenTimer: () -> Void
    let onOpenFullMoodSheet: () -> Void
    let onOpenCountdown: (Countdown) -> Void

    @Environment(AppPreferences.self) private var preferences
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedArcID: String?
    @State private var focusedLaneIndex: Int?
    @State private var scrubbedMinute: Double?
    @State private var tipPillVisible = false
    @State private var pauseTask: Task<Void, Never>?
    @State private var liveDragPreview: (arcID: String, start: Int, end: Int)?
    @State private var liveDrawRange: (start: Int, end: Int)?
    @State private var activeDrag: ActiveDialDrag?
    @State private var hapticQuarterTick = -1

    // Tier 1 原地液态玻璃气泡状态
    @State private var showReminderPopover = false
    @State private var showHabitPopover = false
    @State private var showMoodPopover = false
    @State private var showWorkPopover = false
    @State private var overlapPopoverMinute: Double?
    @State private var quickReminderTitle = ""
    @State private var quickReminderDays = 2

    private enum ActiveDialDrag: Equatable {
        case pointer
        case drawPending(anchorMinute: Int)
        case draw(anchorMinute: Int)
        case arc(arc: DialArc, mode: DialDragMode)
    }

    private let dialSize: CGFloat = 316
    private var center: CGPoint { CGPoint(x: dialSize / 2, y: dialSize / 2) }
    private let outerRadius: CGFloat = 109
    private let middleRadius: CGFloat = 91
    private let innerRadius: CGFloat = 73

    private var spec: DialSkinSpec { preferences.dialSkinID.spec }
    private var arch: DialArchitecture { preferences.dialArchitecture }
    private var isDarkCanvas: Bool {
        colorScheme == .dark || preferences.dialSkinID == .deepSpace || preferences.dialSkinID == .chronoTi
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let summary = RhythmDialMath.build(for: dateKey, document: document, now: ctx.date)
            let displayForeground = resolvedArcs(from: summary.foregroundArcs)
            let displayShift = resolvedArcs(from: summary.shiftArcs)
            let layout = computeLayout(foreground: displayForeground)
            let selectedArc = (displayForeground + displayShift).first { $0.id == selectedArcID }
            let liveMinutes = exactMinute(from: ctx.date)
            let pointerMinutes = scrubbedMinute ?? liveMinutes
            let hitsUnderPointer = RhythmDialMath.activeArcs(at: pointerMinutes, in: displayForeground)

            VStack(spacing: 10) {
                // 顶部两枚表盘外围微组件（左上：临近提醒雷达 · 右上：今日习惯微环）
                if preferences.dialCornerStyle != .hidden {
                    topCornersRow(summary: summary)
                }

                // 核心 24h 圆形表盘（无卡片背景，直接呈现在画布上）
                ZStack {
                    dialCanvas(
                        layout: layout,
                        shiftArcs: displayShift,
                        summary: summary,
                        selectedID: selectedArcID,
                        focusedLane: focusedLaneIndex,
                        drawRange: liveDrawRange
                    )
                    .frame(width: dialSize, height: dialSize)

                    // 中央 3 态读数区（空闲轻点轮换，巡航/选中轻点立即归位）
                    centerReadout(
                        summary: summary,
                        liveMinutes: liveMinutes,
                        selectedArc: selectedArc,
                        hitsUnderPointer: hitsUnderPointer
                    )
                    .frame(width: 122)
                    .contentShape(Circle())
                    .onTapGesture {
                        if scrubbedMinute != nil || selectedArcID != nil || focusedLaneIndex != nil {
                            resetToNow()
                        } else {
                            withAnimation(.snappy(duration: 0.22)) {
                                preferences.dialCenterMode = preferences.dialCenterMode.next()
                            }
                        }
                    }

                    // 紫色清透玻璃指针（显式 frame 锐利 9.5pt 针体，避免 iOS 26 .glassEffect 小控件膨胀成圆团）
                    purpleGlassPointer(
                        at: pointerMinutes,
                        isScrubbing: scrubbedMinute != nil || activeDrag == .pointer,
                        showTipTether: scrubbedMinute != nil && tipPillVisible && preferences.needleTipPillMode != .off
                    )
                    .frame(width: dialSize, height: dialSize)
                    .allowsHitTesting(false)

                    // 并发溢出 +N 玻璃角标
                    ForEach(layout.overflows) { cluster in
                        let pt = RhythmDialMath.point(minute: cluster.midMinute, radius: 124, center: center)
                        Button {
                            overlapPopoverMinute = cluster.midMinute
                        } label: {
                            Text("+\(cluster.count)")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 2.5)
                                .background(
                                    LinearGradient(colors: [Palette.brandViolet, Color(hexString: "#6D28D9")],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: Capsule()
                                )
                                .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 1.2))
                                .shadow(color: Palette.brandViolet.opacity(0.35), radius: 5, y: 2)
                                .contentShape(Rectangle().inset(by: -12))
                        }
                        .buttonStyle(.plain)
                        .position(pt)
                        .accessibilityLabel("还有 \(cluster.count) 条重叠日程")
                    }

                    // 针尖外侧液态玻璃快捷新建 / 重叠浮窗
                    if let sm = scrubbedMinute, tipPillVisible, preferences.needleTipPillMode != .off {
                        needleTipFloatingPill(minute: sm, hits: hitsUnderPointer)
                            .transition(.scale(scale: 0.78).combined(with: .opacity))
                    }
                }
                .frame(width: dialSize, height: dialSize)
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            handleDragChanged(value: value,
                                              layout: layout,
                                              pointerMinutes: pointerMinutes)
                        }
                        .onEnded { value in
                            handleDragEnded(value: value,
                                            layout: layout,
                                            liveMinutes: liveMinutes,
                                            pointerMinutes: pointerMinutes)
                        }
                )
                .popover(isPresented: Binding(
                    get: { overlapPopoverMinute != nil },
                    set: { if !$0 { overlapPopoverMinute = nil } }
                ), arrowEdge: .top) {
                    if let m = overlapPopoverMinute {
                        overlapListPopover(minute: m, arcs: displayForeground)
                            .presentationCompactAdaptation(.popover)
                    }
                }
                .sensoryFeedback(.selection, trigger: hapticQuarterTick)

                // 底部两枚表盘外围微组件（左下：心情琉璃球 · 右下：5×8 轻记加班 / 今日班次）
                if preferences.dialCornerStyle != .hidden {
                    bottomCornersRow(summary: summary)
                }

                // 底部轻量图例 / 选中弧段微调条
                bottomInspectorBar(
                    selectedArc: selectedArc,
                    hitsUnderPointer: hitsUnderPointer
                )
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.82), value: tipPillVisible)
            .animation(.snappy(duration: 0.22), value: selectedArcID)
            .onDisappear {
                pauseTask?.cancel()
            }
        }
    }

    // MARK: - 布局计算（A / B / C）

    private struct DialLayoutResult {
        let rendered: [(arc: DialArc, radius: CGFloat, width: CGFloat, color: Color, laneIndex: Int)]
        let overflows: [DialOverflowCluster]
    }

    private func computeLayout(foreground: [DialArc]) -> DialLayoutResult {
        switch arch {
        case .smartThreeLane:
            let radii: [CGFloat] = [outerRadius, middleRadius, innerRadius]
            let widths: [CGFloat] = [14.5, 13.5, 12.5]
            let res = RhythmDialMath.assignLanes(foreground, maxLanes: 3)
            let items = res.placed.map { ($0.arc, radii[$0.lane], widths[$0.lane], spec.laneColor($0.lane), $0.lane) }
            return DialLayoutResult(rendered: items, overflows: res.overflows)

        case .dualAndHabitStar:
            let radii: [CGFloat] = [outerRadius, middleRadius, innerRadius]
            let widths: [CGFloat] = [15.0, 14.0, 11.5]
            let trackColors: [Color] = [spec.laneColor(0), spec.laneColor(2), spec.laneColor(1)]
            let scheds = foreground.filter { $0.kind != .timer }
            let timers = foreground.filter { $0.kind == .timer }
            let res = RhythmDialMath.assignLanes(scheds, maxLanes: 2)
            var items = res.placed.map { ($0.arc, radii[$0.lane], widths[$0.lane], trackColors[$0.lane], $0.lane) }
            for t in timers {
                items.append((t, innerRadius, widths[2], trackColors[2], 2))
            }
            return DialLayoutResult(rendered: items, overflows: res.overflows)

        case .singleWideRing:
            let mainR: CGFloat = 92
            let mainW: CGFloat = 35
            let res = RhythmDialMath.assignSubLanes(foreground, maxCols: preferences.schemeCOverlapMode.maxColumns)
            let items = res.placed.map { item -> (DialArc, CGFloat, CGFloat, Color, Int) in
                let isFine = item.totalCols >= 4
                let gap: CGFloat = isFine ? 1.5 : 2.5
                let pad: CGFloat = isFine ? 4 : 6
                let subW = max(3.6, (mainW - pad - CGFloat(item.totalCols - 1) * gap) / CGFloat(item.totalCols))
                let rStart = mainR + (mainW - pad) / 2 - subW / 2
                let r = rStart - CGFloat(item.col) * (subW + gap)
                let col: Color = item.arc.kind == .timer
                    ? spec.laneColor(1)
                    : Color(hexString: item.arc.colorHex)
                return (item.arc, r, subW, col, 0)
            }
            return DialLayoutResult(rendered: items, overflows: res.overflows)
        }
    }

    // MARK: - 主表盘 Canvas 绘制

    private func dialCanvas(layout: DialLayoutResult,
                            shiftArcs: [DialArc],
                            summary: RhythmDialMath.Summary,
                            selectedID: String?,
                            focusedLane: Int?,
                            drawRange: (start: Int, end: Int)?) -> some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let dark = isDarkCanvas
            let trackOp: Double = dark ? 0.18 : 0.14

            // 1. 昼夜极光外光环（Pro 皮肤）
            if spec.hasAuraRing {
                let auraPath = Path(ellipseIn: CGRect(x: c.x - 120, y: c.y - 120, width: 240, height: 240))
                context.stroke(
                    auraPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(hexString: "#FDE68A").opacity(0.36),
                            Color(hexString: "#A7F3D0").opacity(0.30),
                            Color(hexString: "#A5B4FC").opacity(0.32),
                            Color(hexString: "#F9A8D4").opacity(0.28),
                        ]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: size.width, y: size.height)
                    ),
                    lineWidth: 13
                )
            }

            // 2. 排班底层浅扇区底光（可选）
            if preferences.dialShiftStyle == .sectorWash {
                for sArc in shiftArcs {
                    let sector = makeSectorPath(center: c, innerR: 54, outerR: 120, startM: sArc.startMinute, endM: sArc.endMinute)
                    context.fill(sector, with: .color(Color(hexString: sArc.colorHex).opacity(dark ? 0.14 : 0.08)))
                }
                let night = makeSectorPath(center: c, innerR: 54, outerR: 120, startM: 0, endM: 420)
                context.fill(night, with: .color(Color(hexString: "#6366F1").opacity(dark ? 0.10 : 0.045)))
            }

            // 3. 排班极细 4pt 外缘色带（可选，不霸占粗主环）
            if preferences.dialShiftStyle == .thinRim {
                for sArc in shiftArcs {
                    let p = makeArcPath(center: c, radius: 121, startM: sArc.startMinute, endM: sArc.endMinute)
                    context.stroke(p, with: .color(Color(hexString: sArc.colorHex).opacity(0.60)),
                                   style: StrokeStyle(lineWidth: 4, lineCap: .round))
                }
            }

            // 4. 5×8 / 手动加班琥珀外缘延伸弧 + `+Xh` 标签
            if preferences.dialShiftStyle != .hidden && summary.overtimeHours > 0 {
                let otStart = min(1410, summary.shiftEndMinute)
                let otEnd = min(1438, otStart + summary.overtimeHours * 60)
                if otEnd > otStart + 4 {
                    let otR: CGFloat = 121
                    let otPath = makeArcPath(center: c, radius: otR, startM: otStart, endM: otEnd)
                    context.stroke(otPath, with: .color(Color(hexString: "#FFB020").opacity(0.96)),
                                   style: StrokeStyle(lineWidth: 5.2, lineCap: .round))
                    let mid = (otStart + otEnd) / 2
                    let tip = RhythmDialMath.point(minute: mid, radius: otR + 14, center: c)
                    let label = summary.overtimeHours.truncatingRemainder(dividingBy: 1) == 0
                        ? "+\(Int(summary.overtimeHours))h"
                        : String(format: "+%.1fh", summary.overtimeHours)
                    let resolved = context.resolve(
                        Text(label)
                            .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color(hexString: "#D97706"))
                    )
                    context.draw(resolved, at: tip)
                }
            }

            // 5. 24h 精密报时刻度（精密腕表/手账纸感皮肤升级 48 细分刻度）
            let totalTicks = spec.hasChronoTicks ? 48 : 24
            let majorColor = spec.tickAccentHex.map { Color(hexString: $0).opacity(0.72) }
                ?? Color.primary.opacity(dark ? 0.40 : 0.34)
            let minorColor = Color.primary.opacity(dark ? 0.14 : 0.11)
            for i in 0..<totalTicks {
                let m = Double(i) / Double(totalTicks) * 1440.0
                let isMajor = Int(m.rounded()) % 360 == 0
                let isMid = !isMajor && Int(m.rounded()) % 180 == 0
                let isHour = Int(m.rounded()) % 60 == 0
                let rIn: CGFloat = 127
                let rOut: CGFloat = isMajor ? 135 : (isMid ? 132.5 : (isHour ? 130.5 : 129))
                let p1 = RhythmDialMath.point(minute: m, radius: rIn, center: c)
                let p2 = RhythmDialMath.point(minute: m, radius: rOut, center: c)
                var line = Path()
                line.move(to: p1)
                line.addLine(to: p2)
                context.stroke(line, with: .color(isMajor ? majorColor : minorColor),
                               style: StrokeStyle(lineWidth: isMajor ? 2.0 : (isHour ? 1.05 : 0.7), lineCap: .round))
                if isMajor {
                    let lp = RhythmDialMath.point(minute: m, radius: 146, center: c)
                    let txt = String(format: "%02d", Int((m / 60).rounded()) % 24)
                    let resolved = context.resolve(
                        Text(txt)
                            .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color.secondary)
                    )
                    context.draw(resolved, at: lp)
                }
            }

            // 临近提醒雷达微光脉冲点（靠近左上角 22:00）
            if let nearest = nearestUpcomingReminder, nearest.days <= 3 {
                let rp = RhythmDialMath.point(minute: 1320, radius: 131, center: c)
                let col = Color(hexString: nearest.color)
                context.fill(Path(ellipseIn: CGRect(x: rp.x - 5.2, y: rp.y - 5.2, width: 10.4, height: 10.4)),
                             with: .color(col.opacity(0.22)))
                context.fill(Path(ellipseIn: CGRect(x: rp.x - 2.9, y: rp.y - 2.9, width: 5.8, height: 5.8)),
                             with: .color(col.opacity(0.92)))
            }

            // 6. 底层轨道
            switch arch {
            case .smartThreeLane:
                let radii: [CGFloat] = [outerRadius, middleRadius, innerRadius]
                let widths: [CGFloat] = [14.5, 13.5, 12.5]
                for i in 0..<3 {
                    let dim = focusedLane != nil && focusedLane != i
                    let rect = CGRect(x: c.x - radii[i], y: c.y - radii[i], width: radii[i] * 2, height: radii[i] * 2)
                    context.stroke(Path(ellipseIn: rect),
                                   with: .color(spec.laneColor(i).opacity(dim ? trackOp * 0.35 : trackOp)),
                                   lineWidth: widths[i])
                }
                // 内缘习惯微珠（留足空间不遮挡中央提示文字）
                let hR = innerRadius - 9.5
                for node in summary.habitNodes {
                    let p = RhythmDialMath.point(minute: node.minute, radius: hR, center: c)
                    let r: CGFloat = 2.7
                    let circle = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                    context.fill(circle, with: .color(spec.laneColor(1).opacity(node.isCompleted ? 0.92 : 0.45)))
                }

            case .dualAndHabitStar:
                let radii: [CGFloat] = [outerRadius, middleRadius, innerRadius]
                let widths: [CGFloat] = [15.0, 14.0, 11.5]
                let cols: [Color] = [spec.laneColor(0), spec.laneColor(2), spec.laneColor(1)]
                for i in 0..<3 {
                    let dim = focusedLane != nil && focusedLane != i
                    let rect = CGRect(x: c.x - radii[i], y: c.y - radii[i], width: radii[i] * 2, height: radii[i] * 2)
                    context.stroke(Path(ellipseIn: rect),
                                   with: .color(cols[i].opacity(dim ? trackOp * 0.35 : trackOp)),
                                   lineWidth: widths[i])
                }

            case .singleWideRing:
                let mainR: CGFloat = 92
                let mainW: CGFloat = 35
                let focusHabit = focusedLane == 1
                let dimHabit = focusedLane == 0
                let dimMain = focusedLane == 1
                let hRatio = summary.totalHabits > 0 ? Double(summary.completedHabits) / Double(summary.totalHabits) : 0
                let outerHR: CGFloat = 116
                context.stroke(
                    Path(ellipseIn: CGRect(x: c.x - outerHR, y: c.y - outerHR, width: outerHR * 2, height: outerHR * 2)),
                    with: .color(spec.laneColor(1).opacity(dimHabit ? 0.06 : 0.16)),
                    lineWidth: focusHabit ? 4.4 : 2.8
                )
                if hRatio > 0 {
                    let hp = makeArcPath(center: c, radius: outerHR, startM: 0, endM: max(20, hRatio * 1438))
                    context.stroke(hp, with: .color(spec.laneColor(1).opacity(dimHabit ? 0.18 : 0.92)),
                                   style: StrokeStyle(lineWidth: focusHabit ? 4.6 : 2.8, lineCap: .round))
                }
                context.stroke(
                    Path(ellipseIn: CGRect(x: c.x - mainR, y: c.y - mainR, width: mainR * 2, height: mainR * 2)),
                    with: .color(Color.primary.opacity(dimMain ? 0.025 : (dark ? 0.08 : 0.045))),
                    lineWidth: mainW
                )
                for edgeR in [mainR + mainW / 2, mainR - mainW / 2] {
                    context.stroke(
                        Path(ellipseIn: CGRect(x: c.x - edgeR, y: c.y - edgeR, width: edgeR * 2, height: edgeR * 2)),
                        with: .color(Color.primary.opacity(dimMain ? 0.03 : 0.09)),
                        lineWidth: 0.75
                    )
                }
            }

            // 7. 前景时间块弧段（跨天使用独立 transparency layer，避免半透明端点重叠暗月牙）
            for item in layout.rendered {
                let arc = item.arc
                let isSel = selectedID == arc.id
                let dimmed = (selectedID != nil && !isSel) || (focusedLane != nil && focusedLane != item.laneIndex)
                let alpha: Double = arc.isCompleted ? (dimmed ? 0.16 : 0.44) : (dimmed ? 0.22 : 0.95)
                let isCross = arc.crossesFromPrevious || arc.crossesToNext
                let cap: CGLineCap = isCross ? .butt : .round
                let sw = isSel ? item.width + 2.2 : item.width
                let path = makeArcPath(center: c, radius: item.radius, startM: arc.startMinute, endM: arc.endMinute)

                if isSel {
                    context.stroke(path, with: .color(item.color.opacity(0.24)),
                                   style: StrokeStyle(lineWidth: item.width + 8, lineCap: cap))
                }

                if isCross {
                    context.drawLayer { layer in
                        layer.opacity = alpha
                        layer.stroke(path, with: .color(item.color),
                                     style: StrokeStyle(lineWidth: sw, lineCap: .butt))
                        if arc.crossesFromPrevious && !arc.crossesToNext {
                            let pe = RhythmDialMath.point(minute: arc.endMinute, radius: item.radius, center: c)
                            layer.fill(Path(ellipseIn: CGRect(x: pe.x - sw / 2, y: pe.y - sw / 2, width: sw, height: sw)),
                                       with: .color(item.color))
                        }
                        if arc.crossesToNext && !arc.crossesFromPrevious {
                            let ps = RhythmDialMath.point(minute: arc.startMinute, radius: item.radius, center: c)
                            layer.fill(Path(ellipseIn: CGRect(x: ps.x - sw / 2, y: ps.y - sw / 2, width: sw, height: sw)),
                                       with: .color(item.color))
                        }
                    }
                } else {
                    context.stroke(path, with: .color(item.color.opacity(alpha)),
                                   style: StrokeStyle(lineWidth: sw, lineCap: .round))
                }

                // 中心镜面高光细线
                if !dimmed && item.width >= 6 {
                    context.stroke(path, with: .color(.white.opacity(dark ? 0.18 : 0.28)),
                                   style: StrokeStyle(lineWidth: max(1.2, item.width * 0.19), lineCap: cap))
                }

                // 跨天平口接续小白点
                if arc.crossesFromPrevious {
                    let ps = RhythmDialMath.point(minute: arc.startMinute + 6, radius: item.radius, center: c)
                    let dr = min(2.1, item.width * 0.22)
                    context.fill(Path(ellipseIn: CGRect(x: ps.x - dr, y: ps.y - dr, width: dr * 2, height: dr * 2)),
                                 with: .color(.white.opacity(0.92)))
                }
                if arc.crossesToNext {
                    let pe = RhythmDialMath.point(minute: arc.endMinute - 8, radius: item.radius, center: c)
                    let dr = min(2.1, item.width * 0.22)
                    context.fill(Path(ellipseIn: CGRect(x: pe.x - dr, y: pe.y - dr, width: dr * 2, height: dr * 2)),
                                 with: .color(.white.opacity(0.92)))
                }

                // 选中态起止白点手柄
                if isSel && arc.isEditable {
                    for m in [arc.startMinute, arc.endMinute] {
                        let pt = RhythmDialMath.point(minute: m, radius: item.radius, center: c)
                        let hr: CGFloat = 7.8
                        let rect = CGRect(x: pt.x - hr, y: pt.y - hr, width: hr * 2, height: hr * 2)
                        context.fill(Path(ellipseIn: rect), with: .color(.white))
                        context.stroke(Path(ellipseIn: rect), with: .color(item.color), lineWidth: 2.8)
                    }
                }
            }

            // 方案 B 内绿环上的习惯珠
            if arch == .dualAndHabitStar {
                for node in summary.habitNodes {
                    let p = RhythmDialMath.point(minute: node.minute, radius: innerRadius, center: c)
                    let r: CGFloat = node.isCompleted ? 5.2 : 3.8
                    let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
                    context.fill(Path(ellipseIn: rect),
                                 with: .color(node.isCompleted ? spec.laneColor(1) : spec.canvasColor(for: colorScheme)))
                    context.stroke(Path(ellipseIn: rect), with: .color(spec.laneColor(1)), lineWidth: 1.8)
                }
            }

            // 8. 空白轨道拖画新建弧段实时预览
            if let draw = drawRange, draw.end > draw.start + 8 {
                let rDraw: CGFloat = arch == .singleWideRing ? 92 : middleRadius
                let dp = makeArcPath(center: c, radius: rDraw, startM: Double(draw.start), endM: Double(draw.end))
                context.stroke(dp, with: .color(Palette.brandViolet.opacity(0.68)),
                               style: StrokeStyle(lineWidth: 14, lineCap: .round))
                for m in [Double(draw.start), Double(draw.end)] {
                    let pt = RhythmDialMath.point(minute: m, radius: rDraw, center: c)
                    let rect = CGRect(x: pt.x - 5.5, y: pt.y - 5.5, width: 11, height: 11)
                    context.fill(Path(ellipseIn: rect), with: .color(.white))
                    context.stroke(Path(ellipseIn: rect), with: .color(Palette.brandViolet), lineWidth: 2.4)
                }
            }
        }
    }

    private func makeArcPath(center: CGPoint, radius: CGFloat, startM: Double, endM: Double) -> Path {
        let s = max(0, min(1440, startM))
        let e = max(s + 2, min(1440, endM))
        var path = Path()
        if e - s >= 1438 {
            path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            return path
        }
        let startAngle = Angle.degrees(s / 1440.0 * 360.0 - 90.0)
        let endAngle = Angle.degrees(e / 1440.0 * 360.0 - 90.0)
        path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        return path
    }

    private func makeSectorPath(center: CGPoint, innerR: CGFloat, outerR: CGFloat, startM: Double, endM: Double) -> Path {
        let startAngle = Angle.degrees(startM / 1440.0 * 360.0 - 90.0)
        let endAngle = Angle.degrees(endM / 1440.0 * 360.0 - 90.0)
        var path = Path()
        path.addArc(center: center, radius: outerR, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.addArc(center: center, radius: innerR, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        path.closeSubpath()
        return path
    }

    // MARK: - 紫色清透玻璃针（显式窄针尺寸，避免 iOS 26 .glassEffect 膨胀 Bug）

    private func purpleGlassPointer(at minute: Double, isScrubbing: Bool, showTipTether: Bool) -> some View {
        let degrees = (minute / 1440.0) * 360.0
        let bladeW: CGFloat = isScrubbing ? 11.0 : 9.5
        let bladeH: CGFloat = 72
        let offsetY: CGFloat = -(124 - bladeH / 2)

        return ZStack {
            if showTipTether {
                Circle()
                    .fill(spec.needleBottom.opacity(0.22))
                    .frame(width: 18, height: 18)
                    .offset(y: -125)
                Rectangle()
                    .fill(spec.needleBottom.opacity(0.75))
                    .frame(width: 1.8, height: 11)
                    .offset(y: -133)
            }

            ZStack(alignment: .top) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                spec.needleTop.opacity(0.90),
                                spec.needleBottom.opacity(0.72),
                                spec.needleTop.opacity(0.88),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(.white.opacity(0.88), lineWidth: 1.15)
                    )
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(.white.opacity(0.62))
                            .frame(width: 1.8, height: bladeH - 14)
                            .padding(.leading, 2)
                    }
                    .shadow(color: spec.needleBottom.opacity(isDarkCanvas ? 0.55 : 0.34), radius: 5, y: 2)

                Circle()
                    .fill(.white)
                    .overlay(Circle().strokeBorder(spec.needleBottom, lineWidth: 1.6))
                    .frame(width: isScrubbing ? 7.6 : 6.2, height: isScrubbing ? 7.6 : 6.2)
                    .padding(.top, 3.2)
            }
            .frame(width: bladeW, height: bladeH)
            .offset(y: offsetY)
        }
        .rotationEffect(.degrees(degrees))
    }

    // MARK: - 针尖外侧液态玻璃快捷新建浮窗

    private func needleTipFloatingPill(minute: Double, hits: [DialArc]) -> some View {
        let snapped = RhythmDialMath.snap(minute, step: 15)
        let titleText: String
        if hits.isEmpty {
            titleText = "\(EventClock.text(snapped)) 新建"
        } else if hits.count == 1 {
            titleText = String(hits[0].title.prefix(6))
        } else {
            titleText = "\(hits.count)条重叠"
        }
        let approxW: CGFloat = max(96, CGFloat(titleText.count) * 10 + 44)
        let centerPos = RhythmDialMath.needleTipPillCenter(
            minute: minute,
            stageSize: CGSize(width: dialSize, height: dialSize),
            pillSize: CGSize(width: approxW, height: 32),
            tipRadius: 124,
            anchorRadius: 147,
            verticalSafeInset: 14
        )

        return HStack(spacing: 5) {
            Button {
                if hits.isEmpty {
                    onCreateEventRange(snapped, min(1439, snapped + 60))
                    resetToNow()
                } else if hits.count == 1 {
                    selectedArcID = hits[0].id
                    scrubbedMinute = nil
                    tipPillVisible = false
                } else {
                    overlapPopoverMinute = minute
                }
            } label: {
                HStack(spacing: 4) {
                    if hits.count == 1 {
                        Circle()
                            .fill(Color(hexString: hits[0].colorHex))
                            .frame(width: 6, height: 6)
                    }
                    Text(titleText)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isDarkCanvas ? Color.white : Color(hexString: "#2B1866"))
                        .lineLimit(1)
                    if hits.count > 1 {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(Palette.brandViolet)
                    }
                }
                .padding(.leading, 9)
                .padding(.vertical, 6)
                .contentShape(Rectangle().inset(by: -6))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(hits.isEmpty ? "在 \(EventClock.text(snapped)) 新建日程" : titleText)

            Button {
                onCreateEventRange(snapped, min(1439, snapped + 60))
                resetToNow()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(spec.needleBottom, in: Circle())
                    .contentShape(Rectangle().inset(by: -10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("在 \(EventClock.text(snapped)) 快速新建")
        }
        .padding(.trailing, 4)
        .padding(.vertical, 3)
        .background {
            Capsule()
                .fill(isDarkCanvas ? AnyShapeStyle(Color(hexString: "#26213B").opacity(0.92)) : AnyShapeStyle(.ultraThinMaterial))
                .overlay(
                    Capsule().fill(
                        isDarkCanvas ? Color.clear : Color.white.opacity(0.68)
                    )
                )
                .overlay(
                    Capsule().strokeBorder(spec.needleBottom.opacity(0.40), lineWidth: 1)
                )
                .shadow(color: spec.needleBottom.opacity(0.24), radius: 10, y: 4)
        }
        .position(centerPos)
    }

    // MARK: - 圆心 3 态读数

    @ViewBuilder
    private func centerReadout(summary: RhythmDialMath.Summary,
                               liveMinutes: Double,
                               selectedArc: DialArc?,
                               hitsUnderPointer: [DialArc]) -> some View {
        VStack(spacing: 3) {
            if let draw = liveDrawRange {
                Text("松手新建弧段")
                    .font(.system(size: 8.8, weight: .bold))
                    .foregroundStyle(Palette.brandViolet)
                Text("\(EventClock.text(draw.start))–\(EventClock.text(draw.end))")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                Text("\(max(15, draw.end - draw.start)) 分钟")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.secondary)
            } else if let sel = selectedArc {
                Text(sel.isEditable ? "拖白点调时" : sel.kind.badge)
                    .font(.system(size: 8.8, weight: .bold))
                    .foregroundStyle(Color(hexString: sel.colorHex))
                Text("\(RhythmDialMath.formatMinute(sel.startMinute))–\(RhythmDialMath.formatMinute(sel.endMinute))")
                    .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                Text(sel.title)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(Color(hexString: sel.colorHex))
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color(hexString: sel.colorHex).opacity(0.14), in: Capsule())
                Text("点空白归位")
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(.secondary)
            } else if let sm = scrubbedMinute {
                Text("紫针巡航 · 点空白归位")
                    .font(.system(size: 8.2, weight: .bold))
                    .foregroundStyle(spec.needleBottom)
                    .lineLimit(1)
                Text(RhythmDialMath.formatMinute(sm))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(spec.needleBottom)
                let badge = hitsUnderPointer.isEmpty
                    ? "此刻空闲 · 可新建"
                    : (hitsUnderPointer.count == 1 ? hitsUnderPointer[0].title : "\(hitsUnderPointer.count) 条并发重叠")
                Text(badge)
                    .font(.system(size: 9.2, weight: .bold))
                    .foregroundStyle(spec.needleBottom)
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(spec.needleBottom.opacity(0.14), in: Capsule())
            } else {
                idleCenterReadout(summary: summary, liveMinutes: liveMinutes)
            }
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("轻点切换圆心读数模式，巡航时轻点归位")
    }

    @ViewBuilder
    private func idleCenterReadout(summary: RhythmDialMath.Summary, liveMinutes: Double) -> some View {
        let pool = summary.foregroundArcs.filter { !$0.isCompleted }
        let current = pool.first { liveMinutes >= $0.startMinute && liveMinutes < $0.endMinute }
        let next = pool.filter { $0.startMinute > liveMinutes }.sorted { $0.startMinute < $1.startMinute }.first

        switch preferences.dialCenterMode {
        case .minimalClock:
            Text(RhythmDialMath.formatMinute(liveMinutes))
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text("点圆心切模式")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)

        case .remaining:
            let target: Double = if let current {
                current.endMinute
            } else if liveMinutes < summary.shiftEndMinute && document.enabledModules.shifts {
                summary.shiftEndMinute
            } else if let next {
                next.startMinute
            } else {
                1440
            }
            let rem = max(0, Int((target - liveMinutes).rounded()))
            let rh = rem / 60, rm = rem % 60
            let title: String = if let current {
                "正在 · \(current.title)"
            } else if liveMinutes < summary.shiftEndMinute && document.enabledModules.shifts {
                "距下班还剩"
            } else if let next {
                "距 \(next.title)"
            } else {
                "今日已完结"
            }
            Text(title)
                .font(.system(size: 8.8, weight: .bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(rh > 0 ? "\(rh)h\(String(format: "%02d", rm))m" : "\(rm)m")
                .font(.system(size: 25, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text("此刻 \(RhythmDialMath.formatMinute(liveMinutes))")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)

        case .smartNext:
            Text(RhythmDialMath.formatMinute(liveMinutes))
                .font(.system(size: 29, weight: .heavy, design: .rounded))
                .monospacedDigit()
            let pillText: String = {
                if let current { return "进行中 · \(current.title)" }
                if let next {
                    let diff = max(1, Int((next.startMinute - liveMinutes).rounded()))
                    let dt = diff >= 60 ? "\(diff / 60)h\(diff % 60 > 0 ? "\(diff % 60)m" : "")" : "\(diff)m"
                    return "\(dt)后 · \(next.title)"
                }
                return String(format: "自由 %.1fh", summary.freeHours)
            }()
            Text(pillText)
                .font(.system(size: 9.2, weight: .bold))
                .foregroundStyle(spec.laneColor(1))
                .lineLimit(1)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(spec.laneColor(1).opacity(0.15), in: Capsule())
            Text(String(format: "%d 段安排 · 自由 %.1fh", summary.foregroundArcs.count, summary.freeHours))
                .font(.system(size: 9.0, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    // MARK: - 四角液态玻璃微组件（+ Tier 1 原地气泡）

    private var upcomingReminders: [(countdown: Countdown, days: Int, color: String)] {
        CountdownMath.sorted(document.countdowns, today: dateKey)
            .compactMap { cd, status -> (Countdown, Int, String)? in
                guard cd.kind == .countdown else { return nil }
                let days = status.isToday ? 0 : (status.caption == "已过" ? -1 : status.days)
                guard days >= 0 else { return nil }
                return (cd, days, cd.color)
            }
            .sorted { $0.1 < $1.1 }
    }

    private var nearestUpcomingReminder: (countdown: Countdown, days: Int, color: String)? {
        upcomingReminders.first
    }

    private func topCornersRow(summary: RhythmDialMath.Summary) -> some View {
        HStack {
            // TL: 临近提醒雷达
            Button {
                showReminderPopover = true
            } label: {
                HStack(spacing: 7) {
                    let nearest = nearestUpcomingReminder
                    let tint = Color(hexString: nearest?.color ?? "#8B5CF6")
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(tint)
                        .frame(width: 24, height: 24)
                        .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(nearest.map { $0.days == 0 ? "今天提醒" : "\($0.days)天后提醒" } ?? "提醒雷达")
                            .font(.system(size: 9.2, weight: .bold))
                            .foregroundStyle(nearest != nil ? tint : .secondary)
                        Text(nearest?.countdown.title ?? "+ 记提醒")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                }
                .cornerComplicationStyle(preferences.dialCornerStyle, material: preferences.cardMaterialStyle, isDark: isDarkCanvas)
                .frame(maxWidth: 146, alignment: .leading)
                .contentShape(Rectangle().inset(by: -4))
            }
            .buttonStyle(PressableIcon())
            .accessibilityLabel("临近提醒雷达")
            .popover(isPresented: $showReminderPopover, arrowEdge: .top) {
                reminderRadarPopover
                    .presentationCompactAdaptation(.popover)
            }

            Spacer(minLength: 8)

            // TR: 今日习惯微环
            if document.enabledModules.trackers {
                Button {
                    showHabitPopover = true
                } label: {
                    HStack(spacing: 7) {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("今日习惯")
                                .font(.system(size: 9.2, weight: .bold))
                                .foregroundStyle(.secondary)
                            Text("\(summary.completedHabits)/\(max(1, summary.totalHabits)) 已成")
                                .font(.system(size: 11, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        let ratio = summary.totalHabits > 0 ? Double(summary.completedHabits) / Double(summary.totalHabits) : 0
                        ZStack {
                            Circle()
                                .stroke(spec.laneColor(1).opacity(0.22), lineWidth: 3)
                            Circle()
                                .trim(from: 0, to: ratio)
                                .stroke(spec.laneColor(1), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 22, height: 22)
                    }
                    .cornerComplicationStyle(preferences.dialCornerStyle, material: preferences.cardMaterialStyle, isDark: isDarkCanvas)
                    .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("今日习惯进度 \(summary.completedHabits) 之 \(summary.totalHabits)")
                .popover(isPresented: $showHabitPopover, arrowEdge: .top) {
                    habitQuickPopover
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
    }

    private func bottomCornersRow(summary: RhythmDialMath.Summary) -> some View {
        let latestMood = document.moodMoments.first { $0.dateKey == dateKey } ?? document.moodMoments.first
        return HStack {
            // BL: 心情琉璃球
            if document.enabledModules.moodJar {
                Button {
                    showMoodPopover = true
                } label: {
                    HStack(spacing: 7) {
                        MoodSmileyOrb(mood: latestMood?.mood ?? .calm, size: 25)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("心情琉璃")
                                .font(.system(size: 9.2, weight: .bold))
                                .foregroundStyle(.secondary)
                            Text(latestMood?.mood.shortLabel ?? "记此刻")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.primary)
                        }
                    }
                    .cornerComplicationStyle(preferences.dialCornerStyle, material: preferences.cardMaterialStyle, isDark: isDarkCanvas)
                    .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("快捷记录今日心情")
                .popover(isPresented: $showMoodPopover, arrowEdge: .bottom) {
                    moodQuickPopover
                        .presentationCompactAdaptation(.popover)
                }
            }

            Spacer(minLength: 8)

            // BR: 自适应（5×8 轻记加班 / 倒班切今日班次 + 加班）
            Button {
                showWorkPopover = true
            } label: {
                HStack(spacing: 7) {
                    if document.enabledModules.shifts,
                       let rec = document.record(on: dateKey), rec.planned,
                       let shift = document.shift(rec.shiftId) {
                        let range = shift.isRest ? "今日休息" : "\(shift.name) \(rec.times(for: shift).start.prefix(2))–\(rec.times(for: shift).end.prefix(2))"
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(summary.overtimeHours > 0 ? String(format: "加班+%.1fh", summary.overtimeHours) : "今日班次")
                                .font(.system(size: 9.2, weight: .bold))
                                .foregroundStyle(summary.overtimeHours > 0 ? Color(hexString: "#D97706") : spec.laneColor(0))
                            Text(range)
                                .font(.system(size: 11, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(spec.laneColor(0))
                            .frame(width: 24, height: 24)
                            .background(spec.laneColor(0).opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    } else {
                        let isPay = document.work.compensation == .salary
                        let unit = isPay
                            ? "加班费 ¥\(Int((monthOvertimeHours * preferences.overtimeHourlyRate).rounded()))"
                            : String(format: "可调休 %.1fh", monthOvertimeHours)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(summary.overtimeHours > 0 ? String(format: "今日+%.1fh", summary.overtimeHours) : "轻记加班")
                                .font(.system(size: 9.2, weight: .bold))
                                .foregroundStyle(Color(hexString: "#D97706"))
                            Text(monthOvertimeHours > 0 ? unit : "换调休 / 加班费")
                                .font(.system(size: 11, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(Color(hexString: "#D97706"))
                            .frame(width: 24, height: 24)
                            .background(Color(hexString: "#FFB020").opacity(0.18), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
                .cornerComplicationStyle(preferences.dialCornerStyle, material: preferences.cardMaterialStyle, isDark: isDarkCanvas)
                .contentShape(Rectangle().inset(by: -4))
            }
            .buttonStyle(PressableIcon())
            .accessibilityLabel(document.enabledModules.shifts ? "调整今日班次或记加班" : "轻记加班与换算")
            .popover(isPresented: $showWorkPopover, arrowEdge: .bottom) {
                workQuickPopover(summary: summary)
                    .presentationCompactAdaptation(.popover)
            }
        }
    }

    // MARK: - 底部图例 / 选中微调条

    @ViewBuilder
    private func bottomInspectorBar(selectedArc: DialArc?, hitsUnderPointer: [DialArc]) -> some View {
        if let sel = selectedArc {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Circle().fill(Color(hexString: sel.colorHex)).frame(width: 8, height: 8)
                    Text(sel.title).font(.caption.weight(.bold)).lineLimit(1)
                    Spacer()
                    Text("\(RhythmDialMath.formatMinute(sel.startMinute))–\(RhythmDialMath.formatMinute(sel.endMinute))")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    if sel.isEditable {
                        inspectorChip("-30分") { nudgeArc(sel, by: -30) }
                        inspectorChip("+30分") { nudgeArc(sel, by: 30) }
                    }
                    if case let .event(id, occDate, _, done) = sel.target {
                        inspectorChip(done ? "取消完成" : "完成", tint: Palette.brandGreen) {
                            onToggleEventCompletion(id, occDate)
                        }
                        inspectorChip("编辑", tint: Palette.brandBlue) {
                            onEditEventId(id, occDate)
                            selectedArcID = nil
                        }
                    }
                    Spacer(minLength: 0)
                    inspectorChip("归位", tint: spec.needleBottom, filled: true) {
                        resetToNow()
                    }
                }
            }
            .cadenoGlassCard(cornerRadius: 16, padding: 10)
        } else if let sm = scrubbedMinute {
            let snapped = RhythmDialMath.snap(sm, step: 15)
            let showInlineButtons = !(tipPillVisible && preferences.needleTipPillMode != .off)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(showInlineButtons
                         ? "紫针停在 \(RhythmDialMath.formatMinute(sm))"
                         : "已停在 \(RhythmDialMath.formatMinute(sm)) · 点针尖浮窗快操作")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(spec.needleBottom)
                    Spacer()
                    inspectorChip("回此刻", tint: spec.needleBottom, filled: true) {
                        resetToNow()
                    }
                }
                if showInlineButtons {
                    HStack(spacing: 6) {
                        inspectorChip("＋ \(EventClock.text(snapped)) 新建", tint: Palette.brandCoral) {
                            onCreateEventRange(snapped, min(1439, snapped + 60))
                            resetToNow()
                        }
                        if hitsUnderPointer.count == 1 {
                            inspectorChip("编辑「\(hitsUnderPointer[0].title.prefix(5))」") {
                                selectedArcID = hitsUnderPointer[0].id
                                scrubbedMinute = nil
                            }
                        } else if hitsUnderPointer.count > 1 {
                            inspectorChip("查看 \(hitsUnderPointer.count) 条重叠") {
                                overlapPopoverMinute = sm
                            }
                        }
                    }
                }
            }
            .cadenoGlassCard(cornerRadius: 16, padding: 10)
        } else {
            let pills: [(String, Color, Int)] = switch arch {
            case .smartThreeLane:
                [("泳道 1", spec.laneColor(0), 0),
                 ("泳道 2（防重叠）", spec.laneColor(1), 1),
                 ("泳道 3", spec.laneColor(2), 2)]
            case .dualAndHabitStar:
                [("主日程环", spec.laneColor(0), 0),
                 ("重叠副环", spec.laneColor(2), 1),
                 ("习惯星轨", spec.laneColor(1), 2)]
            case .singleWideRing:
                [("宽主环（\(preferences.schemeCOverlapMode.shortLabel)）", spec.laneColor(0), 0),
                 ("外圈习惯进度", spec.laneColor(1), 1)]
            }
            HStack(spacing: 6) {
                ForEach(pills, id: \.2) { label, col, idx in
                    let active = focusedLaneIndex == idx
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            focusedLaneIndex = active ? nil : idx
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(active ? .white : col)
                                .frame(width: 6, height: 6)
                            Text(label)
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(active ? .white : .secondary)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 30)
                        .background(
                            active ? AnyShapeStyle(col) : AnyShapeStyle(Palette.card.opacity(isDarkCanvas ? 0.65 : 0.85)),
                            in: Capsule()
                        )
                        .contentShape(Rectangle().inset(by: -7))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("筛选\(label)")
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
            }
        }
    }

    private func inspectorChip(_ title: String, tint: Color? = nil, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(filled ? .white : (tint ?? .primary))
                .padding(.horizontal, 10)
                .frame(minHeight: 30)
                .background(
                    filled ? (tint ?? Palette.brandViolet) : (tint?.opacity(0.14) ?? Palette.inset),
                    in: Capsule()
                )
                .contentShape(Rectangle().inset(by: -7))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tier 1 原地气泡内容

    private var moodQuickPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("原地投一颗心情琉璃球").font(.subheadline.weight(.bold))
                Spacer()
                Button("写随手记") {
                    showMoodPopover = false
                    onOpenFullMoodSheet()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.brandViolet)
            }
            HStack(spacing: 8) {
                ForEach(MoodLevel.allCases) { level in
                    Button {
                        onDropMood(level)
                        showMoodPopover = false
                    } label: {
                        VStack(spacing: 5) {
                            MoodSmileyOrb(mood: level, size: 40, showShadow: true)
                            Text(level.shortLabel)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .frame(width: 48, height: 62)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("投入\(level.label)心情球")
                }
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    private var habitQuickPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日习惯快捷打卡").font(.subheadline.weight(.bold))
                Spacer()
                Text("点一下同步入罐").font(.caption2).foregroundStyle(.secondary)
            }
            if document.activeTrackers.isEmpty {
                Text("还没有启用的习惯追踪器，前往「积攒」添加。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(document.activeTrackers.prefix(6)) { tracker in
                    let done = TrackerEngine.isCompleted(for: tracker, on: dateKey, in: document.trackerLogs)
                    let total = TrackerEngine.dayTotal(for: tracker, on: dateKey, in: document.trackerLogs)
                    HStack(spacing: 9) {
                        TrackerOrbView(colorHex: tracker.colorHex, symbol: tracker.iconName, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(tracker.name).font(.caption.weight(.bold))
                            Text(total > 0 ? TrackerEngine.formattedValue(total, for: tracker) : tracker.mode.label)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            onQuickLogTracker(tracker)
                        } label: {
                            let step = Int((tracker.stepValue ?? 1).rounded())
                            let lbl = done ? "✓ 已达标" : (tracker.mode == .metric ? "+\(step)\(tracker.unit ?? "")" : "+1")
                            Text(lbl)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(done ? Palette.brandGreen : .white)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 32)
                                .background(done ? Palette.brandGreen.opacity(0.16) : Palette.brandViolet, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(7)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(14)
        .frame(width: 292)
    }

    private var reminderRadarPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("临近提醒雷达").font(.subheadline.weight(.bold))
                Spacer()
                Text("联动日历").font(.caption2).foregroundStyle(.secondary)
            }
            if upcomingReminders.isEmpty {
                Text("暂无临近提醒，下面可直接快记一条。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(upcomingReminders.prefix(4), id: \.countdown.id) { item in
                    Button {
                        showReminderPopover = false
                        onOpenCountdown(item.countdown)
                    } label: {
                        HStack(spacing: 8) {
                            Circle().fill(Color(hexString: item.color)).frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.countdown.title)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(item.countdown.date)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(item.days == 0 ? "今天" : "\(item.days)天后")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hexString: item.color))
                        }
                        .padding(7)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            HStack(spacing: 6) {
                TextField("如：换隐形眼镜 / 体检", text: $quickReminderTitle)
                    .font(.caption)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Picker("天数", selection: $quickReminderDays) {
                    Text("1天后").tag(1)
                    Text("2天后").tag(2)
                    Text("3天后").tag(3)
                    Text("7天后").tag(7)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                Button("添加") {
                    let t = quickReminderTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !t.isEmpty else { return }
                    onAddQuickReminder(t, quickReminderDays)
                    quickReminderTitle = ""
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .frame(height: 32)
                .background(Palette.brandViolet, in: Capsule())
                .disabled(quickReminderTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(14)
        .frame(width: 306)
    }

    private func workQuickPopover(summary: RhythmDialMath.Summary) -> some View {
        let isPay = document.work.compensation == .salary
        return VStack(alignment: .leading, spacing: 10) {
            if document.enabledModules.shifts {
                HStack {
                    Text("快速调整今日班次").font(.subheadline.weight(.bold))
                    Spacer()
                    Button("详细编辑") {
                        showWorkPopover = false
                        onOpenShiftEditor()
                    }
                    .font(.caption.weight(.semibold))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(document.orderedShifts.prefix(6)) { shift in
                            Button {
                                onAssignTodayShift(shift.id)
                                showWorkPopover = false
                            } label: {
                                Text(shift.name)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(shift.tint)
                                    .padding(.horizontal, 11)
                                    .frame(minHeight: 34)
                                    .background(shift.tint.opacity(0.16), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Divider()
            }

            HStack {
                Text("轻记加班").font(.subheadline.weight(.bold))
                Spacer()
                Text(String(format: "今日 +%.1fh · 本月 %.1fh", summary.overtimeHours, monthOvertimeHours))
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color(hexString: "#D97706"))
            }
            Text("常规工作不霸占主环，加班段点亮为外缘琥珀延伸弧：")
                .font(.caption2)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach([0.5, 1.0, 2.0], id: \.self) { step in
                    Button {
                        onAddOvertime(step)
                    } label: {
                        Text(step == 0.5 ? "+0.5h" : "+\(Int(step))h")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background(Palette.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    onClearOvertime()
                } label: {
                    Text("清零")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 34)
                        .background(Color.red.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                Button {
                    onSetCompensation(.timeOff)
                } label: {
                    Text(String(format: "换调休 (%.1fh)", monthOvertimeHours))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(!isPay ? .white : .primary)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(!isPay ? Palette.brandViolet : Palette.card, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    onSetCompensation(.salary)
                } label: {
                    Text("算加班费 (¥\(Int((monthOvertimeHours * preferences.overtimeHourlyRate).rounded())))")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(isPay ? .white : .primary)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(isPay ? Palette.brandViolet : Palette.card, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    private func overlapListPopover(minute: Double, arcs: [DialArc]) -> some View {
        let hits = arcs.filter { minute >= $0.startMinute - 5 && minute <= $0.endMinute + 5 }
            .sorted { $0.startMinute < $1.startMinute }
        let snapped = RhythmDialMath.snap(minute, step: 15)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(RhythmDialMath.formatMinute(minute)) 并发（\(hits.count) 条）")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Button("＋ 叠加新建") {
                    overlapPopoverMinute = nil
                    onCreateEventRange(snapped, min(1439, snapped + 60))
                    resetToNow()
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(Palette.brandViolet, in: Capsule())
            }
            ForEach(hits) { arc in
                Button {
                    overlapPopoverMinute = nil
                    selectedArcID = arc.id
                    scrubbedMinute = nil
                    tipPillVisible = false
                } label: {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hexString: arc.colorHex))
                            .frame(width: 4, height: 26)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(arc.title).font(.caption.weight(.bold)).foregroundStyle(.primary)
                            Text("\(RhythmDialMath.formatMinute(arc.startMinute))–\(RhythmDialMath.formatMinute(arc.endMinute))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
                    }
                    .padding(7)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 276)
    }

    // MARK: - 拖拽 & 轻点手势（拖紫针停驻出浮窗 / 点空白归位 / 空白轨道拖画新建 / 拖端点调时）

    private func handleDragChanged(value: DragGesture.Value,
                                   layout: DialLayoutResult,
                                   pointerMinutes: Double) {
        let loc = value.location
        let moved = hypot(value.translation.width, value.translation.height) > 6

        if activeDrag == nil {
            let startPt = value.startLocation
            let dist = hypot(startPt.x - center.x, startPt.y - center.y)

            // 1. 优先命中已选中弧段的起止手柄
            if let selID = selectedArcID,
               let selItem = layout.rendered.first(where: { $0.arc.id == selID && $0.arc.isEditable }) {
                let pStart = RhythmDialMath.point(minute: selItem.arc.startMinute, radius: selItem.radius, center: center)
                let pEnd = RhythmDialMath.point(minute: selItem.arc.endMinute, radius: selItem.radius, center: center)
                if hypot(startPt.x - pStart.x, startPt.y - pStart.y) < 22 {
                    activeDrag = .arc(arc: selItem.arc, mode: .startHandle)
                    return
                }
                if hypot(startPt.x - pEnd.x, startPt.y - pEnd.y) < 22 {
                    activeDrag = .arc(arc: selItem.arc, mode: .endHandle)
                    return
                }
            }

            // 2. 命中紫色玻璃指针（宽容 20pt 触控热区）
            if dist >= 46 && dist <= 136 {
                let mAtTouch = RhythmDialMath.minute(for: startPt, center: center)
                var diff = abs(mAtTouch - pointerMinutes)
                if diff > 720 { diff = 1440 - diff }
                if diff < 34 {
                    activeDrag = .pointer
                    return
                }
            }

            // 3. 命中前景弧段
            if let hit = hitTestArc(at: startPt, layout: layout) {
                let startMin = RhythmDialMath.minute(for: startPt, center: center)
                activeDrag = .arc(arc: hit, mode: .moveBody(initialMinute: startMin))
                return
            }

            // 4. 空白轨道：短按归位，按住拖画新建
            if dist >= 56 && dist <= 128 {
                let snapped = RhythmDialMath.snap(RhythmDialMath.minute(for: startPt, center: center), step: 15)
                activeDrag = .drawPending(anchorMinute: snapped)
            }
            return
        }

        guard moved, let drag = activeDrag else { return }
        let curMin = RhythmDialMath.minute(for: loc, center: center)
        let qTick = Int(curMin / 15)
        if qTick != hapticQuarterTick { hapticQuarterTick = qTick }

        switch drag {
        case .pointer:
            selectedArcID = nil
            scrubbedMinute = curMin
            tipPillVisible = false
            pauseTask?.cancel()
            if preferences.needleTipPillMode == .onStop {
                pauseTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(160))
                    guard !Task.isCancelled, scrubbedMinute != nil else { return }
                    tipPillVisible = true
                }
            }

        case let .arc(arc, mode):
            guard arc.isEditable else { return }
            selectedArcID = arc.id
            scrubbedMinute = nil
            tipPillVisible = false
            let range = RhythmDialMath.adjustedRange(
                originalStart: Int(arc.startMinute.rounded()),
                originalEnd: Int(arc.endMinute.rounded()),
                mode: mode,
                pointerMinute: curMin,
                step: 15
            )
            liveDragPreview = (arc.id, range.start, range.end)

        case let .drawPending(anchor), let .draw(anchor):
            activeDrag = .draw(anchorMinute: anchor)
            selectedArcID = nil
            scrubbedMinute = nil
            tipPillVisible = false
            let m = RhythmDialMath.snap(curMin, step: 15)
            liveDrawRange = (min(anchor, m), max(anchor + 15, m))
        }
    }

    private func handleDragEnded(value: DragGesture.Value,
                                 layout: DialLayoutResult,
                                 liveMinutes: Double,
                                 pointerMinutes: Double) {
        let moved = hypot(value.translation.width, value.translation.height) > 6
        let finished = activeDrag
        activeDrag = nil
        pauseTask?.cancel()

        guard let finished else {
            if !moved { resetToNow() }
            return
        }

        if !moved {
            switch finished {
            case .pointer:
                if scrubbedMinute != nil {
                    resetToNow()
                } else {
                    scrubbedMinute = liveMinutes
                    tipPillVisible = preferences.needleTipPillMode != .off
                }
            case let .arc(arc, _):
                scrubbedMinute = nil
                tipPillVisible = false
                selectedArcID = (selectedArcID == arc.id) ? nil : arc.id
            case .drawPending, .draw:
                resetToNow()
            }
            liveDragPreview = nil
            liveDrawRange = nil
            return
        }

        switch finished {
        case .pointer:
            tipPillVisible = preferences.needleTipPillMode != .off

        case let .arc(arc, _):
            if let preview = liveDragPreview, preview.arcID == arc.id {
                commitRange(for: arc, start: preview.start, end: preview.end)
            }
            liveDragPreview = nil

        case .draw:
            if let range = liveDrawRange, range.end > range.start {
                let s = range.start
                let e = min(1439, max(s + 30, range.end))
                liveDrawRange = nil
                onCreateEventRange(s, e)
            } else {
                liveDrawRange = nil
            }

        case .drawPending:
            liveDrawRange = nil
            resetToNow()
        }
        _ = pointerMinutes
    }

    private func hitTestArc(at point: CGPoint, layout: DialLayoutResult) -> DialArc? {
        let dist = hypot(point.x - center.x, point.y - center.y)
        let m = RhythmDialMath.minute(for: point, center: center)
        var best: (arc: DialArc, score: CGFloat)?
        for item in layout.rendered {
            let radialDelta = abs(dist - item.radius)
            let tol = max(11, item.width / 2 + 5)
            guard radialDelta <= tol else { continue }
            guard m >= item.arc.startMinute - 10 && m <= item.arc.endMinute + 10 else { continue }
            if best == nil || radialDelta < best!.score {
                best = (item.arc, radialDelta)
            }
        }
        return best?.arc
    }

    private func resolvedArcs(from arcs: [DialArc]) -> [DialArc] {
        guard let preview = liveDragPreview else { return arcs }
        return arcs.map { arc in
            guard arc.id == preview.arcID else { return arc }
            return DialArc(
                id: arc.id, title: arc.title, kind: arc.kind,
                startMinute: Double(preview.start), endMinute: Double(preview.end),
                colorHex: arc.colorHex, symbol: arc.symbol,
                timeText: "\(EventClock.text(preview.start))–\(EventClock.text(preview.end))",
                target: arc.target,
                crossesFromPrevious: arc.crossesFromPrevious,
                crossesToNext: arc.crossesToNext,
                spanTag: arc.spanTag
            )
        }
    }

    private func nudgeArc(_ arc: DialArc, by delta: Int) {
        let dur = max(15, Int((arc.endMinute - arc.startMinute).rounded()))
        let nextStart = max(0, min(1439 - dur, Int(arc.startMinute.rounded()) + delta))
        commitRange(for: arc, start: nextStart, end: nextStart + dur)
    }

    private func commitRange(for arc: DialArc, start: Int, end: Int) {
        switch arc.target {
        case let .event(id, _, _, _):
            onCommitEventTime(id, start, end)
        case let .shift(dayKey, _, isOvernight) where !isOvernight:
            onCommitShiftTime(dayKey, start, end)
        default:
            break
        }
    }

    private func resetToNow() {
        withAnimation(.snappy(duration: 0.24)) {
            scrubbedMinute = nil
            tipPillVisible = false
            selectedArcID = nil
            focusedLaneIndex = nil
            liveDrawRange = nil
            liveDragPreview = nil
        }
    }

    private func exactMinute(from date: Date) -> Double {
        let comps = ScheduleCalendar.calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double(comps.hour ?? 0) * 60.0 + Double(comps.minute ?? 0) + Double(comps.second ?? 0) / 60.0
    }
}

// MARK: - 四角微组件液态玻璃样式修饰符

private extension View {
    func cornerComplicationStyle(_ cornerStyle: DialCornerStyle,
                                 material: CardMaterialStyle,
                                 isDark: Bool) -> some View {
        self
            .padding(.horizontal, cornerStyle == .plain ? 4 : 9)
            .padding(.vertical, cornerStyle == .plain ? 3 : 6)
            .frame(minHeight: 38)
            .background {
                if cornerStyle == .liquidGlass {
                    let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
                    switch material {
                    case .liquidGlass:
                        shape
                            .fill(isDark ? AnyShapeStyle(Color.white.opacity(0.08)) : AnyShapeStyle(.ultraThinMaterial))
                            .overlay(
                                shape.fill(isDark ? Color.white.opacity(0.03) : Color.white.opacity(0.62))
                            )
                            .overlay(
                                shape.strokeBorder(
                                    isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.92),
                                    lineWidth: 0.9
                                )
                            )
                            .shadow(color: .black.opacity(isDark ? 0.26 : 0.06), radius: 10, y: 4)
                    case .softFrost:
                        shape
                            .fill(Palette.card.opacity(0.92))
                            .overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6))
                    case .pureLight:
                        shape.fill(Palette.card)
                    }
                }
            }
    }
}

// MARK: - 44pt 迷你 24h 表盘缩略图（用于日历单日面板、设置表盘工坊与三架构实时预览）

struct MiniDial24hPreview: View {
    let arcs: [DialArc]
    var architecture: DialArchitecture = .smartThreeLane
    var skinID: DialSkinID = .nativeLight
    var overlapMode: SchemeCOverlapMode = .thinCompress
    var size: CGFloat = 46

    var body: some View {
        let spec = skinID.spec
        Canvas { context, sz in
            let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
            let scale = min(sz.width, sz.height) / 100.0
            let foreground = arcs.filter { $0.kind != .shift }
            let sample = foreground.isEmpty ? Self.placeholderArcs : foreground

            func drawMiniArc(r: CGFloat, w: CGFloat, start: Double, end: Double, color: Color) {
                var p = Path()
                p.addArc(center: c,
                         radius: r * scale,
                         startAngle: .degrees(start / 1440 * 360 - 90),
                         endAngle: .degrees(max(start + 15, end) / 1440 * 360 - 90),
                         clockwise: false)
                context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: w * scale, lineCap: .round))
            }

            switch architecture {
            case .smartThreeLane:
                let rs: [CGFloat] = [40, 31, 22]
                for i in 0..<3 {
                    let r = rs[i] * scale
                    context.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                   with: .color(spec.laneColor(i).opacity(0.18)), lineWidth: 6.5 * scale)
                }
                let placed = RhythmDialMath.assignLanes(sample, maxLanes: 3).placed
                for item in placed {
                    drawMiniArc(r: rs[item.lane], w: 6.5, start: item.arc.startMinute, end: item.arc.endMinute, color: spec.laneColor(item.lane))
                }

            case .dualAndHabitStar:
                let rs: [CGFloat] = [40, 31, 22]
                let cols: [Color] = [spec.laneColor(0), spec.laneColor(2), spec.laneColor(1)]
                for i in 0..<3 {
                    let r = rs[i] * scale
                    context.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                   with: .color(cols[i].opacity(0.18)), lineWidth: 6.2 * scale)
                }
                let placed = RhythmDialMath.assignLanes(sample.filter { $0.kind != .timer }, maxLanes: 2).placed
                for item in placed {
                    drawMiniArc(r: rs[item.lane], w: 6.2, start: item.arc.startMinute, end: item.arc.endMinute, color: cols[item.lane])
                }
                for m in [480.0, 840.0, 1200.0] {
                    let pt = RhythmDialMath.point(minute: m, radius: 22 * scale, center: c)
                    let dr = 2.8 * scale
                    context.fill(Path(ellipseIn: CGRect(x: pt.x - dr, y: pt.y - dr, width: dr * 2, height: dr * 2)),
                                 with: .color(cols[2]))
                }

            case .singleWideRing:
                let mainR = 32 * scale
                context.stroke(Path(ellipseIn: CGRect(x: c.x - mainR, y: c.y - mainR, width: mainR * 2, height: mainR * 2)),
                               with: .color(Color.primary.opacity(0.08)), lineWidth: 16 * scale)
                let hr = 43 * scale
                context.stroke(Path(ellipseIn: CGRect(x: c.x - hr, y: c.y - hr, width: hr * 2, height: hr * 2)),
                               with: .color(spec.laneColor(1).opacity(0.75)), lineWidth: 2.2 * scale)
                let placed = RhythmDialMath.assignSubLanes(sample, maxCols: overlapMode.maxColumns).placed
                for item in placed {
                    let subW = max(2.2, (13.5 - CGFloat(item.totalCols - 1) * 1.1) / CGFloat(item.totalCols))
                    let rStart: CGFloat = 32 + 6.75 - subW / 2
                    let r = rStart - CGFloat(item.col) * (subW + 1.1)
                    drawMiniArc(r: r, w: subW, start: item.arc.startMinute, end: item.arc.endMinute, color: Color(hexString: item.arc.colorHex))
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private static let placeholderArcs: [DialArc] = [
        DialArc(id: "p1", title: "", kind: .event, startMinute: 540, endMinute: 680, colorHex: "#2FA4FF", symbol: "calendar", timeText: "", target: .course(courseId: UUID())),
        DialArc(id: "p2", title: "", kind: .event, startMinute: 610, endMinute: 740, colorHex: "#FF6F47", symbol: "calendar", timeText: "", target: .course(courseId: UUID())),
        DialArc(id: "p3", title: "", kind: .timer, startMinute: 1140, endMinute: 1260, colorHex: "#32D583", symbol: "bolt", timeText: "", target: .course(courseId: UUID())),
    ]
}
