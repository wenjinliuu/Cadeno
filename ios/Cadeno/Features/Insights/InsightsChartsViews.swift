import Charts
import SwiftUI

// MARK: - 1. 四维生活节律评分环（Finance Score 风格）

struct RhythmScoreRingCard: View {
    let score: InsightsEngine.RhythmScore
    let monthLabel: String

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("四维生活节律评分").font(.headline)
                    Text("\(monthLabel) · 综合平衡指数")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if score.delta != 0 {
                    let up = score.delta > 0
                    HStack(spacing: 3) {
                        Image(systemName: up ? "arrow.up.right" : "arrow.down.right")
                            .font(.caption2.weight(.bold))
                        Text("\(up ? "+" : "")\(score.delta) 分")
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(up ? Palette.green : Palette.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((up ? Palette.green : Palette.orange).opacity(0.14), in: Capsule())
                }
            }

            // 四段圆弧综合评分环
            ZStack {
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let radius: CGFloat = size.width / 2 - 14
                    let lineWidth: CGFloat = 18
                    let count = max(1, score.dimensions.count)
                    let sector = (2.0 * Double.pi) / Double(count)
                    let gap = 0.14

                    for (index, dim) in score.dimensions.enumerated() {
                        let start = -Double.pi / 2 + Double(index) * sector + gap / 2
                        let maxSpan = sector - gap
                        let filledSpan = maxSpan * max(0.08, Double(dim.score) / 100.0)
                        let color = Color(hexString: dim.colorHex)

                        var track = Path()
                        track.addArc(center: center, radius: radius,
                                     startAngle: .radians(start),
                                     endAngle: .radians(start + maxSpan),
                                     clockwise: false)
                        context.stroke(track, with: .color(color.opacity(0.14)),
                                       style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

                        var active = Path()
                        active.addArc(center: center, radius: radius,
                                      startAngle: .radians(start),
                                      endAngle: .radians(start + filledSpan),
                                      clockwise: false)
                        context.stroke(active, with: .color(color),
                                       style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    }
                }
                .frame(width: 196, height: 196)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("四维生活节律综合评分 \(score.overall) 分")

                VStack(spacing: 2) {
                    Text("\(score.overall)")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(scoreGrade(score.overall))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            // 2×2 四维拆解块
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(score.dimensions) { dim in
                    let tint = Color(hexString: dim.colorHex)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 5) {
                            Image(systemName: dim.symbol)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(tint)
                            Text(dim.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(dim.score)")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(tint)
                        }
                        GeometryReader { geo in
                            Capsule()
                                .fill(tint.opacity(0.14))
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(tint)
                                        .frame(width: max(6, geo.size.width * CGFloat(dim.score) / 100.0))
                                }
                        }
                        .frame(height: 5)
                        Text(dim.caption)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(11)
                    .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .card(cornerRadius: 24, padding: 16)
    }

    private func scoreGrade(_ value: Int) -> String {
        switch value {
        case 85...100: "节律极佳"
        case 70..<85: "稳定有序"
        case 55..<70: "略有波动"
        default: "注意休整"
        }
    }
}

// MARK: - 2. Edoku 风格年度活跃热力图

struct AnnualHeatmapCard: View {
    let today: String
    let document: ScheduleDocument
    @State private var filter: InsightsEngine.HeatmapFilter = .all

    private let weeks = 20

    var body: some View {
        let cells = InsightsEngine.heatmapDays(endingAt: today, weeks: weeks, filter: filter, document: document)
        let activeCount = cells.filter { $0.intensity > 0 }.count
        let tint: Color = switch filter {
        case .all: Palette.blue
        case .trackers: Palette.green
        case .mood: Palette.orange
        case .shifts: Palette.purple
        }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("活跃热力矩阵").font(.headline)
                    Text("近 \(weeks) 周累计活跃 \(activeCount) 天")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                HStack(spacing: 3) {
                    Text("少").font(.caption2).foregroundStyle(.tertiary)
                    ForEach(0..<5, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2.5)
                            .fill(level == 0 ? tint.opacity(0.08) : tint.opacity(0.24 + Double(level) * 0.18))
                            .frame(width: 9, height: 9)
                    }
                    Text("多").font(.caption2).foregroundStyle(.tertiary)
                }
                .accessibilityHidden(true)
            }

            Picker("热力过滤", selection: $filter.animation(.snappy(duration: 0.2))) {
                ForEach(InsightsEngine.HeatmapFilter.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)

            Canvas { context, size in
                let gap: CGFloat = 3
                let cellW = (size.width - CGFloat(weeks - 1) * gap) / CGFloat(weeks)
                let cellH = min(cellW, (size.height - 6 * gap) / 7)
                for col in 0..<weeks {
                    for row in 0..<7 {
                        let idx = col * 7 + row
                        guard idx < cells.count else { continue }
                        let level = cells[idx].intensity
                        let alpha = level == 0 ? 0.08 : (0.24 + Double(level) * 0.18)
                        let rect = CGRect(x: CGFloat(col) * (cellW + gap),
                                          y: CGFloat(row) * (cellH + gap),
                                          width: cellW, height: cellH)
                        context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(tint.opacity(alpha)))
                    }
                }
            }
            .frame(height: 112)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(filter.rawValue)近\(weeks)周活跃热力图，共活跃\(activeCount)天")
        }
        .card(cornerRadius: 24, padding: 16)
    }
}

