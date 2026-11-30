import SwiftUI

/// Tab 1 · 今日：24 小时节律表盘 + 运行中计时器状态条 + 今日待办与倒数日 + 快捷打卡与心情入口。
struct TodayScreen: View {
    let onOpenSettings: () -> Void
    let onQuickAction: (QuickPillAction) -> Void

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast

    @State private var sheet: TodaySheet?
    @State private var openEventRow: String?

    private var document: ScheduleDocument { store.document }
    private var modules: EnabledModules { document.enabledModules }
    private var today: String { store.todayKey }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 正在运行中的计时器实时横条
                    if let active = document.activeTimer, let tracker = document.tracker(active.trackerId) {
                        runningTimerBar(session: active, tracker: tracker)
                    }

                    // 24 小时圆形节律表盘
                    RhythmDial24hView(dateKey: today, document: document) {
                        sheet = .timeline
                    }

                    // 置顶 / 临近倒数日条
                    if modules.countdowns {
                        countdownStrip
                    }

                    // 今日节律概览（班次 / 课表 / 周期耗材 / 生理期隐私条）
                    todayRhythmCard

                    // 今日日程与待办清单
                    todayEventsCard

                    // 快捷习惯打卡与追踪
                    if modules.trackers && !document.activeTrackers.isEmpty {
                        quickTrackersCard
                    }

