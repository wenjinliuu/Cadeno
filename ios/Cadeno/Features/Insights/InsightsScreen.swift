import SwiftUI

/// Tab 4 · 洞察（3 透镜去乱重构版）：
/// - 去掉重复的「生成海报」按钮，顶栏仅保留月份导航 + 1 枚分享图标；
/// - 将旧版 7 张同权重平铺大卡收拢进 `总览 | 工时加班 | 习惯情绪` 三个轻透镜；
/// - **`工时加班` 完整保留原有的 `StatsScreen` 工时与排班统计报表**（并补 5×8 轻记加班台账与调休/加班费换算）。
struct InsightsScreen: View {
    let onOpenSettings: () -> Void

    @Environment(ScheduleStore.self) private var store
    @Environment(AppPreferences.self) private var preferences
    @Environment(\.showToast) private var showToast
    @Environment(\.colorScheme) private var colorScheme

    @State private var lens: InsightsLens = .overview
    @State private var isPosterPresented = false
    @State private var isMilestoneEditorPresented = false

    enum InsightsLens: String, CaseIterable, Identifiable {
        case overview = "总览"
        case work = "工时加班"
        case mood = "习惯情绪"
        var id: String { rawValue }
    }

    private var document: ScheduleDocument { store.document }

    var body: some View {
        let _ = store.holidays
        NavigationStack {
            VStack(spacing: 0) {
                // 3 枚轻透镜切换条（常驻顶部，清爽分层）
                lensSwitcher
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 8)

                if lens == .work && document.enabledModules.shifts {
                    // 完整原样承载用户心爱的 StatsScreen 工时排班报表（不嵌套 ScrollView）
                    StatsScreen(embedded: true)
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            switch lens {
                            case .overview:
                                overviewLensBody
                            case .work:
                                lightweightOvertimeLensBody
                            case .mood:
                                moodAndHabitsLensBody
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 108)
                    }
                }
            }
            .cadenoCanvasBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $isPosterPresented) {
                SharePosterSheet()
            }
            .sheet(isPresented: $isMilestoneEditorPresented) {
                MilestoneEditorSheet()
            }
        }
    }

    // MARK: - 顶栏（仅保留 1 枚分享海报入口）

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            HStack(spacing: 6) {
                Button {
                    withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: -1) }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                        .frame(width: 30, height: 30)
                        .background(Palette.card.opacity(0.9), in: Circle())
                        .contentShape(Rectangle().inset(by: -7))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("上个月")

                Text(store.focusedMonthLabel)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(store.focusedIndex)))

                Button {
                    withAnimation(.snappy(duration: 0.25)) { store.changeMonth(by: 1) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                        .frame(width: 30, height: 30)
                        .background(Palette.card.opacity(0.9), in: Circle())
                        .contentShape(Rectangle().inset(by: -7))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel("下个月")
            }
            .fixedSize()
        }
        .sharedBackgroundVisibility(.hidden)

        ToolbarItem(placement: .topBarTrailing) {
            Button { isPosterPresented = true } label: {
                Image(systemName: "square.and.arrow.up")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("生成分享海报")
        }
    }

    private var lensSwitcher: some View {
        HStack(spacing: 2) {
            ForEach(InsightsLens.allCases) { item in
                let active = lens == item
                Button {
                    withAnimation(.snappy(duration: 0.24)) { lens = item }
                } label: {
                    Text(item.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(active ? (colorScheme == .dark ? Color.black : Color.white) : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(active ? Color.primary : Color.clear, in: Capsule())
                        .contentShape(Rectangle().inset(by: -5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.rawValue)视图")
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Palette.card.opacity(colorScheme == .dark ? 0.78 : 0.92), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6))
    }

    // MARK: - 透镜 1：总览（3 块高价值焦点：节律环+核心结论 · 2×2 指标 · 年度热力图）

    @ViewBuilder
    private var overviewLensBody: some View {
        let score = InsightsEngine.rhythmScore(year: store.focusedYear, month: store.focusedMonth,
                                               document: document, today: store.todayKey)
        let insights = InsightsEngine.generateInsights(monthKey: store.focusedMonthKey, document: document)
        let rm = ReportingMonth(year: store.focusedYear, month: store.focusedMonth)
        let workRecs = WorkHours.workRecords(document, in: document.records(inMonth: rm))
        let planned = workRecs.reduce(0.0) { $0 + $1.hours }
        let monthOT = store.monthQuickOvertimeHours(monthKey: store.focusedMonthKey)
        let monthMoods = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        let dominantMood = dominantMoodInfo(in: monthMoods)
        let jarCount = CadenoJarBuilder.build(
            document: document, scope: .combined, period: .month,
            focusedMonthKey: store.focusedMonthKey, focusedYear: store.focusedYear
        ).totalCount

        // 1. Hero 节律评分环 + 内嵌 1 句核心洞察结论
        VStack(spacing: 10) {
            RhythmScoreRingCard(score: score, monthLabel: store.focusedMonthLabel)
            if let top = insights.first {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.brandViolet)
                        .padding(.top, 2)
                    Text("**核心结论：**\(top.title) — \(top.detail)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(11)
                .background(Palette.brandViolet.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }

        // 2. 2×2 关键指标磨砂微卡
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            Button {
                withAnimation(.snappy(duration: 0.24)) { lens = .work }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    let isShift = document.enabledModules.shifts
                    let isPay = document.work.compensation == .salary
                    Text(isShift ? "本月计划工时" : (isPay ? "预计加班费" : "可兑换调休"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(isShift
                         ? HoursFormatter.hours(planned)
                         : (isPay ? "¥\(Int((monthOT * preferences.overtimeHourlyRate).rounded()))" : String(format: "%.1fh", monthOT)))
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isShift ? Palette.brandBlue : Color(hexString: "#D97706"))
                    Text(isShift ? "出勤 \(workRecs.count) 天 · 看完整报表" : "点按进入加班台账")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .cadenoGlassCard(cornerRadius: 18, padding: 12)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                let habitScore = score.dimensions.first { $0.title.contains("习惯") }?.score ?? score.overall
                Text("习惯节律分")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(habitScore)%")
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.brandGreen)
                Text("活跃追踪器 \(document.activeTrackers.count) 项")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .cadenoGlassCard(cornerRadius: 18, padding: 12)

            Button {
                withAnimation(.snappy(duration: 0.24)) { lens = .mood }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("本月主导情绪")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if let dom = dominantMood {
                        HStack(spacing: 7) {
                            MoodSmileyOrb(mood: dom.mood, size: 25)
                            Text("\(dom.mood.shortLabel) \(dom.percent)%")
                                .font(.system(size: 16.5, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                    } else {
                        Text("暂无记录")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    Text("本月共 \(monthMoods.count) 颗心情球")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .cadenoGlassCard(cornerRadius: 18, padding: 12)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text("本月积攒球数")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(jarCount) 颗")
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.brandViolet)
                Text("心情与习惯合并统计")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .cadenoGlassCard(cornerRadius: 18, padding: 12)
        }

        // 3. 年度活跃热力图
        AnnualHeatmapCard(today: store.todayKey, document: document)
    }

    // MARK: - 透镜 2（非倒班 5×8 时）：轻记加班台账 + 保留直达完整 StatsScreen 报表

    @ViewBuilder
    private var lightweightOvertimeLensBody: some View {
        let todayOT = store.quickOvertimeHours(on: store.todayKey)
        let monthOT = store.monthQuickOvertimeHours(monthKey: store.focusedMonthKey)
        let isPay = document.work.compensation == .salary
        let monthRecords = document.records
            .filter { $0.monthKey == store.focusedMonthKey && ($0.manualOvertime ?? 0) > 0 }
            .sorted { $0.date > $1.date }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("5×8 轻记加班台账").font(.headline)
                    Text("常规作息免打卡，仅核算额外加班")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    let next: CompensationMode = isPay ? .timeOff : .salary
                    store.setOvertimeCompensation(next)
                    showToast("已切换为\(next == .salary ? "算加班费" : "换调休")", symbol: "checkmark.circle.fill")
                } label: {
                    Text(isPay ? "切：换调休" : "切：加班费")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 30)
                        .background(Palette.brandViolet, in: Capsule())
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                MetricTile(label: "本月累计加班", value: String(format: "%.1fh", monthOT),
                           detail: String(format: "今日 +%.1fh", todayOT), tint: Palette.brandBlue)
                MetricTile(label: isPay ? "折算加班费" : "折算调休天数",
                           value: isPay
                               ? "¥\(Int((monthOT * preferences.overtimeHourlyRate).rounded()))"
                               : String(format: "%.2f 天", monthOT / max(1, document.work.dailyStandard)),
                           detail: isPay ? "参考时薪 ¥\(Int(preferences.overtimeHourlyRate))" : "按 \(Int(document.work.dailyStandard))h/天",
                           tint: Palette.orange)
            }

            HStack(spacing: 8) {
                ForEach([0.5, 1.0, 2.0], id: \.self) { step in
                    Button {
                        store.addQuickOvertime(step, on: store.todayKey)
                        showToast("今日加班 +\(step == 0.5 ? "0.5" : "\(Int(step))")h", symbol: "bolt.fill")
                    } label: {
                        Text(step == 0.5 ? "+0.5h" : "+\(Int(step))h")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(Palette.inset, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                if todayOT > 0 {
                    Button {
                        store.clearQuickOvertime(on: store.todayKey)
                        showToast("已清零今日加班", symbol: "bolt.slash")
                    } label: {
                        Text("清零今日")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 36)
                            .background(Color.red.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .cadenoGlassCard(cornerRadius: 22, padding: 15)

        if !monthRecords.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("本月加班明细（\(monthRecords.count) 天）").font(.subheadline.weight(.bold))
                ForEach(monthRecords) { rec in
                    HStack {
                        Text(rec.date).font(.caption.weight(.semibold).monospacedDigit())
                        Spacer()
                        Text(String(format: "+%.1fh", rec.manualOvertime ?? 0))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color(hexString: "#D97706"))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(Palette.inset, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
            }
            .cadenoGlassCard(cornerRadius: 20, padding: 14)
        }

        // 即使关闭了排班开关，也依然保留直达原版完整工时统计报表页面！
        NavigationLink {
            StatsScreen(embedded: true)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("打开完整工时与排班报表")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text("保留原有月度/年度工时进度、柱图与班次构成核算")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .cadenoGlassCard(cornerRadius: 20, padding: 14)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 透镜 3：习惯与情绪（重绘琉璃占比球 + 气泡图 + 波浪图 + 人生里程碑）

    @ViewBuilder
    private var moodAndHabitsLensBody: some View {
        let monthMoods = document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        if !monthMoods.isEmpty {
            moodOrbProportionCard(monthMoods)
        }

        ProportionalBubbleCard(monthKey: store.focusedMonthKey,
                               monthLabel: store.focusedMonthLabel,
                               document: document)

        if document.enabledModules.trackers {
            StackedWaveChartCard(today: store.todayKey, document: document)
        }

        if document.enabledModules.moodJar {
            milestonesCard
        }
    }

    private func moodOrbProportionCard(_ moments: [MoodMoment]) -> some View {
        let total = max(1, moments.count)
        let grouped = MoodLevel.allCases.compactMap { level -> (mood: MoodLevel, count: Int, pct: Int)? in
            let c = moments.filter { $0.mood == level }.count
            guard c > 0 else { return nil }
            return (level, c, Int((Double(c) / Double(total) * 100).rounded()))
        }.sorted { $0.count > $1.count }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("情绪占比琉璃球").font(.headline)
                Spacer()
                Text("随全局球体风格联动").font(.caption2).foregroundStyle(.secondary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(grouped.prefix(4), id: \.mood) { item in
                    let sz = max(30, min(60, CGFloat(24 + Double(item.pct) * 0.72)))
                    VStack(spacing: 5) {
                        MoodSmileyOrb(mood: item.mood, size: sz, showShadow: true)
                        Text("\(item.mood.shortLabel) \(item.pct)%")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 6)
        }
        .cadenoGlassCard(cornerRadius: 22, padding: 15)
    }

    private func dominantMoodInfo(in moments: [MoodMoment]) -> (mood: MoodLevel, percent: Int)? {
        guard !moments.isEmpty else { return nil }
        var counts: [MoodLevel: Int] = [:]
        for m in moments { counts[m.mood, default: 0] += 1 }
        guard let top = counts.max(by: { $0.value < $1.value }) else { return nil }
        let pct = Int((Double(top.value) / Double(moments.count) * 100).rounded())
        return (top.key, pct)
    }

    // MARK: - 人生里程碑变迁时间线

    private var milestonesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("人生里程碑").font(.headline)
                    Text("记录生活里的高光与转折节点")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    isMilestoneEditorPresented = true
                } label: {
                    Label("记一条", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.purple)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 30)
                        .background(Palette.purple.opacity(0.12), in: Capsule())
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
            }

            if document.milestones.isEmpty {
                Text("还没有记录里程碑。换新岗位、跑完第一个十公里、搬新家都值得留个坐标。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(document.milestones.sorted { $0.dateKey > $1.dateKey }) { item in
                        let tint = Color(hexString: item.colorHex)
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 4) {
                                Image(systemName: item.iconName)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 28, height: 28)
                                    .background(tint, in: Circle())
                                Rectangle()
                                    .fill(tint.opacity(0.22))
                                    .frame(width: 2)
                                    .frame(minHeight: 16)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(item.title).font(.subheadline.weight(.semibold))
                                    Text(item.category.label)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(tint)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(tint.opacity(0.14), in: Capsule())
                                }
                                Text(item.dateKey)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                if let note = item.note, !note.isEmpty {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button(role: .destructive) {
                                store.deleteMilestone(id: item.id)
                                showToast("已删除里程碑", symbol: "trash")
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("删除里程碑")
                        }
                        .padding(10)
                        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
        .cadenoGlassCard(cornerRadius: 22, padding: 15)
    }
}

private struct MilestoneEditorSheet: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var date = Date()
    @State private var category: MilestoneCategory = .growth
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("节点信息") {
                    TextField("标题（如 首次跑完半马 / 拿到驾照）", text: $title)
                    DatePicker("日期", selection: $date, displayedComponents: [.date])
                    Picker("分类", selection: $category) {
                        ForEach(MilestoneCategory.allCases) { c in
                            Label(c.label, systemImage: c.symbol).tag(c)
                        }
                    }
                    TextField("写下当时的感受（可选）", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .pageBackground()
            .navigationTitle("记录人生里程碑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let m = LifeMilestone(
                            dateKey: ScheduleCalendar.key(date),
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            category: category,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note
                        )
                        store.saveMilestone(m)
                        showToast("已记录里程碑", symbol: category.symbol)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
