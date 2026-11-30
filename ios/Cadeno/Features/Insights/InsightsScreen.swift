import SwiftUI

/// Tab 4 · 洞察：复盘与跨维度长期趋势报表。
/// 整合四维生活节律评分环、跨维度周期洞察、原有排班工时加班报表、年度活跃热力图、
/// 情绪/事件占比气泡球、周度堆叠波浪时长图、人生里程碑变迁轴与一键海报分享。
struct InsightsScreen: View {
    let onOpenSettings: () -> Void

    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast

    @State private var isPosterPresented = false
    @State private var isMilestoneEditorPresented = false

    private var document: ScheduleDocument { store.document }

    var body: some View {
        let _ = store.holidays
        let score = InsightsEngine.rhythmScore(year: store.focusedYear, month: store.focusedMonth,
                                               document: document, today: store.todayKey)
        let insights = InsightsEngine.generateInsights(monthKey: store.focusedMonthKey, document: document)

        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 月份切换条（与日历/积攒同步）
                    monthHeader

                    // 1. 四维生活节律评分环
                    RhythmScoreRingCard(score: score, monthLabel: store.focusedMonthLabel)

                    // 2. 跨维度周期洞察建议条
                    rhythmInsightsCard(insights)

                    // 3. 排班、工时与加班报表入口卡片（保留完整原有 StatsScreen 核算与图表）
                    if document.enabledModules.shifts {
                        shiftWorkOverviewCard
                    }

                    // 4. Edoku 风格年度活跃热力图
                    AnnualHeatmapCard(today: store.todayKey, document: document)

                    // 5. 情绪与事件占比气泡球
                    ProportionalBubbleCard(monthKey: store.focusedMonthKey,
                                           monthLabel: store.focusedMonthLabel,
                                           document: document)

                    // 6. 周度专注与运动堆叠波浪时长图
                    if document.enabledModules.trackers {
                        StackedWaveChartCard(today: store.todayKey, document: document)
                    }

                    // 7. 人生里程碑变迁时间线
                    if document.enabledModules.moodJar {
                        milestonesCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 96)
            }
            .background(Palette.canvas)
            .navigationTitle("洞察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { isPosterPresented = true } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityLabel("生成分享海报")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenSettings) {
                        Image(systemName: "gearshape")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityLabel("设置与模块商店")
                }
            }
            .sheet(isPresented: $isPosterPresented) {
                SharePosterSheet()
            }
            .sheet(isPresented: $isMilestoneEditorPresented) {
                MilestoneEditorSheet()
            }
        }
    }

    // MARK: - 顶部月份导航

    private var monthHeader: some View {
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
    }

    // MARK: - 跨维度洞察条

    private func rhythmInsightsCard(_ insights: [InsightsEngine.RhythmInsight]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("周期洞察", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Palette.blue)
                Spacer()
                Button { isPosterPresented = true } label: {
                    Text("生成海报")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Palette.blue.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            ForEach(insights) { insight in
                let tint = Color(hexString: insight.colorHex)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: insight.symbol)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(tint)
                        .frame(width: 30, height: 30)
                        .background(tint.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(insight.title)
                            .font(.subheadline.weight(.semibold))
                        Text(insight.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(11)
                .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .card(cornerRadius: 24, padding: 16)
    }

    // MARK: - 排班与工时加班报表概览（一键展开原版完整工时报表）

    private var shiftWorkOverviewCard: some View {
        let rm = ReportingMonth(year: store.focusedYear, month: store.focusedMonth)
        let records = document.records(inMonth: rm)
        let workRecs = WorkHours.workRecords(document, in: records)
        let planned = workRecs.reduce(0.0) { $0 + $1.hours }
        let basic = WorkHours.target(document, months: [rm])
        let overtime = WorkHours.periodOvertime(document, records: workRecs, months: [rm])

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("排班与工时核算").font(.headline)
                    Text("\(store.focusedMonthLabel) · \(document.work.system.label)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                NavigationLink {
                    StatsScreen(embedded: true)
                } label: {
                    HStack(spacing: 3) {
                        Text("完整报表").font(.caption.weight(.semibold))
                        Image(systemName: "chevron.right").font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(Palette.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Palette.blue.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                MetricTile(label: "计划工时", value: HoursFormatter.hours(planned),
                           detail: "出勤 \(workRecs.count) 天", tint: Palette.blue)
                MetricTile(label: "基本工时", value: HoursFormatter.hours(basic),
                           detail: "含法定节假日", tint: Palette.cyan)
                if document.work.trackOvertime {
                    MetricTile(label: "预计加班", value: HoursFormatter.hours(overtime),
                               detail: document.work.compensation.label,
                               tint: overtime > 0 ? Palette.orange : Palette.green)
                }
            }
        }
        .card(cornerRadius: 24, padding: 16)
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
                        .padding(.vertical, 6)
                        .background(Palette.purple.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if document.milestones.isEmpty {
                Text("还没有记录里程碑。换新岗位、跑完第一个十公里、搬新家都值得留个坐标。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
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
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 28, height: 28)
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
        .card(cornerRadius: 24, padding: 16)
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
        .presentationDetents([.large])
    }
}
