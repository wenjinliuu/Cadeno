import SwiftUI
import UIKit

/// 一键高颜值分享海报工作室：月度心情玻璃罐 / 年度活跃热力图 / 年度奶茶趣味账单。
/// 使用原生 SwiftUI `ImageRenderer` 导出 3x 高清 PNG 图片，直接调起系统分享面板。
struct SharePosterSheet: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var style: PosterStyle = .moodJar
    @State private var renderedImage: UIImage?

    enum PosterStyle: String, CaseIterable, Identifiable {
        case moodJar = "心情玻璃罐"
        case annualHeat = "年度热力图"
        case milkTeaBill = "趣味账单"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("海报主题", selection: $style.animation(.snappy(duration: 0.25))) {
                        ForEach(PosterStyle.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    posterCard
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .shadow(color: .black.opacity(0.14), radius: 20, y: 10)

                    if let image = renderedImage {
                        let transferable = Image(uiImage: image)
                        ShareLink(item: transferable, preview: SharePreview("日律 · \(style.rawValue)", image: transferable)) {
                            Label("保存或分享高清海报", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Palette.blue, in: Capsule())
                        }
                    }
                }
                .padding(20)
            }
            .background(Palette.canvas)
            .navigationTitle("分享海报")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
            }
            .onAppear { renderCurrentPoster() }
            .onChange(of: style) { _, _ in renderCurrentPoster() }
        }
        .presentationDetents([.large])
    }

    @MainActor
    private func renderCurrentPoster() {
        let renderer = ImageRenderer(content: posterCard.frame(width: 340))
        renderer.scale = 3.0
        renderedImage = renderer.uiImage
    }

    @ViewBuilder
    private var posterCard: some View {
        switch style {
        case .moodJar:
            moodJarPoster
        case .annualHeat:
            annualHeatPoster
        case .milkTeaBill:
            milkTeaPoster
        }
    }

    // MARK: - 海报 1：月度心情玻璃罐

    private var moodJarPoster: some View {
        let moments = store.document.moodMoments.filter { $0.dateKey.hasPrefix(store.focusedMonthKey) }
        let avg = moments.isEmpty ? 0 : moments.reduce(0.0) { $0 + $1.mood.score } / Double(moments.count)
        return VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("日律 · CADENO")
                        .font(.caption2.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.75))
                    Text("\(store.focusedMonthLabel) 心情罐")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Text("\(moments.count) 颗")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            // 静帧艺术玻璃罐排列
            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(.white.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .strokeBorder(.white.opacity(0.42), lineWidth: 1.5)
                    )
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 8) {
                    ForEach(moments.prefix(20)) { m in
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hexString: m.mood.highlightHex), Color(hexString: m.mood.colorHex)],
                                    center: UnitPoint(x: 0.35, y: 0.3),
                                    startRadius: 2,
                                    endRadius: 22
                                )
                            )
                            .frame(width: 36, height: 36)
                            .overlay {
                                Image(systemName: m.mood.symbol)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                    }
                }
                .padding(16)
            }
            .frame(height: 190)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("月度情绪温度")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                    Text(moments.isEmpty ? "待开启" : String(format: "%.1f / 5.0", avg))
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                }
                Spacer()
                Text("把日常装进温柔的玻璃罐")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(22)
        .background(
            LinearGradient(colors: [Color(hexString: "#1E2942"), Color(hexString: "#3B2F63")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }

    // MARK: - 海报 2：年度活跃热力图

    private var annualHeatPoster: some View {
        let score = InsightsEngine.rhythmScore(year: store.focusedYear, month: store.focusedMonth,
                                               document: store.document, today: store.todayKey)
        let cells = InsightsEngine.heatmapDays(endingAt: store.todayKey, weeks: 18, filter: .all, document: store.document)
        let active = cells.filter { $0.intensity > 0 }.count

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("日律 · CADENO")
                        .font(.caption2.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.72))
                    Text("\(store.focusedYear) 生活节律足迹")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(score.overall)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hexString: "#7CF5B1"))
                    Text("节律综合分")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            // 18×7 活跃热力网格
            VStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<18, id: \.self) { col in
                            let idx = col * 7 + row
                            let level = idx < cells.count ? cells[idx].intensity : 0
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(hexString: "#34C759").opacity(level == 0 ? 0.12 : 0.30 + Double(level) * 0.17))
                                .frame(height: 12)
                        }
                    }
                }
            }
            .padding(12)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack {
                Text("近 18 周活跃 \(active) 天 · \(store.document.milestones.count) 个里程碑")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
            }
        }
        .padding(22)
        .background(
            LinearGradient(colors: [Color(hexString: "#0F2027"), Color(hexString: "#203A43")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }

    // MARK: - 海报 3：年度奶茶 / 计数趣味账单

    private var milkTeaPoster: some View {
        let target = store.document.activeTrackers.first(where: \.enableCostField)
            ?? store.document.activeTrackers.first
        let logs = target.map { TrackerEngine.logs(for: $0.id, inYear: store.focusedYear, in: store.document.trackerLogs) } ?? []
        let totalCost = logs.compactMap(\.costAmount).reduce(0, +)
        var tagFreq: [String: Int] = [:]
        for l in logs { for t in l.tags { tagFreq[t, default: 0] += 1 } }
        let topTags = tagFreq.sorted { $0.value > $1.value }.prefix(3)

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("日律 · 趣味年度账单")
                        .font(.caption2.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.8))
                    Text("\(store.focusedYear) \(target?.name ?? "生活记录")报告")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: target?.iconName ?? "cup.and.saucer.fill")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("累计次数").font(.caption2).foregroundStyle(.white.opacity(0.8))
                    Text("\(logs.count) \(target?.unit ?? "次")")
                        .font(.title.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("累计花销").font(.caption2).foregroundStyle(.white.opacity(0.8))
                    Text(String(format: "¥%.0f", totalCost))
                        .font(.title.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if !topTags.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("本命高频标签").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.82))
                    HStack(spacing: 8) {
                        ForEach(Array(topTags), id: \.key) { item in
                            Text("\(item.key) ×\(item.value)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.white.opacity(0.22), in: Capsule())
                        }
                    }
                }
            }

            Text("记录每一个微小而确定的快乐 · 日律 Cadeno")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.78))
        }
        .padding(22)
        .background(
            LinearGradient(colors: [Color(hexString: "#C95D48"), Color(hexString: "#8E3B46")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }
}
