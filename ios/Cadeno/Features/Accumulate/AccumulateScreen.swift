import SwiftUI

/// Tab 3 · 积攒：
/// 上半区为苹果纯原生液态玻璃大球罐（支持「全部合并大罐」与「心情笑脸 / 全部习惯 / 任一单个习惯」自由分合，
/// 球径随球数动态缩放）并可一键切换「同心圆习惯环」；下半区为两列万能追踪器快捷卡片与情绪随手记。
struct AccumulateScreen: View {
    var onOpenSettings: () -> Void = {}

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast

    @State private var heroMode: HeroMode = .glassJar
    @State private var jarScope: JarFilterScope = .combined
    @State private var jarPeriod: JarPeriod = .month
    @State private var sheet: AccumulateSheet?

    enum HeroMode: String, CaseIterable, Identifiable {
        case glassJar = "玻璃球罐"
        case habitRings = "习惯环"
        var id: String { rawValue }
    }

    private var document: ScheduleDocument { store.document }

    private var periodDisplayLabel: String {
        switch jarPeriod {
        case .month: store.focusedMonthLabel
        case .year: "\(store.focusedYear) 年"
        case .all: "全部累计"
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
                VStack(spacing: 16) {
                    // 顶部时间维度与「玻璃球罐 / 习惯环」切换
                    headerControls

                    // 主视觉区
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

                    // 下半区：两列万能追踪器快捷卡片网格
                    if document.enabledModules.trackers {
                        trackerGridSection
                    }

                    // 当月情绪随手记精选（配套矢量笑脸球）
                    if document.enabledModules.moodJar {
                        recentMoodsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 108)
            }
            .background(Palette.canvas)
            .navigationTitle("积攒")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sheet = .templateLibrary } label: {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityLabel("添加追踪器或浏览模版库")
                }
            }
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

    // MARK: - 顶部时间控制与视觉切换

