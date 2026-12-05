import SwiftUI

// MARK: - 单个追踪器专属详情页（热力图 / 消费与标签统计 / 历史流水）

struct TrackerDetailView: View {
    let trackerID: UUID

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var isLogging = false
    @State private var isTimerOpen = false

    private var tracker: TrackerDefinition? { store.document.tracker(trackerID) }

    var body: some View {
        Group {
            if let tracker {
                content(for: tracker)
            } else {
                ContentUnavailableView("追踪器已删除", systemImage: "tray")
            }
        }
        .background(Palette.canvas)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(for tracker: TrackerDefinition) -> some View {
        let tint = Color(hexString: tracker.colorHex)
        let monthKey = store.focusedMonthKey
        let summary = TrackerEngine.monthSummary(for: tracker, monthKey: monthKey, in: store.document.trackerLogs)
        let streak = TrackerEngine.currentStreak(for: tracker, today: store.todayKey, document: store.document)
        let logs = store.document.trackerLogs.filter { $0.trackerId == tracker.id }

        return ScrollView {
            VStack(spacing: 14) {
                // 顶部概览与快捷动作
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: tracker.iconName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(tint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tracker.name).font(.title3.weight(.bold))
                            Text("\(tracker.mode.label) · \(store.focusedMonthLabel)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if tracker.mode == .timer {
                            Button("开计时") { isTimerOpen = true }
                                .buttonStyle(SecondaryButton(tint: tint))
                        }
                        Button("记一笔") { isLogging = true }
                            .buttonStyle(SecondaryButton(tint: tint))
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        MetricTile(label: "本月累计",
                                   value: TrackerEngine.formattedValue(summary.totalValue, for: tracker),
                                   detail: "共 \(summary.totalCount) 次记录",
                                   tint: tint, symbol: tracker.iconName)
                        MetricTile(label: "当前连击",
                                   value: "\(streak) 天",
                                   detail: "本月活跃 \(summary.activeDays) 天",
                                   tint: Palette.orange, symbol: "flame.fill")
                        if tracker.enableCostField {
                            MetricTile(label: "本月花销",
                                       value: String(format: "¥%.0f", summary.totalCost),
                                       detail: summary.totalCount > 0 ? String(format: "均价 ¥%.1f", summary.totalCost / Double(summary.totalCount)) : "暂无金额",
                                       tint: Palette.pink, symbol: "yensign.circle.fill")
                        }
                    }
                }
                .card(cornerRadius: 22, padding: 16)

                // 近 16 周专属热力图
                trackerHeatmapCard(tracker: tracker, tint: tint)

                // 高频标签排行
                if !summary.topTags.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("高频标签排行").font(.headline)
                        let maxCount = max(1, summary.topTags.first?.count ?? 1)
                        ForEach(Array(summary.topTags.prefix(6).enumerated()), id: \.offset) { _, item in
                            HStack(spacing: 10) {
                                Text(item.tag)
                                    .font(.subheadline.weight(.medium))
                                    .frame(width: 84, alignment: .leading)
                                    .lineLimit(1)
                                GeometryReader { geo in
                                    Capsule()
                                        .fill(tint.opacity(0.16))
                                        .overlay(alignment: .leading) {
                                            Capsule()
                                                .fill(tint)
                                                .frame(width: max(12, geo.size.width * CGFloat(item.count) / CGFloat(maxCount)))
                                        }
                                }
                                .frame(height: 10)
                                Text("\(item.count)次")
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 36, alignment: .trailing)
                            }
                        }
                    }
                    .card(cornerRadius: 22, padding: 16)
                }

                // 历史流水明细
                VStack(alignment: .leading, spacing: 10) {
                    Text("历史记录（\(logs.count)）").font(.headline)
                    if logs.isEmpty {
                        Text("还没有记录，点右上角「记一笔」开始累计。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(logs.prefix(40)) { log in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(log.dateKey)
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(.secondary)
                                        Text(TrackerEngine.formattedValue(log.value, for: tracker))
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                        if let cost = log.costAmount, cost > 0 {
                                            Text(String(format: "¥%.0f", cost))
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(Palette.orange)
                                        }
                                    }
                                    if !log.tags.isEmpty || (log.note != nil && !(log.note?.isEmpty ?? true)) {
                                        Text(([log.tags.joined(separator: " · "), log.note ?? ""].filter { !$0.isEmpty }).joined(separator: " — "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    store.deleteTrackerLog(id: log.id)
                                    showToast("已删除这条记录", symbol: "trash")
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 44, height: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("删除这条记录")
                            }
                            .padding(10)
                            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                .card(cornerRadius: 22, padding: 16)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 96)
        }
        .navigationTitle(tracker.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("编辑") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            TrackerEditorSheet(existing: tracker)
        }
        .sheet(isPresented: $isLogging) {
            QuickLogTrackerSheet(tracker: tracker)
        }
        .sheet(isPresented: $isTimerOpen) {
            LiveTimerSheet(preferredTrackerId: tracker.id)
        }
    }

    private func trackerHeatmapCard(tracker: TrackerDefinition, tint: Color) -> some View {
        let weeks = 16
        let endNum = DayNumber.of(store.todayKey) ?? 0
        let weekday = ScheduleCalendar.weekdayIndex(store.todayKey)
        let gridEnd = endNum + (6 - weekday)
        let gridStart = gridEnd - weeks * 7 + 1
        let logsByDay = Dictionary(grouping: store.document.trackerLogs.filter { $0.trackerId == tracker.id }, by: \.dateKey)

        return VStack(alignment: .leading, spacing: 10) {
            Text("近 \(weeks) 周活跃热力").font(.headline)
            Canvas { context, size in
                let gap: CGFloat = 3
                let cellW = (size.width - CGFloat(weeks - 1) * gap) / CGFloat(weeks)
                let cellH = min(cellW, (size.height - 6 * gap) / 7)
                for col in 0..<weeks {
                    for row in 0..<7 {
                        let dayNum = gridStart + col * 7 + row
                        let key = DayNumber.key(dayNum)
                        let count = dayNum <= endNum ? (logsByDay[key]?.count ?? 0) : 0
                        let alpha: Double = switch count {
                        case 0: 0.08
                        case 1: 0.42
                        case 2: 0.72
                        default: 0.96
                        }
                        let rect = CGRect(x: CGFloat(col) * (cellW + gap),
                                          y: CGFloat(row) * (cellH + gap),
                                          width: cellW, height: cellH)
                        context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(tint.opacity(alpha)))
                    }
                }
            }
            .frame(height: 112)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(tracker.name) 近 \(weeks) 周活跃热力图")
        }
        .card(cornerRadius: 22, padding: 16)
    }
}

