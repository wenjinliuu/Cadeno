import SwiftUI

// MARK: - 24h 表盘与全站视觉可选项（全部保留为 UserDefaults 偏好，零侵入排班文档协议）

/// 首页 24 小时表盘三大架构（三套全部保留，用户可在设置与表盘工坊自由切换）。
enum DialArchitecture: String, CaseIterable, Identifiable, Codable, Sendable {
    /// 方案 A · 智能三泳道（默认主力，蓝/绿/珊瑚橙三环自动防重叠着色）
    case smartThreeLane
    /// 方案 B · 双核日程 + 习惯星轨（外 2 环日程，内 1 绿环专放习惯珠与计时弧）
    case dualAndHabitStar
    /// 方案 C · 单主宽环分栏（1 条宽玻璃环径向分栏，净空最大，适合 Pro 皮肤）
    case singleWideRing

    var id: String { rawValue }

    var shortCode: String {
        switch self {
        case .smartThreeLane: return "A"
        case .dualAndHabitStar: return "B"
        case .singleWideRing: return "C"
        }
    }

    var title: String {
        switch self {
        case .smartThreeLane: return "方案 A · 智能三泳道"
        case .dualAndHabitStar: return "方案 B · 双核+习惯星轨"
        case .singleWideRing: return "方案 C · 单主宽环分栏"
        }
    }

    var shortTitle: String {
        switch self {
        case .smartThreeLane: return "智能三泳道"
        case .dualAndHabitStar: return "双核+星轨"
        case .singleWideRing: return "单主宽环"
        }
    }

    var subtitle: String {
        switch self {
        case .smartThreeLane: return "3 条图标同色环全给时间块，交叉重叠自动错层；习惯退为内缘微珠"
        case .dualAndHabitStar: return "外 2 环防重叠日程，内 1 绿环专放习惯珠与计时弧，语义清晰"
        case .singleWideRing: return "1 条宽玻璃主环径向分栏，中央超大净空，配皮肤极佳"
        }
    }

    var badge: String {
        switch self {
        case .smartThreeLane: return "默认主力"
        case .dualAndHabitStar: return "语义分区"
        case .singleWideRing: return "进阶/皮肤"
        }
    }
}

/// 方案 C（单主宽环）并发重叠超过 3 条时的降级展示策略。
enum SchemeCOverlapMode: String, CaseIterable, Identifiable, Codable, Sendable {
    /// 4–6 条并发自动收细为精密彩线，超过 6 条折叠为 +N 气泡
    case thinCompress
    /// 固定上限 3 道饱满胶囊，第 4 条起折叠为 +N 气泡
    case capThree

    var id: String { rawValue }

    var label: String {
        switch self {
        case .thinCompress: return "细线压缩（最多 6 道 +N）"
        case .capThree: return "上限 3 道 + 溢出角标"
        }
    }

    var shortLabel: String {
        switch self {
        case .thinCompress: return "细线压缩 ≤6道"
        case .capThree: return "上限 3 道 +N"
        }
    }

    var maxColumns: Int {
        switch self {
        case .thinCompress: return 6
        case .capThree: return 3
        }
    }
}

/// 紫色玻璃指针停驻时，针尖外侧液态玻璃快捷新建浮窗的触发方式。
enum NeedleTipPillMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case onStop
    case onRelease
    case off

    var id: String { rawValue }

    var label: String {
        switch self {
        case .onStop: return "停驻自动弹出"
        case .onRelease: return "仅松手弹出"
        case .off: return "关闭外浮窗"
        }
    }
}

/// 排班 / 作息在 24h 表盘上的视觉权重（不强制占粗主环）。
enum DialShiftStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    /// 普通 5×8 推荐：隐藏常规上班段，仅把加班点亮为外缘琥珀延伸弧
    case overtimeOnly
    /// 倒班推荐：外缘 4pt 极细色带
    case thinRim
    /// 底层柔和昼夜浅扇区底光
    case sectorWash
    /// 彻底隐藏
    case hidden

    var id: String { rawValue }

    var label: String {
        switch self {
        case .overtimeOnly: return "仅显加班段"
        case .thinRim: return "极细外缘色带"
        case .sectorWash: return "浅色扇区底光"
        case .hidden: return "彻底隐藏"
        }
    }
}

