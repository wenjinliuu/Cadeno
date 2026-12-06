import SwiftUI
import UserNotifications

@main
struct CadenoApp: App {
    @State private var store = ScheduleStore()
    @State private var preferences = AppPreferences()
    @State private var backups = BackupCenter()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(preferences)
                .environment(backups)
                .environment(\.orbVisualStyle, preferences.orbVisualStyle)
                .environment(\.cardMaterialStyle, preferences.cardMaterialStyle)
                .environment(\.dialSkinID, preferences.dialSkinID)
                .preferredColorScheme(preferences.effectiveColorScheme)
                .tint(Palette.blue)
                .task {
                    UNUserNotificationCenter.current().delegate = ForegroundNotificationDelegate.shared
                    store.load()
                    store.refreshHolidaysIfNeeded()
                    rescheduleReminders()
                }
                // 班表、日程、倒数日、提醒设置改了，提醒跟着重排（停下来半秒后排一次）。
                .onChange(of: store.document) { _, _ in rescheduleReminders() }
        }
        .onChange(of: scenePhase) { _, phase in
            // 回到前台顺手看一眼放假安排有没有更新（最多半天查一次）。
            guard phase != .active else {
                store.refreshHolidaysIfNeeded()
                // 提醒只排未来两周，回到前台往后补
                rescheduleReminders()
                return
            }
            // 退到后台先把未落盘的编辑写下去，再按设置自动备份一份（数据没变不重写）。
            Task { @MainActor in
                store.flush()
                guard phase == .background, !DemoData.isEnabled else { return }
                await backups.autoBackupIfNeeded(store.document)
            }
        }
    }

    @MainActor
    private func rescheduleReminders() {
        guard store.isReady, !DemoData.isEnabled else { return }
        NotificationScheduler.scheduleRebuild(for: store.document)
    }
}

/// 界面偏好。和排班数据分开，落在 UserDefaults。
@MainActor
@Observable
final class AppPreferences {
    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    /// 上次导出备份的时间，超过 14 天在设置页提醒。
    var lastBackupAt: Date? {
        didSet { defaults.set(lastBackupAt?.timeIntervalSince1970 ?? 0, forKey: Keys.lastBackup) }
    }

    // MARK: - 24h 表盘与全站视觉偏好（全部可选）

    var dialArchitecture: DialArchitecture {
        didSet { defaults.set(dialArchitecture.rawValue, forKey: Keys.dialArchitecture) }
    }

    var schemeCOverlapMode: SchemeCOverlapMode {
        didSet { defaults.set(schemeCOverlapMode.rawValue, forKey: Keys.schemeCOverlapMode) }
    }

    var needleTipPillMode: NeedleTipPillMode {
        didSet { defaults.set(needleTipPillMode.rawValue, forKey: Keys.needleTipPillMode) }
    }

    var dialShiftStyle: DialShiftStyle {
        didSet { defaults.set(dialShiftStyle.rawValue, forKey: Keys.dialShiftStyle) }
    }

    var dialCenterMode: DialCenterMode {
        didSet { defaults.set(dialCenterMode.rawValue, forKey: Keys.dialCenterMode) }
    }

    var dialCornerStyle: DialCornerStyle {
        didSet { defaults.set(dialCornerStyle.rawValue, forKey: Keys.dialCornerStyle) }
    }

    var cardMaterialStyle: CardMaterialStyle {
        didSet { defaults.set(cardMaterialStyle.rawValue, forKey: Keys.cardMaterialStyle) }
    }

    var orbVisualStyle: OrbVisualStyle {
        didSet { defaults.set(orbVisualStyle.rawValue, forKey: Keys.orbVisualStyle) }
    }

    var dialSkinID: DialSkinID {
        didSet { defaults.set(dialSkinID.rawValue, forKey: Keys.dialSkinID) }
    }

