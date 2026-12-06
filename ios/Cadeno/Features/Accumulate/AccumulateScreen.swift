import SwiftUI

/// Tab 3 · 积攒（去乱重构版）：
/// - 顶栏由 3 排精简为 1 排留白标题栏（`2026年12月 ▾` 气泡收起月/年/全部与翻月；右上角切换球罐⇄同心习惯环 + 添加）；
/// - 主角是纯原生清透液态玻璃物理大罐（直出画布、动态球径缩放、支持 3 套重绘琉璃球风格）；
/// - 罐底仅保留 1 条克制的 `全部 | 心情 | 习惯` 分合胶囊 + `＋ 投心情` 原地气泡；
/// - 下半区 2 列轻盈液态玻璃习惯卡（点卡单罐隔离，点右上角 `+`/`✓` 立刻记录并掉球）；
/// - 情绪碎片默认折叠展示最新 2 条，点按展开当月全部。
struct AccumulateScreen: View {
    var onOpenSettings: () -> Void = {}

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.colorScheme) private var colorScheme

    @State private var heroMode: HeroMode = .glassJar
    @State private var jarScope: JarFilterScope = .combined
    @State private var jarPeriod: JarPeriod = .month
    @State private var sheet: AccumulateSheet?
    @State private var showPeriodPopover = false
    @State private var showMoodQuickPopover = false
    @State private var showAllMoodNotes = false

    enum HeroMode: String, CaseIterable, Identifiable {
        case glassJar = "玻璃球罐"
        case habitRings = "习惯环"
        var id: String { rawValue }
    }

    private var document: ScheduleDocument { store.document }

    private var periodDisplayLabel: String {
        switch jarPeriod {
        case .month: return store.focusedMonthLabel
        case .year: return "\(store.focusedYear) 全年"
        case .all: return "全部累计"
        }
    }

    private var activeScopeTracker: TrackerDefinition? {
        guard case let .tracker(id) = jarScope else { return nil }
        return document.activeTrackers.first { $0.id == id }
    }

    private var effectiveScope: JarFilterScope {
        switch jarScope {
        case .combined:
            if !document.enabledModules.moodJar && document.enabledModules.trackers { return .habitsOnly }
            if document.enabledModules.moodJar && !document.enabledModules.trackers { return .moodOnly }
            return .combined
        case .moodOnly:
            return document.enabledModules.moodJar ? .moodOnly : .habitsOnly
        case .habitsOnly:
            return document.enabledModules.trackers ? .habitsOnly : .moodOnly
        case let .tracker(id):
            return document.activeTrackers.contains(where: { $0.id == id }) ? .tracker(id) : .combined
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 主视觉区：纯净液态玻璃球罐 OR 同心圆习惯环
                    if heroMode == .glassJar {
                        unifiedJarSection
                    } else {
                        let tracks = TrackerEngine.habitRings(year: store.focusedYear, month: store.focusedMonth, document: document)
                        ConcentricHabitRingsView(
                            year: store.focusedYear,
                            month: store.focusedMonth,
                            tracks: tracks,
                            todayKey: store.todayKey,
                            onManage: { sheet = .templateLibrary }
                        )
                    }

                    // 下半区：2 列液态玻璃习惯卡（点卡隔离单罐，点圆钮直接掉球）
                    if document.enabledModules.trackers {
                        trackerGridSection
                    }

                    // 情绪碎片精选（默认折叠最新 2 条，避免刷屏）
                    if document.enabledModules.moodJar {
                        recentMoodsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 108)
            }
            .cadenoCanvasBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(item: $sheet) { item in
                switch item {
                case .dropMood:
                    QuickMoodSheet()
                case .templateLibrary:
                    TrackerTemplateLibrarySheet()
                case let .logTracker(tracker):
                    QuickLogTrackerSheet(tracker: tracker)
                case let .timer(trackerID):
                    LiveTimerSheet(preferredTrackerId: trackerID)
                }
            }
        }
    }

    // MARK: - 单排留白顶栏（替代旧版 3 排控制条）

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            HStack(spacing: 8) {
                Text("积攒")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Button {
                    showPeriodPopover.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Text(periodDisplayLabel)
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 30)
                    .background(Palette.card.opacity(0.9), in: Capsule())
                    .contentShape(Rectangle().inset(by: -7))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("切换统计周期，当前\(periodDisplayLabel)")
                .popover(isPresented: $showPeriodPopover, arrowEdge: .top) {
                    periodSelectorPopover
                        .presentationCompactAdaptation(.popover)
                }
            }
            .fixedSize()
        }
        .sharedBackgroundVisibility(.hidden)

        ToolbarItem(placement: .topBarTrailing) {
            Button {
                withAnimation(.snappy(duration: 0.28)) {
                    heroMode = heroMode == .glassJar ? .habitRings : .glassJar
                }
            } label: {
                Image(systemName: heroMode == .glassJar ? "circle.circle" : "sparkles")
                    .foregroundStyle(heroMode == .habitRings ? Palette.brandViolet : .primary)
            }
            .accessibilityLabel(heroMode == .glassJar ? "切换到同心圆习惯环" : "切换回物理玻璃球罐")
        }

        ToolbarItem(placement: .topBarTrailing) {
            Button {
                sheet = .templateLibrary
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("添加追踪器或浏览模版库")
        }
    }

    private var periodSelectorPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("统计周期（球径自动缩放）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            ForEach(JarPeriod.allCases) { period in
                let active = jarPeriod == period
                let hint: String = switch period {
                case .month: "\(store.focusedMonthLabel)（大球）"
                case .year: "\(store.focusedYear) 全年（中球）"
                case .all: "全部累计（密集小球）"
                }
                Button {
                    withAnimation(.snappy(duration: 0.24)) { jarPeriod = period }
                    if period != .month { showPeriodPopover = false }
                } label: {
                    HStack {
                        Text(hint)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(active ? .white : .primary)
                        Spacer()
                        if active {
                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 38)
                    .background(active ? Palette.brandViolet : Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if jarPeriod == .month || heroMode == .habitRings {
                Divider()
                HStack {
                    Button {
                        withAnimation(.snappy(duration: 0.24)) { store.changeMonth(by: -1) }
                    } label: {
                        Label("上月", systemImage: "chevron.left")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background(Palette.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("上个月")

                    Button {
                        withAnimation(.snappy(duration: 0.24)) { store.changeMonth(by: 1) }
                    } label: {
                        HStack(spacing: 4) {
                            Text("下月")
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(Palette.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("下个月")
                }
            }
        }
        .padding(14)
        .frame(width: 256)
    }

    // MARK: - 纯净物理玻璃大罐 + 单条底部 `全部 | 心情 | 习惯` 胶囊

    private var unifiedJarSection: some View {
        let scope = effectiveScope
        let jarData = CadenoJarBuilder.build(
            document: document,
            scope: scope,
            period: jarPeriod,
            focusedMonthKey: store.focusedMonthKey,
            focusedYear: store.focusedYear
        )

        return VStack(spacing: 10) {
            PhysicsGlassJarView(
                jar: jarData,
                periodLabel: periodDisplayLabel,
                scopeTitle: scopeTitle(for: scope),
                emptyHint: scopeEmptyHint(for: scope),
                accentColor: scopeAccent(for: scope),
                actionLabel: scopeActionLabel(for: scope),
                onAction: { triggerJarPrimaryAction(for: scope) },
                height: 274
            )

            // 罐底单条克制分合胶囊（完整保留 UI 测试无障碍标签）
            HStack(spacing: 8) {
                if let isolated = activeScopeTracker {
                    Button {
                        withAnimation(.snappy(duration: 0.24)) { jarScope = .combined }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.caption2.weight(.bold))
                            Text("返回全部（当前：\(isolated.name)）")
                                .font(.caption.weight(.bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Palette.brandViolet, in: Capsule())
                        .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("全部合并玻璃罐")

                    NavigationLink {
                        TrackerDetailView(trackerID: isolated.id)
                    } label: {
                        Text("详情")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .glassPill(interactive: true)
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 2) {
                        if document.enabledModules.moodJar && document.enabledModules.trackers {
                            scopeSegButton(title: "全部", a11y: "全部合并玻璃罐", selected: scope == .combined) {
                                jarScope = .combined
                            }
                        }
                        if document.enabledModules.moodJar {
                            scopeSegButton(title: "心情", a11y: "心情笑脸玻璃罐", selected: scope == .moodOnly) {
                                jarScope = .moodOnly
                            }
                        }
                        if document.enabledModules.trackers {
                            scopeSegButton(title: "习惯", a11y: "全部习惯玻璃罐", selected: scope == .habitsOnly) {
                                jarScope = .habitsOnly
                            }
                        }
                    }
                    .padding(3)
                    .background(
                        Palette.card.opacity(colorScheme == .dark ? 0.78 : 0.92),
                        in: Capsule()
                    )
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6))
                }

                Spacer(minLength: 4)

                if document.enabledModules.moodJar {
                    Button {
                        showMoodQuickPopover = true
                    } label: {
                        Label("投心情", systemImage: "plus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .glassPill(interactive: true)
                            .contentShape(Rectangle().inset(by: -4))
                    }
                    .buttonStyle(PressableIcon())
                    .accessibilityLabel("快捷投入心情球")
                    .popover(isPresented: $showMoodQuickPopover, arrowEdge: .bottom) {
                        moodQuickDropPopover
                            .presentationCompactAdaptation(.popover)
                    }
                }
            }
        }
    }

    private func scopeSegButton(title: String, a11y: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.22)) { action() }
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(selected ? (colorScheme == .dark ? Color.black : Color.white) : .secondary)
                .padding(.horizontal, 13)
                .frame(minHeight: 30)
                .background(selected ? Color.primary : Color.clear, in: Capsule())
                .contentShape(Rectangle().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(a11y)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var moodQuickDropPopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("原地投一颗心情琉璃球").font(.subheadline.weight(.bold))
                Spacer()
                Button("写随手记") {
                    showMoodQuickPopover = false
                    sheet = .dropMood
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.brandViolet)
            }
            HStack(spacing: 8) {
                ForEach(MoodLevel.allCases) { level in
                    Button {
                        store.addMoodMoment(MoodMoment(dateKey: store.todayKey, mood: level, note: "", tags: []))
                        showToast("已投入「\(level.shortLabel)」琉璃球", symbol: level.symbol)
                        showMoodQuickPopover = false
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

    private func scopeTitle(for scope: JarFilterScope) -> String {
        switch scope {
        case .combined: return "合并大罐"
        case .moodOnly: return "心情琉璃罐"
        case .habitsOnly: return "习惯总罐"
        case let .tracker(id):
            if let t = document.tracker(id) { return "\(t.name)罐" }
            return "主题罐"
        }
    }

    private func scopeEmptyHint(for scope: JarFilterScope) -> String {
        switch scope {
        case .combined: return "投一颗心情琉璃球或完成一次习惯打卡，\n看它们落进你的透明玻璃罐"
        case .moodOnly: return "投下这个阶段的第一颗心情琉璃球，\n记录此刻情绪色彩"
        case .habitsOnly: return "每一次打卡、运动、专注或喝奶茶，\n都会化作一颗彩球落进玻璃罐"
        case let .tracker(id):
            let name = document.tracker(id)?.name ?? "习惯"
            return "每一次「\(name)」都会化作一颗彩球\n装进专属玻璃罐"
        }
    }

    private func scopeAccent(for scope: JarFilterScope) -> Color {
        switch scope {
        case .combined: return Palette.brandViolet
        case .moodOnly: return Palette.orange
        case .habitsOnly: return Palette.brandGreen
        case let .tracker(id):
            if let t = document.tracker(id) { return Color(hexString: t.colorHex) }
            return Palette.brandBlue
        }
    }

    private func scopeActionLabel(for scope: JarFilterScope) -> String {
        switch scope {
        case .combined, .moodOnly: return "投心情"
        case .habitsOnly: return "记习惯"
        case .tracker: return "记一笔"
        }
    }

    private func triggerJarPrimaryAction(for scope: JarFilterScope) {
        switch scope {
        case .combined, .moodOnly:
            sheet = .dropMood
        case .habitsOnly:
            if let first = document.activeTrackers.first {
                triggerCardAction(first)
            } else {
                sheet = .templateLibrary
            }
        case let .tracker(id):
            if let tracker = document.tracker(id) {
                if tracker.mode == .timer {
                    sheet = .timer(tracker.id)
                } else {
                    sheet = .logTracker(tracker)
                }
            }
        }
    }

    // MARK: - 2 列轻盈液态玻璃习惯卡（点卡隔离单罐 · 点圆钮直接掉球）

    private var trackerGridSection: some View {
        let doneCount = document.activeTrackers.filter {
            TrackerEngine.isCompleted(for: $0, on: store.todayKey, in: document.trackerLogs)
        }.count
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("今日习惯")
                    .font(.subheadline.weight(.bold))
                Text("点卡看单罐 · 点圆钮掉球")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(doneCount)/\(document.activeTrackers.count)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(document.activeTrackers) { tracker in
                    trackerTile(tracker)
                }
            }
        }
    }

    private func trackerTile(_ tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        let summary = TrackerEngine.monthSummary(for: tracker, monthKey: store.focusedMonthKey, in: document.trackerLogs)
        let todayTotal = TrackerEngine.dayTotal(for: tracker, on: store.todayKey, in: document.trackerLogs)
        let todayDone = TrackerEngine.isCompleted(for: tracker, on: store.todayKey, in: document.trackerLogs)
        let isRunning = document.activeTimer?.trackerId == tracker.id
        let isIsolated: Bool = {
            if case let .tracker(id) = jarScope { return id == tracker.id }
            return false
        }()
        let progress: Double = {
            if let goal = tracker.dailyGoal, goal > 0 {
                return min(1.0, todayTotal / goal)
            }
            return todayDone ? 1.0 : (todayTotal > 0 ? 0.55 : 0.0)
        }()

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center) {
                TrackerOrbView(colorHex: tracker.colorHex, symbol: tracker.iconName, size: 32)
                Spacer()
                Button {
                    triggerCardAction(tracker)
                } label: {
                    Image(systemName: actionSymbol(for: tracker, done: todayDone, running: isRunning))
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(tint, in: Circle())
                        .contentShape(Rectangle().inset(by: -9))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("\(tracker.name) \(todayDone ? "已达标，继续记录" : "快捷记录")")
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(tracker.name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(tileSubtitle(tracker: tracker, summary: summary, todayTotal: todayTotal))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(progress > 0 ? 6 : 0, geo.size.width * progress))
                }
            }
            .frame(height: 4.5)
        }
        .cadenoGlassCard(cornerRadius: 19, padding: 12)
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .strokeBorder(isIsolated ? Palette.brandViolet : Color.clear, lineWidth: 1.8)
        )
        .contentShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
        .onTapGesture {
            withAnimation(.snappy(duration: 0.24)) {
                heroMode = .glassJar
                jarScope = isIsolated ? .combined : .tracker(tracker.id)
            }
        }
        .contextMenu {
            NavigationLink {
                TrackerDetailView(trackerID: tracker.id)
            } label: {
                Label("查看历史明细", systemImage: "chart.bar")
            }
            Button {
                sheet = .logTracker(tracker)
            } label: {
                Label("填写备注 / 花销记录", systemImage: "square.and.pencil")
            }
        }
    }

    private func tileSubtitle(tracker: TrackerDefinition, summary: TrackerEngine.MonthSummary, todayTotal: Double) -> String {
        if let goal = tracker.dailyGoal, tracker.mode == .metric {
            return "\(Int(todayTotal.rounded()))/\(Int(goal.rounded())) \(tracker.unit ?? "")"
        }
        if tracker.enableCostField && summary.totalCost > 0 {
            return String(format: "本月 %.0f · ¥%.0f", summary.totalValue, summary.totalCost)
        }
        if tracker.mode == .check {
            let streak = TrackerEngine.currentStreak(for: tracker, today: store.todayKey, document: document)
            return streak > 0 ? "连续 \(streak) 天" : "本月 \(summary.activeDays) 天"
        }
        return todayTotal > 0
            ? "今日 \(TrackerEngine.formattedValue(todayTotal, for: tracker))"
            : "本月 \(TrackerEngine.formattedValue(summary.totalValue, for: tracker))"
    }

    private func actionSymbol(for tracker: TrackerDefinition, done: Bool, running: Bool) -> String {
        if tracker.mode == .timer { return running ? "waveform" : "play.fill" }
        return done ? "checkmark" : "plus"
    }

    private func triggerCardAction(_ tracker: TrackerDefinition) {
        switch tracker.mode {
        case .check:
            let done = store.toggleCheckTracker(tracker)
            showToast(done ? "\(tracker.name) 已打卡并入罐" : "已撤销今日打卡", symbol: tracker.iconName)
        case .counter:
            if tracker.enableCostField || !tracker.presetTags.isEmpty {
                sheet = .logTracker(tracker)
            } else {
                store.quickIncrementTracker(tracker)
                showToast("\(tracker.name) +1 新球已入罐", symbol: tracker.iconName)
            }
        case .timer:
            sheet = .timer(tracker.id)
        case .metric:
            store.quickIncrementTracker(tracker)
            let step = Int((tracker.stepValue ?? 1).rounded())
            showToast("\(tracker.name) +\(step)\(tracker.unit ?? "") · 新球已入罐", symbol: tracker.iconName)
        }
    }

    // MARK: - 情绪碎片（默认折叠最新 2 条）

    private var recentMoodsSection: some View {
        let monthMoments = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        let displayed = showAllMoodNotes ? Array(monthMoments.prefix(12)) : Array(monthMoments.prefix(2))
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("情绪碎片（本月 \(monthMoments.count)）")
                    .font(.subheadline.weight(.bold))
                Spacer()
                if monthMoments.count > 2 {
                    Button {
                        withAnimation(.snappy(duration: 0.24)) { showAllMoodNotes.toggle() }
                    } label: {
                        Text(showAllMoodNotes ? "收起 ▴" : "展开 ▾")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 9)
                            .frame(minHeight: 28)
                            .background(Palette.inset, in: Capsule())
                            .contentShape(Rectangle().inset(by: -8))
                    }
                    .buttonStyle(.plain)
                }
            }
            if monthMoments.isEmpty {
                Text("这个月还没有写下心情随手记，点上方「＋ 投心情」记录第一颗。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 6) {
                    ForEach(displayed) { moment in
                        HStack(alignment: .center, spacing: 10) {
                            MoodSmileyOrb(mood: moment.mood, size: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(moment.note.isEmpty ? moment.mood.label : moment.note)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                if !moment.tags.isEmpty {
                                    Text(moment.tags.map { "#\($0)" }.joined(separator: " "))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 4)
                            Text(String(moment.dateKey.suffix(5)))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Button(role: .destructive) {
                                store.deleteMoodMoment(id: moment.id)
                                showToast("已删除心情记录", symbol: "trash")
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle().inset(by: -5))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("删除心情记录")
                        }
                        .padding(.leading, 9)
                        .padding(.trailing, 4)
                        .padding(.vertical, 6)
                        .background(Palette.inset.opacity(0.84), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                }
            }
        }
        .cadenoGlassCard(cornerRadius: 20, padding: 13)
    }
}

private enum AccumulateSheet: Identifiable {
    case dropMood
    case templateLibrary
    case logTracker(TrackerDefinition)
    case timer(UUID?)

    var id: String {
        switch self {
        case .dropMood: return "dropMood"
        case .templateLibrary: return "templateLibrary"
        case let .logTracker(t): return "log-\(t.id.uuidString)"
        case let .timer(id): return "timer-\(id?.uuidString ?? "any")"
        }
    }
}
