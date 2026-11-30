import SwiftUI

/// Tab 3 · 积攒：上视觉容器（心情物理玻璃球罐 / 同心圆月度习惯环 / 主题玻璃罐）+ 下两列万能追踪器快捷卡片网格。
struct AccumulateScreen: View {
    let onOpenSettings: () -> Void

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast

    @State private var heroTab: HeroVisual = .moodJar
    @State private var selectedJarTrackerID: UUID?
    @State private var sheet: AccumulateSheet?

    enum HeroVisual: String, CaseIterable, Identifiable {
        case moodJar = "心情罐"
        case habitRings = "习惯环"
        case themeJar = "主题罐"
        var id: String { rawValue }
    }

    private var document: ScheduleDocument { store.document }
    private var jarTrackers: [TrackerDefinition] {
        let tagged = document.activeTrackers.filter(\.showAsGlassJar)
        return tagged.isEmpty ? document.activeTrackers.filter { $0.mode == .counter || $0.mode == .timer } : tagged
    }

    private var activeThemeJarTracker: TrackerDefinition? {
        if let id = selectedJarTrackerID, let t = jarTrackers.first(where: { $0.id == id }) { return t }
        return jarTrackers.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 月份切换与主视觉模式切换
                    headerControls

                    // 上半区：可切换的主视觉容器（物理心情罐 / 同心圆习惯环 / 主题玻璃罐）
                    heroVisualSection

                    // 下半区：两列万能追踪器快捷卡片网格
                    if document.enabledModules.trackers {
                        trackerGridSection
                    }

                    // 当月心情随手记精选
                    if document.enabledModules.moodJar {
                        recentMoodsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 96)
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
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenSettings) {
                        Image(systemName: "gearshape")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityLabel("设置与模块商店")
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

    // MARK: - 顶部月份与视觉切换条

    private var headerControls: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: -1) }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.footnote.weight(.bold))
                        .frame(width: 32, height: 32)
                        .background(Palette.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("上个月")

                Spacer()
                Text(store.focusedMonthLabel)
                    .font(.headline.monospacedDigit())
                    .contentTransition(.numericText(value: Double(store.focusedIndex)))
                Spacer()

                Button {
                    withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: 1) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .frame(width: 32, height: 32)
                        .background(Palette.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("下个月")
            }

            Picker("视觉视图", selection: $heroTab.animation(.snappy(duration: 0.28))) {
                ForEach(HeroVisual.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - 上半区：物理玻璃罐与同心圆习惯环

    @ViewBuilder
    private var heroVisualSection: some View {
        switch heroTab {
        case .moodJar:
            let monthMoments = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
            let marbles = monthMoments.map { moment in
                JarMarble(id: moment.id.uuidString,
                          colorHex: moment.mood.colorHex,
                          highlightHex: moment.mood.highlightHex,
                          symbol: moment.mood.symbol,
                          label: moment.mood.shortLabel)
            }
            PhysicsGlassJarView(
                title: "心情玻璃球罐",
                subtitle: monthMoments.isEmpty
                    ? "本月还没有投入心情球"
                    : "本月已积攒 \(monthMoments.count) 颗心情球 · 轻点轻晃罐身",
                marbles: marbles,
                emptyHint: "投下这个月的第一颗心情球，\n看它在玻璃罐里自由碰撞吧",
                accentColor: Palette.orange,
                actionLabel: "投一颗球",
                onAction: { sheet = .dropMood }
            )

        case .habitRings:
            let tracks = TrackerEngine.habitRings(year: store.focusedYear, month: store.focusedMonth, document: document)
            ConcentricHabitRingsView(
                year: store.focusedYear,
                month: store.focusedMonth,
                tracks: tracks,
                todayKey: store.todayKey,
                onManage: { sheet = .templateLibrary }
            )

        case .themeJar:
            VStack(spacing: 10) {
                if !jarTrackers.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(jarTrackers) { tracker in
                                let active = activeThemeJarTracker?.id == tracker.id
                                let tint = Color(hexString: tracker.colorHex)
                                Button {
                                    withAnimation(.snappy(duration: 0.22)) { selectedJarTrackerID = tracker.id }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: tracker.iconName).font(.caption2.weight(.bold))
                                        Text("\(tracker.name)罐").font(.caption.weight(.semibold))
                                    }
                                    .foregroundStyle(active ? .white : .primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(active ? tint : Palette.card, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if let tracker = activeThemeJarTracker {
                    let yearLogs = TrackerEngine.logs(for: tracker.id, inYear: store.focusedYear, in: document.trackerLogs)
                    let totalCost = yearLogs.compactMap(\.costAmount).reduce(0, +)
                    let marbles = yearLogs.map { log in
                        JarMarble(id: log.id.uuidString,
                                  colorHex: tracker.colorHex,
                                  highlightHex: ColorMath.at(tracker.colorHex, lightness: 0.88),
                                  symbol: tracker.iconName,
                                  label: tracker.name)
                    }
                    let costNote = totalCost > 0 ? String(format: " · 累计 ¥%.0f", totalCost) : ""
                    PhysicsGlassJarView(
                        title: "\(store.focusedYear) 年度\(tracker.name)罐",
                        subtitle: "今年已积攒 \(yearLogs.count) 次\(costNote)",
                        marbles: marbles,
                        emptyHint: "每一次「\(tracker.name)」都会化作一颗彩球\n落进专属玻璃罐",
                        accentColor: Color(hexString: tracker.colorHex),
                        actionLabel: "记一笔",
                        onAction: {
                            if tracker.mode == .timer {
                                sheet = .timer(tracker.id)
                            } else {
                                sheet = .logTracker(tracker)
                            }
                        }
                    )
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
                        .foregroundStyle(Palette.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.blue.opacity(0.12), in: Capsule())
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
                        Image(systemName: tracker.iconName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(tint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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

            // 底部一键操作按钮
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
                .frame(height: 34)
                .background(
                    (todayDone && tracker.mode == .check) ? tint : tint.opacity(0.14),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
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
            showToast(done ? "\(tracker.name) 已打卡" : "已撤销今日打卡", symbol: tracker.iconName)
        case .counter:
            if tracker.enableCostField || !tracker.presetTags.isEmpty {
                sheet = .logTracker(tracker)
            } else {
                store.quickIncrementTracker(tracker)
                showToast("\(tracker.name) +1", symbol: tracker.iconName)
            }
        case .timer:
            sheet = .timer(tracker.id)
        case .metric:
            store.quickIncrementTracker(tracker)
            let step = Int((tracker.stepValue ?? 1).rounded())
            showToast("\(tracker.name) +\(step)\(tracker.unit ?? "")", symbol: tracker.iconName)
        }
    }

    // MARK: - 本月心情随手记列表

    private var recentMoodsSection: some View {
        let monthMoments = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("本月情绪随手记").font(.headline)
                Spacer()
                Button { sheet = .dropMood } label: {
                    Text("+ 记一刻")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.orange)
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
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(Color(hexString: moment.mood.colorHex))
                            .frame(width: 28, height: 28)
                            .overlay {
                                Image(systemName: moment.mood.symbol)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                            }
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
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .frame(width: 28, height: 28)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("删除心情记录")
                    }
                    .padding(10)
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