    /// 5×8 轻记加班折算加班费时的参考时薪（元/小时）。
    var overtimeHourlyRate: Double {
        didSet { defaults.set(overtimeHourlyRate, forKey: Keys.overtimeHourlyRate) }
    }

    /// 日历页视图模式（月历铺满 / 七列周视图）。
    var calendarViewMode: CalendarViewMode {
        didSet { defaults.set(calendarViewMode.rawValue, forKey: Keys.calendarViewMode) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let appearance = "cadeno.appearance"
        static let lastBackup = "cadeno.lastBackupAt"
        static let dialArchitecture = "cadeno.dial.architecture"
        static let schemeCOverlapMode = "cadeno.dial.cOverlap"
        static let needleTipPillMode = "cadeno.dial.needleTip"
        static let dialShiftStyle = "cadeno.dial.shiftStyle"
        static let dialCenterMode = "cadeno.dial.centerMode"
        static let dialCornerStyle = "cadeno.dial.cornerStyle"
        static let cardMaterialStyle = "cadeno.ui.cardMaterial"
        static let orbVisualStyle = "cadeno.ui.orbStyle"
        static let dialSkinID = "cadeno.dial.skin"
        static let overtimeHourlyRate = "cadeno.work.hourlyRate"
        static let calendarViewMode = "cadeno.calendar.viewMode"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        let stamp = defaults.double(forKey: Keys.lastBackup)
        lastBackupAt = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
        dialArchitecture = DialArchitecture(rawValue: defaults.string(forKey: Keys.dialArchitecture) ?? "") ?? .smartThreeLane
        schemeCOverlapMode = SchemeCOverlapMode(rawValue: defaults.string(forKey: Keys.schemeCOverlapMode) ?? "") ?? .thinCompress
        needleTipPillMode = NeedleTipPillMode(rawValue: defaults.string(forKey: Keys.needleTipPillMode) ?? "") ?? .onStop
        dialShiftStyle = DialShiftStyle(rawValue: defaults.string(forKey: Keys.dialShiftStyle) ?? "") ?? .overtimeOnly
        dialCenterMode = DialCenterMode(rawValue: defaults.string(forKey: Keys.dialCenterMode) ?? "") ?? .smartNext
        dialCornerStyle = DialCornerStyle(rawValue: defaults.string(forKey: Keys.dialCornerStyle) ?? "") ?? .liquidGlass
        cardMaterialStyle = CardMaterialStyle(rawValue: defaults.string(forKey: Keys.cardMaterialStyle) ?? "") ?? .liquidGlass
        orbVisualStyle = OrbVisualStyle(rawValue: defaults.string(forKey: Keys.orbVisualStyle) ?? "") ?? .glass
        dialSkinID = DialSkinID(rawValue: defaults.string(forKey: Keys.dialSkinID) ?? "") ?? .nativeLight
        let savedRate = defaults.double(forKey: Keys.overtimeHourlyRate)
        overtimeHourlyRate = savedRate > 0 ? savedRate : 85
        calendarViewMode = CalendarViewMode(rawValue: defaults.string(forKey: Keys.calendarViewMode) ?? "") ?? .month
    }

    var effectiveColorScheme: ColorScheme? {
        if let forced = dialSkinID.forcedColorScheme { return forced }
        return colorScheme
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var daysSinceBackup: Int? {
        guard let lastBackupAt else { return nil }
        return Calendar.current.dateComponents([.day], from: lastBackupAt, to: Date()).day
    }

    var backupNeedsAttention: Bool {
        guard let days = daysSinceBackup else { return true }
        return days >= 14
    }

    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark

        var id: String { rawValue }

        var label: String {
            switch self {
            case .system: "跟随系统"
            case .light: "浅色"
            case .dark: "深色"
            }
        }

        var symbol: String {
            switch self {
            case .system: "circle.lefthalf.filled"
            case .light: "sun.max"
            case .dark: "moon"
            }
        }
    }
}