// MARK: - 3. 情绪与事件占比气泡球

struct ProportionalBubbleCard: View {
    let monthKey: String
    let monthLabel: String
    let document: ScheduleDocument

    @State private var mode: BubbleMode = .mood

    enum BubbleMode: String, CaseIterable, Identifiable {
        case mood = "情绪占比"
        case trackers = "生活事件"
        var id: String { rawValue }
    }

    var body: some View {
        let items = mode == .mood
            ? InsightsEngine.moodBubbles(monthKey: monthKey, document: document)
            : InsightsEngine.trackerBubbles(monthKey: monthKey, document: document)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("占比气泡球").font(.headline)
                    Text("\(monthLabel) · 大小反映频次与投入")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Picker("气泡维度", selection: $mode.animation(.snappy(duration: 0.25))) {
                    ForEach(BubbleMode.allCases) { m in Text(m.rawValue).tag(m) }
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }

            if items.isEmpty {
                Text("本月还没有相关记录，去「积攒」页投几颗球或记一笔即可点亮气泡图。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 28)
            } else {
                bubbleCluster(items: Array(items.prefix(6)))
                    .frame(height: 204)
            }
        }
        .card(cornerRadius: 24, padding: 16)
    }

    private func bubbleCluster(items: [InsightsEngine.BubbleItem]) -> some View {
        GeometryReader { geo in
            let layouts = packBubbles(items: items, in: geo.size)
            ZStack {
                ForEach(layouts) { node in
                    let tint = Color(hexString: node.item.colorHex)
                    let hi = Color(hexString: ColorMath.at(node.item.colorHex, lightness: 0.86))
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [hi, tint, tint.opacity(0.92)],
                                    center: UnitPoint(x: 0.34, y: 0.28),
                                    startRadius: 4,
                                    endRadius: node.radius
                                )
                            )
                            .shadow(color: tint.opacity(0.28), radius: 8, y: 4)
                            .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))