/// 表盘圆心读数模式（空闲时轻点圆心可直接轮换）。
enum DialCenterMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case smartNext
    case remaining
    case minimalClock

    var id: String { rawValue }

    var label: String {
        switch self {
        case .smartNext: return "智能下一件"
        case .remaining: return "当前剩余"
        case .minimalClock: return "极简时钟"
        }
    }

    func next() -> DialCenterMode {
        switch self {
        case .smartNext: return .remaining
        case .remaining: return .minimalClock
        case .minimalClock: return .smartNext
        }
    }
}

/// 表盘四角外围微组件样式。
enum DialCornerStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case liquidGlass
    case plain
    case hidden

    var id: String { rawValue }

    var label: String {
        switch self {
        case .liquidGlass: return "悬浮液态玻璃"
        case .plain: return "无框贴角极简"
        case .hidden: return "隐藏四角"
        }
    }
}

/// 首页快捷卡片与角标玻璃材质。
enum CardMaterialStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case liquidGlass
    case softFrost
    case pureLight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .liquidGlass: return "液态玻璃"
        case .softFrost: return "柔和磨砂"
        case .pureLight: return "纯净轻白"
        }
    }
}

/// 重绘后的心情球与习惯矢量球风格（跨 5 页与物理玻璃罐联动）。
enum OrbVisualStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    /// 清透琉璃微颜（光学焦散底光 + 柔和深色微表情 + 微腮红）
    case glass
    /// 丝绒柔光潮玩（柔雾缎面 3D + 治愈微表情）
    case clay
    /// 极简情绪色珠（去卡通五官，How We Feel 灵感抽象几何符号）
    case minimal

    var id: String { rawValue }

    var label: String {
        switch self {
        case .glass: return "琉璃微颜"
        case .clay: return "丝绒潮玩"
        case .minimal: return "极简色珠"
        }
    }

    var caption: String {
        switch self {
        case .glass: return "光学焦散底光 + 柔和微表情，晶莹通透"
        case .clay: return "缎面柔雾 3D 球体，温暖治愈手账感"
        case .minimal: return "去卡通五官，细腻抽象几何符号"
        }
    }
}

/// 日历主页面视图模式（月历铺满 ⇄ 完整七列周视图）。
enum CalendarViewMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case month
    case week

    var id: String { rawValue }

    var label: String {
        switch self {
        case .month: return "月"
        case .week: return "周"
        }
    }
}

/// 24h 表盘与氛围皮肤（6 套全部内置可选）。
enum DialSkinID: String, CaseIterable, Identifiable, Codable, Sendable {
    case nativeLight
    case deepSpace
    case chronoTi
    case solarAura
    case morandiJelly
    case inkPaper

    var id: String { rawValue }

    var name: String {
        switch self {
        case .nativeLight: return "日律原生"
        case .deepSpace: return "静谧深空"
        case .chronoTi: return "精密腕表"
        case .solarAura: return "昼夜极光"
        case .morandiJelly: return "奶油果冻"
        case .inkPaper: return "手账纸感"
        }
    }

    var isProPreview: Bool {
        switch self {
        case .nativeLight, .deepSpace: return false
        case .chronoTi, .solarAura, .morandiJelly, .inkPaper: return true
        }
    }

    /// 强特征皮肤的配色偏好；`.nativeLight` 始终尊重系统 / 外观设置。
    var forcedColorScheme: ColorScheme? {
        switch self {
        case .nativeLight: return nil
        case .deepSpace, .chronoTi: return .dark
        case .solarAura, .morandiJelly, .inkPaper: return .light
        }
    }

