import SwiftUI

// MARK: - 24 小时节律表盘纯数据计算（可单元测试）

enum DialArcKind: String, Hashable, Sendable {
    case shift
    case course
    case event
    case timer

    var lane: Int {
        switch self {
        case .shift, .course: 0   // 外环：排班与课表底座
        case .event, .timer: 1    // 内环：日程与专注/健身计时弧段
        }
    }

    var badge: String {
        switch self {
        case .shift: "班次"
        case .course: "课程"
        case .event: "日程"
        case .timer: "计时"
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

    var durationMinutes: Double { max(0, endMinute - startMinute) }
}

enum RhythmDialMath {

    struct Summary: Hashable, Sendable {
        let arcs: [DialArc]
        let busyHours: Double
        let freeHours: Double
    }

    static func build(for dateKey: String, document: ScheduleDocument, now: Date = Date()) -> Summary {
        var arcs: [DialArc] = []

        // 1. 昨日跨零点班次的今晨延续段（00:00 → 昨日班次结束时刻）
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
                        timeText: "00:00–\(times.end)"
                    ))
                }
            }

            // 2. 今日主班次弧段（跨夜截断到 24:00 并标注次日）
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
                            colorHex: shift.color,
                            symbol: crosses ? "moon.stars.fill" : "sun.max.fill",
                            timeText: crosses ? "\(times.start)–次日 \(times.end)" : "\(times.start)–\(times.end)"
                        ))
                    }
                }
            }
        }

        // 3. 今日课程弧段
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
                        timeText: "\(course.startTime)–\(course.endTime)"
                    ))
                }
            }
        }

        // 4. 今日定时日程时间块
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
                    colorHex: occ.event.color,
                    symbol: occ.event.symbol ?? "calendar",
                    timeText: occ.event.timeLabel
                ))
            }
        }

        // 5. 今日已完成的专注 / 健身计时弧段
        if document.enabledModules.trackers {
            let todayTimerLogs = document.trackerLogs.filter { $0.dateKey == dateKey && $0.startTime != nil }
            for log in todayTimerLogs {
                guard let tracker = document.tracker(log.trackerId),
                      let startDate = log.startTime
                else { continue }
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
                    endMinute: max(s + 12, e),
                    colorHex: tracker.colorHex,
                    symbol: tracker.iconName,
                    timeText: "\(startStr)–\(endStr)"
                ))
            }

            // 正在运行的实时计时器弧段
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
                    timeText: "\(startStr)–现在"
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
        return Summary(arcs: arcs, busyHours: busyHours, freeHours: freeHours)
    }
}

// MARK: - 24 小时圆形节律表盘视图

struct RhythmDial24hView: View {
    let dateKey: String
    let document: ScheduleDocument
    let onAdjustTime: () -> Void