                    // 今日心情小卡片
                    if modules.moodJar {
                        todayMoodCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 96)
            }
            .background(Palette.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(item: $sheet) { item in
                switch item {
                case .dayEditor:
                    DayEditorSheet(date: today, initialSegment: modules.shifts ? .shift : .events)
                case .timeline:
                    DayTimelineSheet(startDate: today)
                case let .event(target):
                    EventEditorSheet(target: target)
                case let .countdown(cd):
                    CountdownEditorSheet(original: cd, today: today)
                case let .logTracker(tracker):
                    QuickLogTrackerSheet(tracker: tracker, dateKey: today)
                }
            }
        }
    }

    // MARK: - 顶栏

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            VStack(alignment: .leading, spacing: 1) {
                Text(todayHeadline)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(todaySubtitle)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .fixedSize()
        }
        .sharedBackgroundVisibility(.hidden)

        ToolbarItem(placement: .topBarTrailing) {
            NavigationLink {
                AgendaScreen(resetToken: 0, embedded: true)
            } label: {
                Image(systemName: "checklist")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("全部事项与日程清单")
        }

        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("设置与模块商店")
        }
    }

    private var todayHeadline: String {
        guard let parts = ScheduleCalendar.components(from: today) else { return "今日" }
        let weekday = ScheduleCalendar.weekdaySymbols[ScheduleCalendar.weekdayIndex(today)]
        return "\(parts.month + 1)月\(parts.day)日 周\(weekday)"
    }

    private var todaySubtitle: String {
        var bits = ["农历" + LunarCalendar.fullText(for: today)]
        if let festival = Festivals.festival(on: today) { bits.append(festival.name) }
        switch store.holidays.adjustment(on: today) {
        case .off: bits.append("休")
        case .work: bits.append("调休班")
        case nil: break
        }
        return bits.joined(separator: " · ")
    }

    // MARK: - 正在运行中的计时条

    private func runningTimerBar(session: ActiveTimerSession, tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        return TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let secs = session.remaining(at: ctx.date) ?? session.elapsed(at: ctx.date)
            HStack(spacing: 12) {
                Image(systemName: tracker.iconName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(tint, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(tracker.name) · \(session.isPaused ? "已暂停" : "计时中")")
                        .font(.subheadline.weight(.semibold))
                    Text(TrackerEngine.formattedClock(seconds: secs))
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(tint)
                }
                Spacer()
                Button {
                    store.togglePauseActiveTimer()
                } label: {
                    Image(systemName: session.isPaused ? "play.fill" : "pause.fill")
                        .frame(width: 36, height: 36)
                        .background(tint.opacity(0.14), in: Circle())
                        .foregroundStyle(tint)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(session.isPaused ? "继续计时" : "暂停计时")

                Button {
                    if let log = store.finishActiveTimer() {
                        showToast("已完成 \(tracker.name) \(TrackerEngine.formattedDuration(seconds: log.value))",
                                  symbol: "checkmark.circle.fill")
                    }
                } label: {
                    Text("完成")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(tint, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(tint.opacity(0.25), lineWidth: 1))
            .onTapGesture { onQuickAction(.timer) }
        }
    }

    // MARK: - 倒数日条

    @ViewBuilder
    private var countdownStrip: some View {
        let upcoming = CountdownMath.sorted(document.countdowns, today: today)
        if !upcoming.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(upcoming.prefix(4), id: \.0.id) { cd, status in
                        let tone = Tone.event(cd.color)
                        Button {
                            sheet = .countdown(cd)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: cd.symbol ?? "hourglass")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(tone.solid)
                                Text(cd.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(status.isToday ? "就是今天" : "\(status.caption) \(status.days) 天")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(tone.ink)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(tone.fill, in: Capsule())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Palette.card, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 今日节律概览（班次 / 课表 / 周期耗材 / 生理期）

    @ViewBuilder
    private var todayRhythmCard: some View {
        let todayRecord = store.record(on: today)
        let todayShift = todayRecord.flatMap { $0.planned ? document.shift($0.shiftId) : nil }
        let todayCourses = modules.courses ? CourseScheduleEngine.courses(on: today, config: document.courseSchedule) : []
        let dueBills = modules.recurringBills ? document.recurringBills.filter {
            (RecurringCycleEngine.daysRemaining(for: $0, today: today) ?? 999) <= 7
        } : []
        let menstrualStatus = modules.menstrual ? MenstrualEngine.status(on: today, config: document.menstrualConfig) : nil

        if modules.shifts || !todayCourses.isEmpty || !dueBills.isEmpty || menstrualStatus != nil {
            VStack(alignment: .leading, spacing: 10) {
                if modules.shifts {
                    Button { sheet = .dayEditor } label: {
                        HStack(spacing: 10) {
                            if let shift = todayShift, let rec = todayRecord {
                                ShiftOrb(shift: shift, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("今日班次 · \(shift.name)")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    let range = rec.fullRange(for: shift)
                                    Text(range.isEmpty ? "点这里修改当天班次" : "\(range) · \(HoursFormatter.compact(rec.hours)) 小时")
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Image(systemName: "calendar.badge.plus")
                                    .foregroundStyle(Palette.blue)
                                    .frame(width: 34, height: 34)
                                    .background(Palette.blue.opacity(0.12), in: Circle())
                                Text("今日未排班 · 点这里安排")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(10)
                        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if !todayCourses.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("今日课程（\(todayCourses.count) 节）")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(todayCourses) { course in
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(hexString: course.colorHex))
                                    .frame(width: 4, height: 24)
                                Text(course.name).font(.subheadline.weight(.medium))
                                Spacer()
                                Text("\(course.startTime)–\(course.endTime)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }

                if let status = menstrualStatus {
                    let privacy = document.menstrualConfig?.privacyMode ?? true
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Palette.pink.opacity(0.75))
                            .frame(width: 8, height: 8)
                        Text(privacy ? status.phase.privacyLabel : status.phase.label)
                            .font(.caption.weight(.semibold))
                        if let day = status.cycleDay {
                            Text("第 \(day) 天")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let left = MenstrualEngine.daysUntilNextPeriod(today: today, config: document.menstrualConfig), left > 0 {
                            Text("距下次约 \(left) 天")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Palette.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if !dueBills.isEmpty {
                    ForEach(dueBills) { bill in
                        let remain = RecurringCycleEngine.daysRemaining(for: bill, today: today) ?? 0
                        HStack(spacing: 10) {
                            Image(systemName: bill.iconName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color(hexString: bill.colorHex))
                            Text(bill.name)
                                .font(.caption.weight(.semibold))
                            Text(remain == 0 ? "今天到期" : "\(remain)天后")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(remain == 0 ? Palette.orange : .secondary)
                            Spacer()
                            Button("已完成") {
                                store.markRecurringBillCompleted(id: bill.id)
                                showToast("已完成「\(bill.name)」", symbol: "checkmark.circle.fill")
                            }
                            .font(.caption2.weight(.semibold))
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
            .card(cornerRadius: 22, padding: 14)
        }
    }

    // MARK: - 今日日程与待办

    private var todayEventsCard: some View {
        let occurrences = store.occurrences(on: today)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日日程与待办")
                    .font(.headline)
                Spacer()
                Button {
                    sheet = .event(.new(on: today, reminders: document.reminders))
                } label: {
                    Label("新建", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.blue.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("新建今日日程")
            }

            if occurrences.isEmpty {
                Text("今日暂无安排，享受自由节律，或点右上角快速添加。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 10)
            } else {
                VStack(spacing: 6) {
                    ForEach(occurrences) { occ in
                        SwipeActionsRow(id: occ.id, openRow: $openEventRow,
                                        onEdit: { sheet = .event(.edit(occ)) },
                                        onDelete: {
                                            if occ.event.recurrence.isRepeating {
                                                store.excludeOccurrence(eventId: occ.event.id, on: occ.startKey)
                                            } else {
                                                store.deleteEvent(id: occ.event.id)
                                            }
                                            showToast("已删除日程", symbol: "trash")
                                        },
                                        cornerRadius: 12) {
                            HStack(spacing: 8) {
                                EventRow(occurrence: occ, day: today, showsDoneMark: false)
                                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                                    .contentShape(Rectangle())
                                    .onTapGesture { sheet = .event(.edit(occ)) }
                                    .accessibilityElement(children: .combine)
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityAction { sheet = .event(.edit(occ)) }
                                Button {
                                    withAnimation(.snappy(duration: 0.25)) {
                                        store.toggleCompletion(eventId: occ.event.id, on: occ.startKey)
                                    }
                                } label: {
                                    Image(systemName: occ.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 22))
                                        .foregroundStyle(Tone.event(occ.event.color).solid)
                                        .frame(width: 34, height: 34)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(occ.isCompleted ? "取消完成" : "标记完成")
                            }
                            .padding(.leading, 10)
                            .padding(.trailing, 4)
                            .padding(.vertical, 6)
                            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }
        }
        .card(cornerRadius: 22, padding: 14)
    }

    // MARK: - 今日快捷追踪栏

    private var quickTrackersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日快捷打卡")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(document.activeTrackers.prefix(6)) { tracker in
                        let done = TrackerEngine.isCompleted(for: tracker, on: today, in: document.trackerLogs)
                        let todayTotal = TrackerEngine.dayTotal(for: tracker, on: today, in: document.trackerLogs)
                        let tint = Color(hexString: tracker.colorHex)
                        Button {
                            handleQuickTrackerTap(tracker)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: done && tracker.mode == .check ? "checkmark.circle.fill" : tracker.iconName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(done ? .white : tint)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(tracker.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(done ? .white : .primary)
                                    Text(todayTotal > 0 ? TrackerEngine.formattedValue(todayTotal, for: tracker) : tracker.mode.label)
                                        .font(.caption2)
                                        .foregroundStyle(done ? .white.opacity(0.88) : .secondary)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(done ? tint : Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .card(cornerRadius: 22, padding: 14)
    }

    private func handleQuickTrackerTap(_ tracker: TrackerDefinition) {
        switch tracker.mode {
        case .check:
            let done = store.toggleCheckTracker(tracker)
            showToast(done ? "\(tracker.name) 已打卡" : "已取消今日打卡", symbol: tracker.iconName)
        case .metric:
            store.quickIncrementTracker(tracker)
            let step = Int((tracker.stepValue ?? 1).rounded())
            showToast("\(tracker.name) +\(step)\(tracker.unit ?? "")", symbol: tracker.iconName)
        case .counter:
            if tracker.enableCostField || !tracker.presetTags.isEmpty {
                sheet = .logTracker(tracker)
            } else {
                store.quickIncrementTracker(tracker)
                showToast("\(tracker.name) +1", symbol: tracker.iconName)
            }
        case .timer:
            onQuickAction(.timer)
        }
    }

    // MARK: - 今日心情卡

    private var todayMoodCard: some View {
        let todayMoods = document.moodMoments.filter { $0.dateKey == today }
        return Button {
            onQuickAction(.mood)
        } label: {
            HStack(spacing: 12) {
                if let latest = todayMoods.first {
                    ZStack {
                        Circle()
                            .fill(Color(hexString: latest.mood.colorHex))
                            .frame(width: 40, height: 40)
                        Image(systemName: latest.mood.symbol)
                            .font(.body.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今日心情 · \(latest.mood.label)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(latest.note.isEmpty ? "今天已投入 \(todayMoods.count) 颗心情球，点按再记一刻" : latest.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Palette.orange.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: "sparkles")
                            .font(.body.weight(.bold))
                            .foregroundStyle(Palette.orange)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("给今天投一颗心情球")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("记录此刻情绪色彩，装进本月玻璃球罐")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Palette.orange)
            }
            .card(cornerRadius: 22, padding: 14)
        }
        .buttonStyle(.plain)
    }
}

private enum TodaySheet: Identifiable {
    case dayEditor
    case timeline
    case event(EventEditorTarget)
    case countdown(Countdown?)
    case logTracker(TrackerDefinition)

    var id: String {
        switch self {
        case .dayEditor: "dayEditor"
        case .timeline: "timeline"
        case let .event(t): "event-\(t.id)"
        case let .countdown(c): "cd-\(c?.id ?? "new")"
        case let .logTracker(t): "trk-\(t.id.uuidString)"
        }
    }
}