    var spec: DialSkinSpec {
        switch self {
        case .nativeLight:
            return DialSkinSpec(
                laneHexes: ("#2FA4FF", "#32D583", "#FF6F47"),
                needleHexes: ("#A78BFA", "#7C3AED"),
                canvasLightHex: "#FFFFFF",
                canvasDarkHex: "#000000",
                tickAccentHex: nil,
                hasChronoTicks: false,
                hasAuraRing: false,
                hasPaperDots: false,
                swatchHexes: ["#FFFFFF", "#2FA4FF", "#32D583", "#FF6F47"]
            )
        case .deepSpace:
            return DialSkinSpec(
                laneHexes: ("#38B2FF", "#3BE08E", "#FF7E5A"),
                needleHexes: ("#C4B5FD", "#8B5CF6"),
                canvasLightHex: "#0D1018",
                canvasDarkHex: "#0D1018",
                tickAccentHex: nil,
                hasChronoTicks: false,
                hasAuraRing: false,
                hasPaperDots: false,
                swatchHexes: ["#0C101B", "#2FA4FF", "#32D583"]
            )
        case .chronoTi:
            return DialSkinSpec(
                laneHexes: ("#5FA8FF", "#58D69B", "#F08C5A"),
                needleHexes: ("#F5DEB3", "#C99B53"),
                canvasLightHex: "#14151A",
                canvasDarkHex: "#14151A",
                tickAccentHex: "#DABC88",
                hasChronoTicks: true,
                hasAuraRing: false,
                hasPaperDots: false,
                swatchHexes: ["#18191F", "#3A352C", "#D4B483"]
            )
        case .solarAura:
            return DialSkinSpec(
                laneHexes: ("#2FA4FF", "#22C987", "#FF6F47"),
                needleHexes: ("#A78BFA", "#6D28D9"),
                canvasLightHex: "#F9FAFF",
                canvasDarkHex: "#101322",
                tickAccentHex: nil,
                hasChronoTicks: false,
                hasAuraRing: true,
                hasPaperDots: false,
                swatchHexes: ["#FDE68A", "#A7F3D0", "#A5B4FC", "#F9A8D4"]
            )
        case .morandiJelly:
            return DialSkinSpec(
                laneHexes: ("#6EB8EC", "#6ED2A8", "#FF9888"),
                needleHexes: ("#C0A2F8", "#9573EC"),
                canvasLightHex: "#FFFAF7",
                canvasDarkHex: "#1A1513",
                tickAccentHex: nil,
                hasChronoTicks: false,
                hasAuraRing: false,
                hasPaperDots: false,
                swatchHexes: ["#FFF6F0", "#93D5F6", "#9CE0C2", "#FFB3A7"]
            )
        case .inkPaper:
            return DialSkinSpec(
                laneHexes: ("#3D7AA6", "#46966E", "#D16343"),
                needleHexes: ("#8C73B8", "#5E458C"),
                canvasLightHex: "#F7F2E8",
                canvasDarkHex: "#191612",
                tickAccentHex: "#5D5549",
                hasChronoTicks: true,
                hasAuraRing: false,
                hasPaperDots: true,
                swatchHexes: ["#F6F1E6", "#3E6B89", "#4B8F6D", "#C85A3A"]
            )
        }
    }
}

struct DialSkinSpec: Sendable {
    let laneHexes: (String, String, String)
    let needleHexes: (String, String)
    let canvasLightHex: String
    let canvasDarkHex: String
    let tickAccentHex: String?
    let hasChronoTicks: Bool
    let hasAuraRing: Bool
    let hasPaperDots: Bool
    let swatchHexes: [String]

    func laneHex(_ index: Int) -> String {
        switch index % 3 {
        case 0: return laneHexes.0
        case 1: return laneHexes.1
        default: return laneHexes.2
        }
    }

    func laneColor(_ index: Int) -> Color {
        Color(hexString: laneHex(index))
    }

    var needleTop: Color { Color(hexString: needleHexes.0) }
    var needleBottom: Color { Color(hexString: needleHexes.1) }

    func canvasColor(for colorScheme: ColorScheme) -> Color {
        Color(hexString: colorScheme == .dark ? canvasDarkHex : canvasLightHex)
    }
}

// MARK: - SwiftUI Environment 注入（默认安全值保证预览与快照测试免注入可运行）

private struct OrbVisualStyleKey: EnvironmentKey {
    static let defaultValue: OrbVisualStyle = .glass
}

private struct CardMaterialStyleKey: EnvironmentKey {
    static let defaultValue: CardMaterialStyle = .liquidGlass
}

private struct DialSkinIDKey: EnvironmentKey {
    static let defaultValue: DialSkinID = .nativeLight
}

extension EnvironmentValues {
    var orbVisualStyle: OrbVisualStyle {
        get { self[OrbVisualStyleKey.self] }
        set { self[OrbVisualStyleKey.self] = newValue }
    }

    var cardMaterialStyle: CardMaterialStyle {
        get { self[CardMaterialStyleKey.self] }
        set { self[CardMaterialStyleKey.self] = newValue }
    }

    var dialSkinID: DialSkinID {
        get { self[DialSkinIDKey.self] }
        set { self[DialSkinIDKey.self] = newValue }
    }
}