    @State private var selectedArcID: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { ctx in
            let summary = RhythmDialMath.build(for: dateKey, document: document, now: ctx.date)
            let selectedArc = summary.arcs.first { $0.id == selectedArcID }
            let nowMinutes = currentMinute(from: ctx.date)

            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("24h 节律表盘")
                            .font(.headline)
                        Text(String(format: "已安排 %.1fh · 自由空隙 %.1fh", summary.busyHours, summary.freeHours))
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(action: onAdjustTime) {
                        Label("调时", systemImage: "slider.horizontal.3")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Palette.blue.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("调整今日班次与日程时间")
                }

                // 圆形双环 24h 表盘
                ZStack {
                    dialCanvas(arcs: summary.arcs, selectedID: selectedArcID, nowMinutes: nowMinutes)
                        .frame(width: 248, height: 248)
                        .contentShape(Circle())
                        .onTapGesture { location in
                            selectArc(at: location, size: 248, in: summary.arcs)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(String(format: "24小时节律表盘，今日共 %d 个时段，已安排 %.1f 小时，自由空隙 %.1f 小时",
                                                    summary.arcs.count, summary.busyHours, summary.freeHours))

                    // 表盘中心读数
                    VStack(spacing: 4) {
                        if let arc = selectedArc {
                            Image(systemName: arc.symbol)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Color(hexString: arc.colorHex))
                            Text(arc.title)
                                .font(.subheadline.weight(.bold))
                                .lineLimit(1)
                                .frame(maxWidth: 112)
                            Text(arc.timeText)
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Text(String(format: "%.1fh · %@", arc.durationMinutes / 60, arc.kind.badge))
                                .font(.caption2)
                                .foregroundStyle(Color(hexString: arc.colorHex))
                        } else {
                            Text(clockText(from: ctx.date))
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text(String(format: "自由 %.1fh", summary.freeHours))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Palette.green)
                            Text("点弧段查看详情")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .animation(.snappy(duration: 0.25), value: selectedArcID)
                    .allowsHitTesting(false)
                }

                // 弧段图例胶囊：支持点击高亮对应时段
                if !summary.arcs.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(summary.arcs) { arc in
                                let active = selectedArcID == arc.id
                                Button {
                                    withAnimation(.snappy(duration: 0.22)) {
                                        selectedArcID = active ? nil : arc.id
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(Color(hexString: arc.colorHex))
                                            .frame(width: 7, height: 7)
                                        Text(arc.title)
                                            .font(.caption2.weight(.semibold))
                                            .lineLimit(1)
                                        Text(arc.timeText)
                                            .font(.caption2)
                                            .monospacedDigit()
                                            .foregroundStyle(active ? .white.opacity(0.88) : .secondary)
                                    }
                                    .foregroundStyle(active ? .white : .primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        active ? Color(hexString: arc.colorHex) : Palette.inset,
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .card(cornerRadius: 24, padding: 16)
        }
    }

    private func dialCanvas(arcs: [DialArc], selectedID: String?, nowMinutes: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outerRadius: CGFloat = size.width / 2 - 22
            let innerRadius: CGFloat = outerRadius - 21

            // 底环轨道
            let outerTrack = Path(ellipseIn: CGRect(x: center.x - outerRadius, y: center.y - outerRadius,
                                                    width: outerRadius * 2, height: outerRadius * 2))
            context.stroke(outerTrack, with: .color(.secondary.opacity(0.11)),
                           style: StrokeStyle(lineWidth: 16, lineCap: .round))

            let innerTrack = Path(ellipseIn: CGRect(x: center.x - innerRadius, y: center.y - innerRadius,
                                                    width: innerRadius * 2, height: innerRadius * 2))
            context.stroke(innerTrack, with: .color(.secondary.opacity(0.07)),
                           style: StrokeStyle(lineWidth: 12, lineCap: .round))

            // 24 小时精致刻度
            for hour in 0..<24 {
                let angle = Double(hour) / 24.0 * 2.0 * .pi - .pi / 2
                let major = hour % 6 == 0
                let tickOuter = outerRadius + 13
                let tickInner = outerRadius + (major ? 7 : 10)
                var tick = Path()
                tick.move(to: CGPoint(x: center.x + cos(angle) * tickInner, y: center.y + sin(angle) * tickInner))
                tick.addLine(to: CGPoint(x: center.x + cos(angle) * tickOuter, y: center.y + sin(angle) * tickOuter))
                context.stroke(tick, with: .color(.secondary.opacity(major ? 0.55 : 0.25)),
                               lineWidth: major ? 1.8 : 1)

                if major {
                    let labelR = outerRadius + 20
                    let pt = CGPoint(x: center.x + cos(angle) * labelR, y: center.y + sin(angle) * labelR)
                    let text = Text(String(format: "%02d", hour))
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                    context.draw(text, at: pt, anchor: .center)
                }
            }

            // 绘制各时间弧段
            for arc in arcs {
                let radius = arc.kind.lane == 0 ? outerRadius : innerRadius
                let lineWidth: CGFloat = arc.kind.lane == 0 ? 16 : 12
                let isSelected = selectedID == arc.id
                let dimmed = selectedID != nil && !isSelected
                let startAngle = Angle.radians(arc.startMinute / 1440.0 * 2.0 * .pi - .pi / 2)
                let endAngle = Angle.radians(arc.endMinute / 1440.0 * 2.0 * .pi - .pi / 2)
                var path = Path()
                path.addArc(center: center, radius: radius,
                            startAngle: startAngle, endAngle: endAngle, clockwise: false)
                let color = Color(hexString: arc.colorHex)
                context.stroke(path,
                               with: .color(color.opacity(dimmed ? 0.28 : 0.94)),
                               style: StrokeStyle(lineWidth: isSelected ? lineWidth + 3 : lineWidth, lineCap: .round))
            }

            // 当前时刻指针点
            let nowAngle = nowMinutes / 1440.0 * 2.0 * .pi - .pi / 2
            let pointerPoint = CGPoint(x: center.x + cos(nowAngle) * outerRadius,
                                       y: center.y + sin(nowAngle) * outerRadius)
            let dotRect = CGRect(x: pointerPoint.x - 5.5, y: pointerPoint.y - 5.5, width: 11, height: 11)
            context.fill(Path(ellipseIn: dotRect), with: .color(.white))
            context.stroke(Path(ellipseIn: dotRect), with: .color(Palette.blue), lineWidth: 2.5)
        }
    }

    private func selectArc(at point: CGPoint, size: CGFloat, in arcs: [DialArc]) {
        let center = CGPoint(x: size / 2, y: size / 2)
        let dx = point.x - center.x
        let dy = point.y - center.y
        let dist = hypot(dx, dy)
        guard dist > 48 else {
            selectedArcID = nil
            return
        }
        var angle = atan2(dy, dx) + .pi / 2
        if angle < 0 { angle += 2 * .pi }
        let minute = angle / (2 * .pi) * 1440.0
        if let hit = arcs.first(where: { minute >= $0.startMinute - 12 && minute <= $0.endMinute + 12 }) {
            selectedArcID = selectedArcID == hit.id ? nil : hit.id
        } else {
            selectedArcID = nil
        }
    }

    private func currentMinute(from date: Date) -> Double {
        let c = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: date)
        return Double((c.hour ?? 0) * 60 + (c.minute ?? 0))
    }

    private func clockText(from date: Date) -> String {
        let c = ScheduleCalendar.calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}
