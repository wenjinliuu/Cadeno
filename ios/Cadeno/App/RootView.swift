import SwiftUI

/// 全局 5 标签信息架构：今日 / 日历 / 积攒 / 洞察 / 设置 + 原生液态玻璃悬浮速记胶囊。
struct RootView: View {
    @Environment(ScheduleStore.self) private var store

    @State private var selection: MainTab = .today
    @State private var toast: ToastMessage?
    @State private var activeQuickSheet: QuickPillAction?

    var body: some View {
        @Bindable var observed = store
        TabView(selection: $selection) {
            Tab("今日", systemImage: "sun.horizon.fill", value: MainTab.today) {
                TodayScreen(
                    onOpenSettings: { selection = .settings },
                    onQuickAction: { activeQuickSheet = $0 },
                    onOpenAccumulate: { selection = .accumulate }
                )
            }
            Tab("日历", systemImage: "calendar", value: MainTab.calendar) {
                CalendarScreen(onOpenSettings: { selection = .settings })
            }
            Tab("积攒", systemImage: "sparkles", value: MainTab.accumulate) {
                AccumulateScreen(onOpenSettings: { selection = .settings })
            }
            Tab("洞察", systemImage: "chart.xyaxis.line", value: MainTab.insights) {
                InsightsScreen(onOpenSettings: { selection = .settings })
            }
            Tab("设置", systemImage: "gearshape.fill", value: MainTab.settings) {
                SettingsScreen(showsDismiss: false)
            }
        }
        // 全局悬浮液态玻璃速记胶囊（位于底部标签栏右上方；设置页自动隐去不遮挡列表）
        .overlay(alignment: .bottomTrailing) {
            if selection != .settings {
                QuickActionPill { action in
                    activeQuickSheet = action
                }
                .padding(.trailing, 16)
                .padding(.bottom, 64)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.24), value: selection == .settings)
        .sheet(item: $activeQuickSheet) { action in
            switch action {
            case .event:
                EventEditorSheet(target: .new(on: store.todayKey, reminders: store.document.reminders))
            case .timer:
                LiveTimerSheet()
            case .tracker:
                QuickTrackerPickerSheet()
            case .mood:
                QuickMoodSheet()
            }
        }
        .sheet(isPresented: $observed.needsOnboarding) {
            OnboardingSheet()
                .interactiveDismissDisabled()
        }
        .environment(\.showToast, ShowToastAction { message in
            withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) { toast = message }
        })
        .overlay(alignment: .bottom) {
            if let toast {
                ToastBanner(message: toast)
                    .padding(.bottom, 120)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: toast.id) {
                        try? await Task.sleep(for: .seconds(2.2))
                        withAnimation(.easeOut(duration: 0.25)) { self.toast = nil }
                    }
            }
        }
    }
}

enum MainTab: Hashable {
    case today, calendar, accumulate, insights, settings
}

// MARK: - 3 秒冷启动场景预设

private struct OnboardingSheet: View {
    @Environment(ScheduleStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("欢迎来到日律 · Cadeno")
                        .font(.title2.weight(.bold))
                    Text("选一个最贴近你的生活节奏，3 秒搭好首页。未开启的模块彻底隐藏，随时可在底部「设置 › 模块商店」自由开关。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, 4)

                ForEach(ScenePreset.allCases) { preset in
                    Button {
                        withAnimation(.snappy(duration: 0.3)) {
                            store.completeOnboarding(preset: preset)
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: preset.symbol)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(Color(hexString: preset.colorHex))
                                .frame(width: 46, height: 46)
                                .background(Color(hexString: preset.colorHex).opacity(0.14), in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(preset.title).font(.headline).foregroundStyle(.primary)
                                Text(preset.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
        .background(Palette.canvas)
        .presentationDetents([.large])
    }
}

// MARK: - 轻提示

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    var symbol: String = "checkmark.circle.fill"
}

struct ToastBanner: View {
    let message: ToastMessage

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: message.symbol)
                .foregroundStyle(Palette.brandViolet)
            Text(message.text).font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .floatingPill(interactive: false)
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}

/// 让任意子视图弹提示，不必层层传闭包。
struct ShowToastAction {
    let handler: (ToastMessage) -> Void

    func callAsFunction(_ text: String, symbol: String = "checkmark.circle.fill") {
        handler(ToastMessage(text: text, symbol: symbol))
    }
}

private struct ShowToastKey: EnvironmentKey {
    static let defaultValue = ShowToastAction { _ in }
}

extension EnvironmentValues {
    var showToast: ShowToastAction {
        get { self[ShowToastKey.self] }
        set { self[ShowToastKey.self] = newValue }
    }
}