    private var headerControls: some View {
        VStack(spacing: 10) {
            Picker("视觉视图", selection: $heroMode.animation(.snappy(duration: 0.28))) {
                ForEach(HeroMode.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                if heroMode == .habitRings || jarPeriod == .month {
                    HStack(spacing: 6) {
                        Button {
                            withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: -1) }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.primary)
                                .frame(width: 34, height: 34)
                                .glassCircle(interactive: true)
                                .contentShape(Rectangle().inset(by: -5))
                        }
                        .buttonStyle(PressableIcon())
                        .accessibilityLabel("上个月")

                        Text(store.focusedMonthLabel)
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .contentTransition(.numericText(value: Double(store.focusedIndex)))

                        Button {
                            withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: 1) }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.primary)
                                .frame(width: 34, height: 34)
                                .glassCircle(interactive: true)
                                .contentShape(Rectangle().inset(by: -5))
                        }
                        .buttonStyle(PressableIcon())
                        .accessibilityLabel("下个月")
                    }
                } else {
                    Text(periodDisplayLabel)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .padding(.leading, 2)
                }

                Spacer(minLength: 4)

                if heroMode == .glassJar {
                    Picker("周期范围", selection: $jarPeriod.animation(.snappy(duration: 0.24))) {
                        ForEach(JarPeriod.allCases) { period in
                            Text(period.rawValue).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 152)
                }
            }
        }
    }

    // MARK: - 合并 / 拆分玻璃球罐主区

    private var unifiedJarSection: some View {
        let scope = effectiveScope
        let jarData = CadenoJarBuilder.build(
            document: document,
            scope: scope,
            period: jarPeriod,
            focusedMonthKey: store.focusedMonthKey,
            focusedYear: store.focusedYear
        )

        return VStack(spacing: 12) {
            // 合并 / 分开胶囊切换条：全部合并 · 心情笑脸 · 全部习惯 · 各个独立习惯罐
            jarScopeStrip(activeScope: scope)

            // 全宽透明苹果原生液态玻璃球罐（无灰卡背景，直出纯白/纯黑画布）
            PhysicsGlassJarView(
                jar: jarData,
                periodLabel: periodDisplayLabel,
                scopeTitle: scopeTitle(for: scope),
                emptyHint: scopeEmptyHint(for: scope),
                accentColor: scopeAccent(for: scope),
                actionLabel: scopeActionLabel(for: scope),
                onAction: { triggerJarPrimaryAction(for: scope) }
            )
        }
    }

    private func jarScopeStrip(activeScope: JarFilterScope) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassGroup(spacing: 8) {
                HStack(spacing: 8) {
                    if document.enabledModules.moodJar && document.enabledModules.trackers {
                        scopeChip(
                            title: "全部合并",
                            symbol: "sparkles",
                            tint: Palette.brandViolet,
                            selected: activeScope == .combined
                        ) {
                            jarScope = .combined
                        }
                    }

                    if document.enabledModules.moodJar {
                        scopeChip(
                            title: "心情笑脸",
                            symbol: "face.smiling.inverse",
                            tint: Palette.orange,
                            selected: activeScope == .moodOnly
                        ) {
                            jarScope = .moodOnly
                        }
                    }

                    if document.enabledModules.trackers {
                        scopeChip(
                            title: "全部习惯",
                            symbol: "bolt.fill",
                            tint: Palette.brandGreen,
                            selected: activeScope == .habitsOnly
                        ) {
                            jarScope = .habitsOnly
                        }

                        ForEach(document.activeTrackers) { tracker in
                            scopeChip(
                                title: tracker.name,
                                symbol: tracker.iconName,
                                tint: Color(hexString: tracker.colorHex),
                                selected: activeScope == .tracker(tracker.id)
                            ) {
                                jarScope = .tracker(tracker.id)
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func scopeChip(title: String, symbol: String, tint: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.24)) { action() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.caption2.weight(.bold))
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(selected ? .white : .primary)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(selected ? AnyShapeStyle(tint) : AnyShapeStyle(Palette.card), in: Capsule())
            .contentShape(Rectangle().inset(by: -4))
        }
        .buttonStyle(PressableIcon())
        .accessibilityLabel("\(title)玻璃罐")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func scopeTitle(for scope: JarFilterScope) -> String {
        switch scope {
        case .combined: return "综合玻璃罐"
        case .moodOnly: return "心情笑脸罐"
        case .habitsOnly: return "习惯总罐"
        case let .tracker(id):
            if let t = document.tracker(id) { return "\(t.name)罐" }
            return "主题罐"
        }
    }

    private func scopeEmptyHint(for scope: JarFilterScope) -> String {
        switch scope {
        case .combined: return "投一颗心情笑脸球或完成一次习惯打卡，\n看它们落进你的透明玻璃罐"
        case .moodOnly: return "投下这个阶段的第一颗笑脸心情球，\n记录此刻情绪色彩"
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
        case .combined, .moodOnly: "投笑脸"
        case .habitsOnly: "记习惯"
        case .tracker: "记一笔"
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

    // MARK: - 下半区：两列自定义追踪器快捷卡片网格

    private var trackerGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("快捷积攒").font(.headline)
                Spacer()
                Button {
                    sheet = .templateLibrary
                } label: {
                    Label("模版库", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.brandBlue)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 32)
                        .background(Palette.brandBlue.opacity(0.12), in: Capsule())
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(document.activeTrackers) { tracker in
                    trackerCard(tracker)
                }
            }
        }
    }

    private func trackerCard(_ tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        let summary = TrackerEngine.monthSummary(for: tracker, monthKey: store.focusedMonthKey, in: document.trackerLogs)
        let todayTotal = TrackerEngine.dayTotal(for: tracker, on: store.todayKey, in: document.trackerLogs)
        let todayDone = TrackerEngine.isCompleted(for: tracker, on: store.todayKey, in: document.trackerLogs)
        let isRunning = document.activeTimer?.trackerId == tracker.id

        return VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                TrackerDetailView(trackerID: tracker.id)
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TrackerOrbView(colorHex: tracker.colorHex, symbol: tracker.iconName, size: 34)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }

                    Text(tracker.name)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(TrackerEngine.formattedValue(summary.totalValue, for: tracker))
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(tint)
                            .lineLimit(1)
                        Text(cardFootnote(tracker: tracker, summary: summary, todayTotal: todayTotal))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // 底部一键操作按钮（40pt 高度 + 宽松热区，舒适防误触）
            Button {
                triggerCardAction(tracker)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: actionSymbol(for: tracker, done: todayDone, running: isRunning))
                        .font(.caption.weight(.bold))
                    Text(actionTitle(for: tracker, done: todayDone, running: isRunning))
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(todayDone && tracker.mode == .check ? .white : tint)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    (todayDone && tracker.mode == .check) ? tint : tint.opacity(0.14),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(tracker.name) \(actionTitle(for: tracker, done: todayDone, running: isRunning))")
        }
        .padding(13)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func cardFootnote(tracker: TrackerDefinition, summary: TrackerEngine.MonthSummary, todayTotal: Double) -> String {
        if tracker.enableCostField && summary.totalCost > 0 {
            return String(format: "本月 ¥%.0f · 今日 %.0f", summary.totalCost, todayTotal)
        }
        if let goal = tracker.dailyGoal, tracker.mode == .metric {
            return "今日 \(Int(todayTotal.rounded()))/\(Int(goal.rounded()))\(tracker.unit ?? "")"
        }
        if tracker.mode == .check {
            let streak = TrackerEngine.currentStreak(for: tracker, today: store.todayKey, document: document)
            return streak > 0 ? "连续 \(streak) 天" : "本月 \(summary.activeDays) 天"
        }
        return todayTotal > 0 ? "今日 \(TrackerEngine.formattedValue(todayTotal, for: tracker))" : "本月活跃 \(summary.activeDays) 天"
    }

    private func actionSymbol(for tracker: TrackerDefinition, done: Bool, running: Bool) -> String {
        switch tracker.mode {
        case .check: done ? "checkmark" : "circle"
        case .counter: "plus"
        case .timer: running ? "waveform" : "play.fill"
        case .metric: "plus"
        }
    }

    private func actionTitle(for tracker: TrackerDefinition, done: Bool, running: Bool) -> String {
        switch tracker.mode {
        case .check: done ? "今日已打卡" : "一键打卡"
        case .counter: tracker.enableCostField ? "记 +1" : "+1"
        case .timer: running ? "计时中…" : "开始计时"
        case .metric: "+\(Int((tracker.stepValue ?? 1).rounded()))\(tracker.unit ?? "")"
        }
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
                showToast("\(tracker.name) +1 已入罐", symbol: tracker.iconName)
            }
        case .timer:
            sheet = .timer(tracker.id)
        case .metric:
            store.quickIncrementTracker(tracker)
            let step = Int((tracker.stepValue ?? 1).rounded())
            showToast("\(tracker.name) +\(step)\(tracker.unit ?? "")", symbol: tracker.iconName)
        }
    }

    // MARK: - 本月情绪随手记列表

    private var recentMoodsSection: some View {
        let monthMoments = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("本月情绪随手记").font(.headline)
                Spacer()
                Button { sheet = .dropMood } label: {
                    Label("记一刻", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.orange)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 32)
                        .background(Palette.orange.opacity(0.12), in: Capsule())
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
            }
            if monthMoments.isEmpty {
                Text("这个月还没有写下心情随手记。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(monthMoments.prefix(8)) { moment in
                    HStack(alignment: .center, spacing: 10) {
                        MoodSmileyOrb(mood: moment.mood, size: 32)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(moment.mood.label).font(.subheadline.weight(.semibold))
                                Text(moment.dateKey)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            if !moment.note.isEmpty {
                                Text(moment.note)
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                            }
                            if !moment.tags.isEmpty {
                                Text(moment.tags.map { "#\($0)" }.joined(separator: " "))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button(role: .destructive) {
                            store.deleteMoodMoment(id: moment.id)
                            showToast("已删除心情记录", symbol: "trash")
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("删除心情记录")
                    }
                    .padding(.leading, 10)
                    .padding(.trailing, 2)
                    .padding(.vertical, 6)
                    .background(Palette.inset, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .card(cornerRadius: 22, padding: 14)
    }
}

private enum AccumulateSheet: Identifiable {
    case dropMood
    case templateLibrary
    case logTracker(TrackerDefinition)
    case timer(UUID?)

    var id: String {
        switch self {
        case .dropMood: "dropMood"
        case .templateLibrary: "templateLibrary"
        case let .logTracker(t): "log-\(t.id.uuidString)"
        case let .timer(id): "timer-\(id?.uuidString ?? "any")"
        }
    }
}
