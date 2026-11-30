import SwiftUI

/// 全局悬浮快捷胶囊动作。
enum QuickPillAction: Identifiable {
    case event
    case timer
    case tracker
    case mood

    var id: String {
        switch self {
        case .event: "event"
        case .timer: "timer"
        case .tracker: "tracker"
        case .mood: "mood"
        }
    }

    var label: String {
        switch self {
        case .event: "日程"
        case .timer: "计时"
        case .tracker: "追踪"
        case .mood: "心情"
        }
    }

    var symbol: String {
        switch self {
        case .event: "calendar.badge.plus"
        case .timer: "timer"
        case .tracker: "plus.circle.fill"
        case .mood: "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .event: Palette.blue
        case .timer: Palette.purple
        case .tracker: Palette.green
        case .mood: Palette.orange
        }
    }
}

/// 借鉴 Foodllama 底部深色悬浮胶囊：任意页面 1 秒触发记日程、专注/健身计时、追踪 +1、投心情球。
/// 计时器运行中时会同步显示实时走字徽章，点击即可回到计时面板。
struct QuickActionPill: View {
    @Environment(ScheduleStore.self) private var store
    @State private var expanded = false
    let onAction: (QuickPillAction) -> Void

    private var availableActions: [QuickPillAction] {
        var list: [QuickPillAction] = [.event]
        if store.document.enabledModules.trackers {
            list.append(.timer)
            list.append(.tracker)
        }
        if store.document.enabledModules.moodJar {
            list.append(.mood)
        }
        return list
    }

    var body: some View {
        HStack(spacing: 8) {
            // 运行中的计时器小药丸：随时提醒、一键拉起
            if !expanded, let session = store.document.activeTimer,
               let tracker = store.document.tracker(session.trackerId) {
                Button {
                    onAction(.timer)
                } label: {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        let seconds = session.remaining(at: ctx.date) ?? session.elapsed(at: ctx.date)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(session.isPaused ? Palette.orange : Color(hexString: tracker.colorHex))
                                .frame(width: 8, height: 8)
                            Text(tracker.name)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Text(TrackerEngine.formattedClock(seconds: seconds))
                                .font(.caption.weight(.bold).monospacedDigit())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 44)
                        .background(Color(uiColor: .init(white: 0.12, alpha: 0.94)), in: Capsule())
                        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("正在计时：\(tracker.name)，点按打开计时器")
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            }

            if expanded {
                HStack(spacing: 4) {
                    ForEach(availableActions) { action in
                        Button {
                            withAnimation(.snappy(duration: 0.25)) { expanded = false }
                            onAction(action)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: action.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(action.tint)
                                Text(action.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 11)
                            .frame(height: 40)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("快捷\(action.label)")
                    }
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { expanded = false }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(width: 36, height: 40)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("收起快捷胶囊")
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color(uiColor: .init(white: 0.11, alpha: 0.94)), in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.24), radius: 14, y: 6)
                .transition(.scale(scale: 0.85, anchor: .trailing).combined(with: .opacity))
            } else {
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        expanded = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                        Text("速记")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(Color(uiColor: .init(white: 0.11, alpha: 0.94)), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.22), radius: 12, y: 5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开快捷记录胶囊")
                .sensoryFeedback(.impact(weight: .light), trigger: expanded)
            }
        }
    }
}