// MARK: - 追踪器模版库与自定义创建 / 编辑抽屉

struct TrackerTemplateLibrarySheet: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss
    @State private var isCreatingCustom = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        isCreatingCustom = true
                    } label: {
                        Label("自定义新建追踪器", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                Section("一键启用内置模版") {
                    ForEach(TrackerTemplates.catalog) { tpl in
                        let exists = store.document.trackers.contains { $0.id == tpl.id && !$0.isArchived }
                        HStack(spacing: 12) {
                            Image(systemName: tpl.iconName)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color(hexString: tpl.colorHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(tpl.name).font(.subheadline.weight(.semibold))
                                    Text(tpl.mode.label)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Color(hexString: tpl.colorHex))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(hexString: tpl.colorHex).opacity(0.14), in: Capsule())
                                }
                                Text(tpl.presetTags.isEmpty ? tpl.mode.detail : tpl.presetTags.prefix(3).joined(separator: " · "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if exists {
                                Text("已启用")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            } else {
                                Button("添加") {
                                    store.saveTracker(tpl)
                                    showToast("已添加「\(tpl.name)」", symbol: tpl.iconName)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(Color(hexString: tpl.colorHex))
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }
            .navigationTitle("追踪器模版库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("完成") { dismiss() } }
            }
            .sheet(isPresented: $isCreatingCustom) {
                TrackerEditorSheet(existing: nil)
            }
        }
        .presentationDetents([.large])
    }
}

struct TrackerEditorSheet: View {
    let existing: TrackerDefinition?
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var mode: TrackerMode = .check
    @State private var iconName = "star.fill"
    @State private var colorHex = AccentHex.vividGreen
    @State private var unit = ""
    @State private var goalText = ""
    @State private var stepText = "1"
    @State private var showInHabitRing = true
    @State private var showInCalendarCell = true
    @State private var showAsGlassJar = false
    @State private var enableCostField = false
    @State private var skipRestDays = false
    @State private var tagsText = ""

    private let icons = [
        "cup.and.saucer.fill", "figure.run", "book.fill", "moon.stars.fill", "drop.fill",
        "mug.fill", "pills.fill", "leaf.fill", "flame.fill", "heart.fill",
        "dumbbell.fill", "music.note", "paintbrush.fill", "star.fill", "bicycle", "wind"
    ]
    private let colors = [
        "#E07A5F", "#34C759", "#5856D6", "#007AFF", "#32ADE6",
        "#FF9500", "#FF2D55", "#AF52DE", "#00C7BE", "#8B5E3C"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("基本属性") {
                    TextField("追踪器名称（如 喝奶茶 / 背单词）", text: $name)
                    Picker("记录模式", selection: $mode) {
                        ForEach(TrackerMode.allCases) { m in Text(m.label).tag(m) }
                    }
                    .pickerStyle(.segmented)
                    Text(mode.detail).font(.caption).foregroundStyle(.secondary)
                    TextField("单位（如 杯 / ml / 分钟 / 天）", text: $unit)
                    if mode == .metric || mode == .timer {
                        TextField(mode == .timer ? "每日目标（分钟，可选）" : "每日目标数值（可选）", text: $goalText)
                            .keyboardType(.decimalPad)
                    }
                    if mode == .counter || mode == .metric {
                        TextField("每次快捷步进（如 1 或 250）", text: $stepText)
                            .keyboardType(.decimalPad)
                    }
                }

                Section("图标与主题色") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 42), spacing: 8)], spacing: 8) {
                        ForEach(icons, id: \.self) { sym in
                            Button {
                                iconName = sym
                            } label: {
                                Image(systemName: sym)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(iconName == sym ? .white : .primary)
                                    .frame(width: 40, height: 40)
                                    .background(iconName == sym ? Color(hexString: colorHex) : Palette.card, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(SymbolNames.spoken(sym.replacingOccurrences(of: ".fill", with: "")))
                        }
                    }
                    .padding(.vertical, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(colors, id: \.self) { hex in
                                Button {
                                    colorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hexString: hex))
                                        .frame(width: 30, height: 30)
                                        .overlay {
                                            if colorHex == hex {
                                                Image(systemName: "checkmark")
                                                    .font(.caption2.weight(.bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(AccentHex.spokenName(hex))
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("视觉联动与附加字段") {
                    Toggle("加入同心圆月度习惯环", isOn: $showInHabitRing)
                    Toggle("在全屏月历格显示微图标", isOn: $showInCalendarCell)
                    Toggle("映射为专属物理玻璃罐", isOn: $showAsGlassJar)
                    Toggle("启用轻花销金额字段（如奶茶记价）", isOn: $enableCostField)
                    if mode == .check {
                        Toggle("休息日跳过不中断连击", isOn: $skipRestDays)
                    }
                    TextField("快捷标签（逗号分隔，如 霸王茶姬,三分糖）", text: $tagsText)
                }

                if let existing {
                    Section {
                        Button("归档隐藏（保留历史数据）") {
                            store.archiveTracker(id: existing.id, archived: true)
                            showToast("已归档「\(existing.name)」", symbol: "archivebox")
                            dismiss()
                        }
                        Button("彻底删除及流水", role: .destructive) {
                            store.deleteTracker(id: existing.id)
                            showToast("已删除「\(existing.name)」", symbol: "trash")
                            dismiss()
                        }
                    }
                }
            }
            .pageBackground()
            .navigationTitle(existing == nil ? "新建追踪器" : "编辑追踪器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    mode = existing.mode
                    iconName = existing.iconName
                    colorHex = existing.colorHex
                    unit = existing.unit ?? ""
                    if let g = existing.dailyGoal { goalText = "\(Int(g.rounded()))" }
                    if let s = existing.stepValue { stepText = "\(Int(s.rounded()))" }
                    showInHabitRing = existing.showInHabitRing
                    showInCalendarCell = existing.showInCalendarCell
                    showAsGlassJar = existing.showAsGlassJar
                    enableCostField = existing.enableCostField
                    skipRestDays = existing.skipRestDaysForStreak
                    tagsText = existing.presetTags.joined(separator: ", ")
                }
            }
        }
        .presentationDetents([.large])
    }

    private func save() {
        let tags = tagsText
            .replacingOccurrences(of: "，", with: ",")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let def = TrackerDefinition(
            id: existing?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            iconName: iconName,
            colorHex: colorHex,
            mode: mode,
            unit: unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : unit,
            dailyGoal: Double(goalText),
            stepValue: Double(stepText),
            showInHabitRing: showInHabitRing,
            showInCalendarCell: showInCalendarCell,
            showAsGlassJar: showAsGlassJar,
            enableCostField: enableCostField,
            presetTags: tags,
            isArchived: false,
            skipRestDaysForStreak: skipRestDays,
            sortOrder: existing?.sortOrder ?? store.document.trackers.count
        )
        store.saveTracker(def)
        showToast("已保存「\(def.name)」", symbol: def.iconName)
        dismiss()
    }
}
