import SwiftUI

/// 同心圆月度习惯环（SwiftUI Canvas）：将 3–6 个核心习惯嵌套在同一 31 天圆环内，
/// 每日一个扇段，连击填满带来直观的视觉成就感。
struct ConcentricHabitRingsView: View {
    let year: Int
    let month: Int
    let tracks: [TrackerEngine.HabitRingTrack]
    let todayKey: String
    let onManage: () -> Void

    @State private var highlightedID: UUID?

    private var daysInMonth: Int {
        ScheduleCalendar.daysInMonth(year: year, month: month)
    }

    private var todayDayIndex: Int? {
        guard let parts = ScheduleCalendar.components(from: todayKey),
              parts.year == year && parts.month == month
        else { return nil }
        return parts.day - 1
    }

    private var overallCompletionRate: Int {
        guard !tracks.isEmpty else { return 0 }
        let elapsed = (todayDayIndex.map { $0 + 1 }) ?? daysInMonth
        let totalSlots = max(1, tracks.count * elapsed)
        let done = tracks.reduce(0) { sum, track in
            sum + track.completedDays.prefix(elapsed).filter { $0 }.count
        }
        return min(100, Int((Double(done) / Double(totalSlots) * 100).rounded()))
    }

    var body: some View {
        let highlighted = tracks.first { $0.id == highlightedID }
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("同心圆月度习惯环").font(.headline)
                    Text("\(year)年\(month + 1)月 · \(tracks.count) 个核心习惯")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                Button(action: onManage) {
                    Label("管理", systemImage: "slider.horizontal.3")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.blue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Palette.blue.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if tracks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "circle.dashed")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                    Text("在追踪器编辑页打开「加入同心圆习惯环」即可在此点亮月度习惯圆环。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(height: 224)
            } else {
                ZStack {
                    ringCanvas
                        .frame(width: 236, height: 236)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("同心圆月度习惯环，综合达成率百分之\(overallCompletionRate)")

                    VStack(spacing: 2) {
                        if let highlighted {
                            Image(systemName: highlighted.tracker.iconName)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Color(hexString: highlighted.tracker.colorHex))
                            Text(highlighted.tracker.name)
                                .font(.caption.weight(.bold))
                                .lineLimit(1)
                            Text("\(highlighted.completedCount)/\(daysInMonth) 天")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        } else {
                            Text("\(overallCompletionRate)%")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text("本月达成")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .animation(.snappy(duration: 0.2), value: highlightedID)
                }

                // 习惯环图例胶囊（由外向内对应每个圆环，点按高亮）
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tracks) { track in
                            let active = highlightedID == track.id
                            let tint = Color(hexString: track.tracker.colorHex)
                            Button {
                                withAnimation(.snappy(duration: 0.22)) {
                                    highlightedID = active ? nil : track.id
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Circle().fill(tint).frame(width: 8, height: 8)
                                    Text(track.tracker.name)
                                        .font(.caption2.weight(.semibold))
                                    Text("\(track.completedCount)天")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(active ? .white.opacity(0.88) : .secondary)
                                }
                                .foregroundStyle(active ? .white : .primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(active ? tint : Palette.inset, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .card(cornerRadius: 24, padding: 16)
    }

    private var ringCanvas: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let count = max(1, tracks.count)
            let maxRadius: CGFloat = size.width / 2 - 14
            let minRadius: CGFloat = 46
            let ringStep = count > 1 ? (maxRadius - minRadius) / CGFloat(count - 1) : 18
            let strokeWidth = min(13, max(7.5, ringStep * 0.62))
            let totalDays = max(1, daysInMonth)
            let fullAngle = 2.0 * Double.pi
            let slice = fullAngle / Double(totalDays)
            let gap = min(0.032, slice * 0.22)

            for (ringIndex, track) in tracks.enumerated() {
                let radius = maxRadius - CGFloat(ringIndex) * ringStep
                let isSelected = highlightedID == track.id
                let dimmed = highlightedID != nil && !isSelected
                let color = Color(hexString: track.tracker.colorHex)

                for dayIdx in 0..<min(totalDays, track.completedDays.count) {
                    let start = -Double.pi / 2 + Double(dayIdx) * slice + gap / 2
                    let end = -Double.pi / 2 + Double(dayIdx + 1) * slice - gap / 2
                    var path = Path()
                    path.addArc(center: center, radius: radius,
                                startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
                    let done = track.completedDays[dayIdx]
                    let opacity: Double
                    if done {
                        opacity = dimmed ? 0.25 : 0.94
                    } else {
                        opacity = dimmed ? 0.05 : 0.11
                    }
                    context.stroke(path,
                                   with: .color(color.opacity(opacity)),
                                   style: StrokeStyle(lineWidth: isSelected ? strokeWidth + 1.5 : strokeWidth, lineCap: .round))
                }
            }

            // 今日径向指针小圆点（标在外圈外缘）
            if let todayIdx = todayDayIndex {
                let midAngle = -Double.pi / 2 + (Double(todayIdx) + 0.5) * slice
                let r = maxRadius + strokeWidth * 0.5 + 5
                let pt = CGPoint(x: center.x + cos(midAngle) * r, y: center.y + sin(midAngle) * r)
                context.fill(Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6)),
                             with: .color(Palette.blue))
            }
        }
    }
}
