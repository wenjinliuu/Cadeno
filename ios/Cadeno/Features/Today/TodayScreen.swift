import SwiftUI

/// Tab 1 · 今日：纯白/皮肤画布上的可切换 3 架构 24 小时节律表盘（带四角液态玻璃微组件、原地气泡与针尖外侧新建浮窗）
/// + 跨天/全天顶部横幅 + 运行中计时器横条 + 液态玻璃快捷卡片。
struct TodayScreen: View {
    var onOpenSettings: () -> Void = {}
    let onQuickAction: (QuickPillAction) -> Void
    var onOpenAccumulate: () -> Void = {}

    @Environment(ScheduleStore.self) private var store
    @Environment(AppPreferences.self) private var preferences
    @Environment(\.showToast) private var showToast

    @State private var sheet: TodaySheet?
    @State private var openEventRow: String?

    private var document: ScheduleDocument { store.document }
    private var modules: EnabledModules { document.enabledModules }
    private var today: String { store.todayKey }
    private var currentMonthKey: String { String(today.prefix(7)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 跨多天 / 全天紧凑横幅（不占圆环主轨道）
                    allDayBannerStrip

                    // 正在运行中的计时器实时横条
                    if let active = document.activeTimer, let tracker = document.tracker(active.trackerId) {
                        runningTimerBar(session: active, tracker: tracker)
                    }

                    // 核心：无卡片底的 24 小时节律表盘（支持 A/B/C 三套架构与全量可选项）
                    RhythmDial24hView(
                        dateKey: today,
                        document: document,
                        monthOvertimeHours: store.monthQuickOvertimeHours(monthKey: currentMonthKey),
                        onAdjustTimeline: { sheet = .timeline },
                        onCreateEventRange: { startMin, endMin in
                            sheet = .event(.new(on: today, startMinute: startMin, endMinute: endMin, reminders: document.reminders))
                        },
                        onEditEventId: { eventId, occDate in
                            if let occ = store.occurrences(on: today).first(where: { $0.event.id == eventId && $0.startKey == occDate })
                                ?? store.occurrences(on: today).first(where: { $0.event.id == eventId }) {
                                sheet = .event(.edit(occ))
                            }
                        },
                        onToggleEventCompletion: { eventId, occDate in
                            withAnimation(.snappy(duration: 0.25)) {
                                store.toggleCompletion(eventId: eventId, on: occDate)
                            }
                            showToast("已更新日程完成状态", symbol: "checkmark.circle.fill")
                        },
                        onCommitEventTime: { eventId, startMin, endMin in
                            store.updateEventTime(eventId: eventId, startMinute: startMin, endMinute: endMin)
                            showToast("已调整时间至 \(EventClock.text(startMin))–\(EventClock.text(endMin))",
                                      symbol: "clock.badge.checkmark")
                        },
                        onCommitShiftTime: { dayKey, startMin, endMin in
                            store.updateShiftCustomTime(on: dayKey, startMinute: startMin, endMinute: endMin)
                            showToast("已微调今日班次 \(EventClock.text(startMin))–\(EventClock.text(endMin))",
                                      symbol: "clock.badge.checkmark")
                        },
                        onOpenShiftEditor: { sheet = .dayEditor },
                        onAssignTodayShift: { shiftId in
                            store.assign(shiftId: shiftId, to: today)
                            let name = document.shift(shiftId)?.name ?? "班次"
                            showToast("今日已调整为「\(name)」", symbol: "arrow.triangle.2.circlepath")
                        },
                        onAddOvertime: { step in
                            store.addQuickOvertime(step, on: today)
                            if preferences.dialShiftStyle == .hidden {
                                preferences.dialShiftStyle = .overtimeOnly
                            }
                            let txt = step == 0.5 ? "+0.5h" : "+\(Int(step))h"
                            showToast("已记加班 \(txt)（外圈琥珀弧已点亮）", symbol: "bolt.fill")
                        },
                        onClearOvertime: {
                            store.clearQuickOvertime(on: today)
                            showToast("已清零今日加班", symbol: "bolt.slash")
                        },
                        onSetCompensation: { mode in
                            store.setOvertimeCompensation(mode)
                            showToast("加班默认换算：\(mode == .salary ? "算加班费" : "换调休")", symbol: "checkmark.circle.fill")
                        },
                        onDropMood: { level in
                            store.addMoodMoment(MoodMoment(dateKey: today, mood: level, note: "", tags: []))
                            showToast("已投入「\(level.shortLabel)」琉璃球到玻璃罐", symbol: level.symbol)
                        },
                        onQuickLogTracker: { tracker in
                            handleQuickTrackerTap(tracker)
                        },
                        onAddQuickReminder: { title, days in
                            store.addQuickReminder(title: title, inDays: days)
                            showToast("已添加提醒：\(days)天后「\(title)」", symbol: "bell.badge.fill")
                        },
                        onOpenTimer: { onQuickAction(.timer) },
                        onOpenFullMoodSheet: { onQuickAction(.mood) },
                        onOpenCountdown: { cd in sheet = .countdown(cd) }
                    )
                    .padding(.top, 2)

                    // 今日日程与待办清单（液态玻璃 / 柔和磨砂 / 纯净轻白随偏好切换）
                    todayEventsCard

                    // 快捷习惯打卡与追踪（使用重绘光学矢量习惯球）
                    if modules.trackers && !document.activeTrackers.isEmpty {
                        quickTrackersCard
                    }

                    // 课表 / 生理期 / 到期周期耗材（按需呈现，不留空卡）
                    todayExtrasCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 108)
            }
            .cadenoCanvasBackground()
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
                DialStudioView()
            } label: {
                Image(systemName: "circle.grid.2x1.left.filled")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("表盘架构与皮肤工坊")
        }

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
            Button {
                sheet = .event(.new(on: today, reminders: document.reminders))
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("新建今日日程")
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

    // MARK: - 全天 / 跨多天紧凑横幅

    @ViewBuilder
    private var allDayBannerStrip: some View {
        let banners = store.occurrences(on: today).filter { $0.event.isAllDay || $0.isMultiDay }
        if !banners.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(banners) { occ in
                        let col = Tone.event(occ.event.color).solid
                        let spanLabel: String = {
                            if occ.isMultiDay, let t = DayNumber.of(today) {
                                let total = max(2, occ.end - occ.start + 1)
                                let cur = max(1, min(total, t - occ.start + 1))
                                return "第\(cur)/\(total)天"
                            }
                            return "全天"
                        }()
                        Button {
                            sheet = .event(.edit(occ))
                        } label: {
                            HStack(spacing: 6) {
                                Circle().fill(col).frame(width: 6, height: 6)
                                Text(occ.event.title)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(col)
                                    .lineLimit(1)
                                Text("· \(spanLabel)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(col.opacity(0.76))
                            }
                            .padding(.horizontal, 11)
                            .frame(minHeight: 30)
                            .background(col.opacity(0.11), in: Capsule())
                            .overlay(Capsule().strokeBorder(col.opacity(0.24), lineWidth: 0.8))
                            .contentShape(Rectangle().inset(by: -7))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(occ.event.title)，\(spanLabel)")
                    }
                }
            }
        }
    }

    // MARK: - 正在运行中的计时条

    private func runningTimerBar(session: ActiveTimerSession, tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        return TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let secs = session.remaining(at: ctx.date) ?? session.elapsed(at: ctx.date)
            HStack(spacing: 12) {
                TrackerOrbView(colorHex: tracker.colorHex, symbol: tracker.iconName, size: 40)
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
                        .frame(width: 40, height: 40)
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
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .background(tint, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .cadenoGlassCard(cornerRadius: 20, padding: 12)
            .onTapGesture { onQuickAction(.timer) }
        }
    }

    // MARK: - 今日日程与待办

    private var todayEventsCard: some View {
        let occurrences = store.occurrences(on: today)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 7) {
                    Circle()
                        .fill(Palette.brandCoral)
                        .frame(width: 8, height: 8)
                    Text("今日时间块（\(occurrences.count)）")
                        .font(.headline)
                }
                Spacer()
                Button {
                    sheet = .event(.new(on: today, reminders: document.reminders))
                } label: {
                    Label("新建", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.brandCoral)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 32)
                        .background(Palette.brandCoral.opacity(0.12), in: Capsule())
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("新增今日日程")
            }

            if occurrences.isEmpty {
                Button {
                    sheet = .event(.new(on: today, reminders: document.reminders))
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Palette.brandCoral)
                        Text("今日暂无日程，拖紫针停住或拖画空白轨道即可新建")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Palette.inset.opacity(0.75), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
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
                                        cornerRadius: 14) {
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
                                        .frame(width: 40, height: 40)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(occ.isCompleted ? "取消完成" : "标记完成")
                            }
                            .padding(.leading, 10)
                            .padding(.trailing, 4)
                            .padding(.vertical, 4)
                            .background(Palette.inset.opacity(0.82), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
            }
        }
        .cadenoGlassCard(cornerRadius: 22, padding: 14)
    }

    // MARK: - 今日快捷打卡（搭配重绘光学矢量习惯球）

    private var quickTrackersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 7) {
                    Circle()
                        .fill(Palette.brandGreen)
                        .frame(width: 8, height: 8)
                    Text("今日习惯与积攒")
                        .font(.headline)
                }
                Spacer()
                Button(action: onOpenAccumulate) {
                    HStack(spacing: 3) {
                        Text("玻璃罐")
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.brandGreen)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 32)
                    .background(Palette.brandGreen.opacity(0.12), in: Capsule())
                    .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("前往积攒玻璃罐")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(document.activeTrackers.prefix(6)) { tracker in
                        let done = TrackerEngine.isCompleted(for: tracker, on: today, in: document.trackerLogs)
                        let todayTotal = TrackerEngine.dayTotal(for: tracker, on: today, in: document.trackerLogs)
                        let tint = Color(hexString: tracker.colorHex)
                        Button {
                            handleQuickTrackerTap(tracker)
                        } label: {
                            HStack(spacing: 8) {
                                TrackerOrbView(colorHex: tracker.colorHex, symbol: tracker.iconName, size: 28)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(tracker.name)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text(todayTotal > 0 ? TrackerEngine.formattedValue(todayTotal, for: tracker) : tracker.mode.label)
                                        .font(.caption2)
                                        .foregroundStyle(done ? tint : .secondary)
                                }
                                if done {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(tint)
                                }
                            }
                            .padding(.horizontal, 11)
                            .frame(minHeight: 46)
                            .background(
                                done ? tint.opacity(0.12) : Palette.inset.opacity(0.84),
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .strokeBorder(done ? tint.opacity(0.32) : Color.primary.opacity(0.05), lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(PressableIcon())
                    }
                }
            }
        }
        .cadenoGlassCard(cornerRadius: 22, padding: 14)
    }

    private func handleQuickTrackerTap(_ tracker: TrackerDefinition) {
        switch tracker.mode {
        case .check:
            let done = store.toggleCheckTracker(tracker)
            showToast(done ? "\(tracker.name) 已打卡并入罐" : "已取消今日打卡", symbol: tracker.iconName)
        case .metric:
            store.quickIncrementTracker(tracker)
            let step = Int((tracker.stepValue ?? 1).rounded())
            showToast("\(tracker.name) +\(step)\(tracker.unit ?? "") · 新球已入罐", symbol: tracker.iconName)
        case .counter:
            if tracker.enableCostField || !tracker.presetTags.isEmpty {
                sheet = .logTracker(tracker)
            } else {
                store.quickIncrementTracker(tracker)
                showToast("\(tracker.name) +1 已入罐", symbol: tracker.iconName)
            }
        case .timer:
            onQuickAction(.timer)
        }
    }

    // MARK: - 课程 / 生理期 / 近期到期周期耗材（按需呈现）

    @ViewBuilder
    private var todayExtrasCard: some View {
        let todayCourses = modules.courses ? CourseScheduleEngine.courses(on: today, config: document.courseSchedule) : []
        let dueBills = modules.recurringBills ? document.recurringBills.filter {
            (RecurringCycleEngine.daysRemaining(for: $0, today: today) ?? 999) <= 7
        } : []
        let menstrualStatus = modules.menstrual ? MenstrualEngine.status(on: today, config: document.menstrualConfig) : nil

        if !todayCourses.isEmpty || !dueBills.isEmpty || menstrualStatus != nil {
            VStack(alignment: .leading, spacing: 10) {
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
                            .background(Palette.inset.opacity(0.82), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
                    .background(Palette.inset.opacity(0.82), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if !dueBills.isEmpty {
                    ForEach(dueBills) { bill in
                        let remain = RecurringCycleEngine.daysRemaining(for: bill, today: today) ?? 0
                        HStack(spacing: 10) {
                            Image(systemName: bill.iconName)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hexString: bill.colorHex))
                                .frame(width: 28, height: 28)
                                .background(Color(hexString: bill.colorHex).opacity(0.14), in: Circle())
                            VStack(alignment: .leading, spacing: 1) {
                                Text(bill.name).font(.caption.weight(.semibold))
                                Text(remain <= 0 ? "今日到期" : "还有 \(remain) 天")
                                    .font(.caption2)
                                    .foregroundStyle(remain <= 1 ? Palette.red : .secondary)
                            }
                            Spacer()
                            Button("已完成") {
                                store.markRecurringBillCompleted(id: bill.id, on: today)
                                showToast("已更新「\(bill.name)」下个周期", symbol: "checkmark.circle.fill")
                            }
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color(hexString: bill.colorHex))
                            .padding(.horizontal, 10)
                            .frame(minHeight: 30)
                            .background(Color(hexString: bill.colorHex).opacity(0.14), in: Capsule())
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.inset.opacity(0.82), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
            .cadenoGlassCard(cornerRadius: 22, padding: 14)
        }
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
        case .dayEditor: return "dayEditor"
        case .timeline: return "timeline"
        case let .event(target): return "event-\(target.id)"
        case let .countdown(cd): return "countdown-\(cd?.id ?? "new")"
        case let .logTracker(t): return "tracker-\(t.id.uuidString)"
        }
    }
}