                        VStack(spacing: 1) {
                            Image(systemName: node.item.symbol)
                                .font(.system(size: max(11, node.radius * 0.34), weight: .bold))
                                .foregroundStyle(.white)
                            Text(node.item.title)
                                .font(.system(size: max(9.5, node.radius * 0.24), weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if node.radius >= 34 {
                                Text(node.item.valueLabel)
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.88))
                                    .lineLimit(1)
                            }
                        }
                        .padding(4)
                    }
                    .frame(width: node.radius * 2, height: node.radius * 2)
                    .position(node.center)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(node.item.title)，\(node.item.valueLabel)")
                }
            }
        }
    }

    private struct BubbleLayout: Identifiable {
        let item: InsightsEngine.BubbleItem
        let center: CGPoint
        let radius: CGFloat
        var id: String { item.id }
    }

    /// 确定性螺旋紧凑排布：最大气泡居中，其余按黄金角向外贴合不重叠。
    private func packBubbles(items: [InsightsEngine.BubbleItem], in size: CGSize) -> [BubbleLayout] {
        guard !items.isEmpty else { return [] }
        let maxW = max(1, items.map(\.weight).max() ?? 1)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        var placed: [BubbleLayout] = []

        for (index, item) in items.enumerated() {
            let ratio = sqrt(item.weight / maxW)
            let radius = max(28, min(52, 28 + ratio * 24))
            if index == 0 {
                placed.append(BubbleLayout(item: item, center: center, radius: radius))
                continue
            }
            var chosen = center
            let goldenAngle = 2.39996323
            var found = false
            for step in 1...140 {
                let angle = Double(index) * goldenAngle + Double(step) * 0.35
                let dist = CGFloat(step) * 2.2
                let candidate = CGPoint(x: center.x + cos(angle) * dist * 1.25,
                                        y: center.y + sin(angle) * dist * 0.82)
                let inside = candidate.x - radius >= 4 && candidate.x + radius <= size.width - 4
                    && candidate.y - radius >= 4 && candidate.y + radius <= size.height - 4
                let overlaps = placed.contains { other in
                    hypot(other.center.x - candidate.x, other.center.y - candidate.y) < other.radius + radius + 5
                }
                if inside && !overlaps {
                    chosen = candidate
                    found = true
                    break
                }
            }
            if !found {
                let fallbackAngle = Double(index) * (2 * .pi / Double(items.count))
                chosen = CGPoint(
                    x: min(size.width - radius - 4, max(radius + 4, center.x + cos(fallbackAngle) * 76)),
                    y: min(size.height - radius - 4, max(radius + 4, center.y + sin(fallbackAngle) * 50))
                )
            }
            placed.append(BubbleLayout(item: item, center: chosen, radius: radius))
        }
        return placed
    }
}

// MARK: - 4. 周度堆叠波浪时长图（Swift Charts）

struct StackedWaveChartCard: View {
    let today: String
    let document: ScheduleDocument

    var body: some View {
        let points = InsightsEngine.weeklyWaveSeries(endingAt: today, weeks: 6, document: document)
        let totalHours = points.reduce(0.0) { $0 + $1.hours }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("专注与运动波浪趋势").font(.headline)
                    Text(String(format: "近 6 周累计投入 %.1f 小时", totalHours))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                HStack(spacing: 10) {
                    legendDot("学习专注", color: Color(hexString: "#5856D6"))
                    legendDot("健身运动", color: Color(hexString: "#34C759"))
                }
            }

            if totalHours <= 0.01 {
                Text("在「积攒」或快捷胶囊开启学习专注 / 健身计时后，这里会生成堆叠波浪时长趋势。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            } else {
                Chart(points) { point in
                    AreaMark(
                        x: .value("周", point.bucketLabel),
                        y: .value("小时", point.hours)
                    )
                    .foregroundStyle(by: .value("类别", point.category))
                    .interpolationMethod(.catmullRom)
                    .opacity(0.45)

                    LineMark(
                        x: .value("周", point.bucketLabel),
                        y: .value("小时", point.hours)
                    )
                    .foregroundStyle(by: .value("类别", point.category))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.2))
                }
                .chartForegroundStyleScale([
                    "学习专注": Color(hexString: "#5856D6"),
                    "健身运动": Color(hexString: "#34C759"),
                ])
                .chartLegend(.hidden)
                .chartYAxis {
                    AxisMarks(position: .leading) { val in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        AxisValueLabel {
                            if let h = val.as(Double.self) {
                                Text("\(Int(h.rounded()))h").font(.caption2)
                            }
                        }
                    }
                }
                .frame(height: 168)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(format: "近 6 周专注与运动堆叠趋势图，累计 %.1f 小时", totalHours))
            }
        }
        .card(cornerRadius: 24, padding: 16)
    }

    private func legendDot(_ title: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
    }
}
