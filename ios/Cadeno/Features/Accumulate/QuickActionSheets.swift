import SwiftUI

// MARK: - 投一颗心情球抽屉

struct QuickMoodSheet: View {
    var dateKey: String?
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var selectedMood: MoodLevel = .radiant
    @State private var note = ""
    @State private var selectedTags: Set<String> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 3D 质感大心情球预览
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(hexString: selectedMood.highlightHex),
                                        Color(hexString: selectedMood.colorHex),
                                        Color(hexString: selectedMood.colorHex).opacity(0.85),
                                    ],
                                    center: UnitPoint(x: 0.34, y: 0.28),
                                    startRadius: 6,
                                    endRadius: 56
                                )
                            )
                            .frame(width: 96, height: 96)
                            .shadow(color: Color(hexString: selectedMood.colorHex).opacity(0.42), radius: 18, y: 8)
                            .overlay(
                                Circle()
                                    .strokeBorder(.white.opacity(0.45), lineWidth: 1.5)
                            )
                            .overlay(alignment: .topLeading) {
                                Ellipse()
                                    .fill(.white.opacity(0.42))
                                    .frame(width: 28, height: 15)
                                    .rotationEffect(.degrees(-28))
                                    .offset(x: 18, y: 15)
                            }
                        Image(systemName: selectedMood.symbol)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.14), radius: 3, y: 2)
                    }
                    .padding(.top, 8)
                    .animation(.spring(response: 0.35, dampingFraction: 0.72), value: selectedMood)
                    .accessibilityHidden(true)

                    Text(selectedMood.label)
                        .font(.title3.weight(.bold))

                    // 5 档情绪球选择器
                    HStack(spacing: 10) {
                        ForEach(MoodLevel.allCases) { level in
                            let active = selectedMood == level
                            Button {
                                withAnimation(.snappy(duration: 0.25)) { selectedMood = level }
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        Circle()
                                            .fill(Color(hexString: level.colorHex).opacity(active ? 1 : 0.22))
                                            .frame(width: 46, height: 46)
                                        Image(systemName: level.symbol)
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(active ? .white : Color(hexString: level.colorHex))
                                    }
                                    .overlay {
                                        if active {
                                            Circle()
                                                .strokeBorder(Color(hexString: level.colorHex), lineWidth: 2)
                                                .padding(-3)
                                        }
                                    }
                                    Text(level.shortLabel)
                                        .font(.caption2.weight(active ? .bold : .medium))
                                        .foregroundStyle(active ? .primary : .secondary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(level.label)
                        }
                    }

                    // 快捷情绪标签
                    VStack(alignment: .leading, spacing: 10) {
                        Text("顺手贴个标签")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], spacing: 8) {
                            ForEach(MoodLevel.presetTags, id: \.self) { tag in
                                let picked = selectedTags.contains(tag)
                                Button {
                                    if picked { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
                                } label: {
                                    Text(tag)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(picked ? .white : .primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            picked ? Color(hexString: selectedMood.colorHex) : Palette.card,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 一句话随手记
                    VStack(alignment: .leading, spacing: 8) {
                        Text("今天发生了什么小事？（可选）")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("记录这一刻的心情或小确幸…", text: $note, axis: .vertical)
                            .lineLimit(2...5)
                            .padding(12)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Button {
                        let moment = MoodMoment(
                            dateKey: dateKey ?? store.todayKey,
                            mood: selectedMood,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                            tags: selectedTags.sorted()
                        )
                        store.addMoodMoment(moment)
                        showToast("已投入一颗「\(selectedMood.shortLabel)」心情球", symbol: selectedMood.symbol)
                        dismiss()
                    } label: {
                        Label("投入玻璃球罐", systemImage: "sparkles")
                    }
                    .buttonStyle(ProminentButton(tint: Color(hexString: selectedMood.colorHex)))
                }
                .padding(20)
            }
            .background(Palette.canvas)
            .navigationTitle("投一颗心情球")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 快捷计数 / 轻花销录入抽屉（如喝奶茶 +1：霸王茶姬 / 三分糖 / ¥22）

struct QuickLogTrackerSheet: View {
    let tracker: TrackerDefinition
    var dateKey: String?

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var valueText: String
    @State private var costText = ""
    @State private var selectedTags: Set<String> = []
    @State private var customTag = ""
    @State private var note = ""

    init(tracker: TrackerDefinition, dateKey: String? = nil) {
        self.tracker = tracker
        self.dateKey = dateKey
        let defaultStep = tracker.mode == .timer ? (tracker.stepValue ?? 30) : (tracker.stepValue ?? 1)
        let formatted = abs(defaultStep.rounded() - defaultStep) < 0.01
            ? "\(Int(defaultStep.rounded()))"
            : String(format: "%.1f", defaultStep)
        _valueText = State(initialValue: formatted)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: tracker.iconName)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color(hexString: tracker.colorHex), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tracker.name).font(.headline)
                            Text(tracker.mode.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                if tracker.mode != .check {
                    Section(tracker.mode == .timer ? "手动补录时长（分钟）" : "本次数量") {
                        HStack {
                            TextField("数值", text: $valueText)
                                .keyboardType(.decimalPad)
                            if let unit = tracker.unit, !unit.isEmpty {
                                Text(unit).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                if tracker.enableCostField {
                    Section("本次花销（可选）") {
                        HStack {
                            Text("¥").foregroundStyle(.secondary)
                            TextField("例如 22", text: $costText)
                                .keyboardType(.decimalPad)
                        }
                    }
                }

                if !tracker.presetTags.isEmpty {
                    Section("快捷标签") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
                            ForEach(tracker.presetTags, id: \.self) { tag in
                                let picked = selectedTags.contains(tag)
                                Button {
                                    if picked { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
                                } label: {
                                    Text(tag)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(picked ? .white : .primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(
                                            picked ? Color(hexString: tracker.colorHex) : Palette.card,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("备注与补充标签") {
                    TextField("自定义标签（可选）", text: $customTag)
                    TextField("备注（可选）", text: $note, axis: .vertical)
                        .lineLimit(1...3)
                }
            }
            .pageBackground()
            .navigationTitle("记录 · \(tracker.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func save() {
        let day = dateKey ?? store.todayKey
        let rawVal = Double(valueText) ?? (tracker.stepValue ?? 1)
        let storedValue: Double
        var start: Date?
        var end: Date?
        if tracker.mode == .timer {
            let secs = max(60, rawVal * 60)
            storedValue = secs
            let now = Date()
            end = now
            start = now.addingTimeInterval(-secs)
        } else if tracker.mode == .check {
            storedValue = 1
        } else {
            storedValue = max(0.1, rawVal)
        }

        var tags = Array(selectedTags)
        let extra = customTag.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty { tags.append(extra) }

        let cost = Double(costText.trimmingCharacters(in: .whitespacesAndNewlines))
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let log = TrackerLog(
            trackerId: tracker.id,
            dateKey: day,
            timestamp: Date(),
            startTime: start,
            endTime: end,
            value: storedValue,
            costAmount: cost,
            tags: tags,
            note: trimmedNote.isEmpty ? nil : trimmedNote
        )
        store.addTrackerLog(log)
        showToast("已记录 \(tracker.name)", symbol: tracker.iconName)
        dismiss()
    }
}

// MARK: - 快捷追踪选择抽屉（从全局胶囊点击「追踪」进入）

struct QuickTrackerPickerSheet: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss
    @State private var detailTracker: TrackerDefinition?

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.document.activeTrackers) { tracker in
                    let todayTotal = TrackerEngine.dayTotal(for: tracker, on: store.todayKey, in: store.document.trackerLogs)
                    HStack(spacing: 12) {
                        Image(systemName: tracker.iconName)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Color(hexString: tracker.colorHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tracker.name).font(.subheadline.weight(.semibold))
                            Text(todayTotal > 0 ? "今日 \(TrackerEngine.formattedValue(todayTotal, for: tracker))" : "今日尚未记录")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if tracker.mode == .check {
                            let done = todayTotal > 0
                            Button(done ? "已打卡" : "打卡") {
                                let nowDone = store.toggleCheckTracker(tracker)
                                showToast(nowDone ? "\(tracker.name) 已打卡" : "已撤销今日打卡", symbol: tracker.iconName)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(hexString: tracker.colorHex))
                            .controlSize(.small)
                        } else if tracker.mode == .timer {
                            Button("记一笔") { detailTracker = tracker }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        } else {
                            Button {
                                detailTracker = tracker
                            } label: {
                                Text(tracker.enableCostField ? "记一笔" : "+\(Int((tracker.stepValue ?? 1).rounded()))")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(hexString: tracker.colorHex))
                            .controlSize(.small)
                        }
                    }
                }
            }
            .navigationTitle("快捷追踪")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(item: $detailTracker) { tracker in
                QuickLogTrackerSheet(tracker: tracker)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 专注 / 健身实时计时面板（支持正计时 / 倒计时 / 番茄钟，结束自动写入 24h 表盘）

struct LiveTimerSheet: View {
    var preferredTrackerId: UUID?
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTrackerId: UUID?
    @State private var style: TimerStyle = .stopwatch
    @State private var targetMinutes: Int = 25
    @State private var selectedTags: Set<String> = []
    @State private var note = ""

    private var timerTrackers: [TrackerDefinition] {
        let timers = store.document.activeTrackers.filter { $0.mode == .timer }
        return timers.isEmpty ? store.document.activeTrackers : timers
    }

    private var currentTracker: TrackerDefinition? {
        if let active = store.document.activeTimer, let t = store.document.tracker(active.trackerId) {
            return t
        }
        if let selectedTrackerId, let t = store.document.tracker(selectedTrackerId) {
            return t
        }
        if let preferredTrackerId, let t = store.document.tracker(preferredTrackerId) {
            return t
        }
        return timerTrackers.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    if let session = store.document.activeTimer,
                       let tracker = store.document.tracker(session.trackerId) {
                        activeTimerBody(session: session, tracker: tracker)
                    } else {
                        idleTimerSetupBody
                    }
                }
                .padding(20)
            }
            .background(Palette.canvas)
            .navigationTitle("实时计时")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("收起") { dismiss() }
                }
            }
            .onAppear {
                if selectedTrackerId == nil {
                    selectedTrackerId = preferredTrackerId ?? timerTrackers.first?.id
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func activeTimerBody(session: ActiveTimerSession, tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        return TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let elapsed = session.elapsed(at: ctx.date)
            let displaySeconds = session.remaining(at: ctx.date) ?? elapsed
            let progress: Double = {
                if let target = session.targetSeconds, target > 0 {
                    return min(1, elapsed / target)
                }
                return (elapsed.truncatingRemainder(dividingBy: 3600)) / 3600
            }()

            VStack(spacing: 22) {
                HStack(spacing: 8) {
                    Image(systemName: tracker.iconName)
                        .foregroundStyle(tint)
                    Text(tracker.name).font(.headline)
                    Text("· \(session.style.label)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // 圆形计时表盘
                ZStack {
                    Circle()
                        .stroke(tint.opacity(0.14), lineWidth: 16)
                    Circle()
                        .trim(from: 0, to: max(0.02, progress))
                        .stroke(tint, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.4), value: progress)

                    VStack(spacing: 6) {
                        Text(TrackerEngine.formattedClock(seconds: displaySeconds))
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(session.isPaused ? "已暂停" : (session.targetSeconds != nil ? "剩余时间" : "正在专注"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 230, height: 230)
                .padding(.vertical, 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(tracker.name) 计时 \(TrackerEngine.formattedClock(seconds: displaySeconds))")

                if !tracker.presetTags.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], spacing: 8) {
                        ForEach(tracker.presetTags, id: \.self) { tag in
                            let picked = selectedTags.contains(tag)
                            Button {
                                if picked { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(picked ? .white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(picked ? tint : Palette.card, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        store.togglePauseActiveTimer()
                    } label: {
                        Label(session.isPaused ? "继续" : "暂停", systemImage: session.isPaused ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButton(tint: tint))

                    Button {
                        let log = store.finishActiveTimer(tags: Array(selectedTags), note: note.isEmpty ? nil : note)
                        if let log {
                            showToast("已记录 \(tracker.name) \(TrackerEngine.formattedDuration(seconds: log.value))，已同步至 24h 表盘",
                                      symbol: "checkmark.circle.fill")
                        }
                        dismiss()
                    } label: {
                        Label("结束并记录", systemImage: "checkmark")
                    }
                    .buttonStyle(ProminentButton(tint: tint))
                }

                Button("放弃本次计时", role: .destructive) {
                    store.discardActiveTimer()
                    showToast("已取消计时", symbol: "xmark.circle")
                }
                .font(.footnote)
            }
        }
    }

    private var idleTimerSetupBody: some View {
        let tint = Color(hexString: currentTracker?.colorHex ?? "#5856D6")
        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text("选择计时项目")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                    ForEach(timerTrackers) { tracker in
                        let picked = currentTracker?.id == tracker.id
                        Button {
                            selectedTrackerId = tracker.id
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: tracker.iconName)
                                    .foregroundStyle(picked ? .white : Color(hexString: tracker.colorHex))
                                Text(tracker.name)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(picked ? .white : .primary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(
                                picked ? Color(hexString: tracker.colorHex) : Palette.card,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("计时模式")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Picker("计时模式", selection: $style) {
                    ForEach(TimerStyle.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: style) { _, newStyle in
                    if newStyle == .pomodoro { targetMinutes = 25 }
                    else if newStyle == .countdown { targetMinutes = 45 }
                }
            }

            if style != .stopwatch {
                VStack(alignment: .leading, spacing: 8) {
                    Text("目标时长：\(targetMinutes) 分钟")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 8) {
                        ForEach([15, 25, 45, 60, 90], id: \.self) { mins in
                            Button("\(mins)m") { targetMinutes = mins }
                                .buttonStyle(SecondaryButton(tint: targetMinutes == mins ? tint : Palette.gray))
                        }
                    }
                }
            }

            TextField("本次专注目标（可选）", text: $note)
                .padding(12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text("结束后会自动写入带起止时间的流水，同步点亮今日 24h 节律表盘与全屏月历微图标。")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                guard let tracker = currentTracker else { return }
                let target: TimeInterval? = style == .stopwatch ? nil : TimeInterval(targetMinutes * 60)
                store.startTimer(for: tracker.id, style: style, targetSeconds: target, note: note.isEmpty ? nil : note)
                showToast("开始计时：\(tracker.name)", symbol: "timer")
            } label: {
                Label("立即开始计时", systemImage: "play.fill")
            }
            .buttonStyle(ProminentButton(tint: tint))
            .disabled(currentTracker == nil)
        }
    }
}
