import SwiftUI

/// 卡片与浮层的统一封装。
///
/// 页面是纯白 / 纯黑底，内容分成「底 → 卡片 → 格子」三层，靠层次色拉开边界，
/// 而不是靠重阴影堆叠。所有 iOS 26 Liquid Glass 系统 API 集中收口在这个文件里，
/// 页面代码一律调用语义化修饰符。
extension View {

    /// 页面底色。`Form` 默认那层分组灰要先隐掉，否则盖不住。
    func pageBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Palette.grouped)
    }

    /// 卡片：日历页的浮层、统计卡、分组容器。
    ///
    /// 白底上的浅灰块，不描边也不加阴影。
    func card(cornerRadius: CGFloat = 22, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    /// 卡片里的内层面：日历格、指标块。
    func insetSurface(cornerRadius: CGFloat = 14, tint: Color? = nil) -> some View {
        background(
            (tint.map { $0.opacity(0.12) } ?? Palette.inset),
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        )
    }

    /// 浮在内容之上的胶囊：轻提示、悬浮控件。
    func floatingPill(tint: Color? = nil, interactive: Bool = true) -> some View {
        glassEffect(GlassStyle.pill(tint: tint, interactive: interactive), in: Capsule())
    }

    /// 胶囊玻璃：悬浮在内容之上的筛选条、控制按钮与轻提示。
    func glassPill(tint: Color? = nil, interactive: Bool = true) -> some View {
        glassEffect(GlassStyle.pill(tint: tint, interactive: interactive), in: Capsule())
    }

    /// 饱满着色液态玻璃胶囊：用于主强调或选中态交互按钮。
    func glassProminentPill(tint: Color, interactive: Bool = true) -> some View {
        glassEffect(GlassStyle.prominent(tint: tint, interactive: interactive), in: Capsule())
    }

    /// 圆形玻璃：独立悬浮翻月箭头、快捷图标等圆形控件。
    func glassCircle(tint: Color? = nil, interactive: Bool = true) -> some View {
        glassEffect(GlassStyle.pill(tint: tint, interactive: interactive), in: Circle())
    }

    /// 浮在图表、内容上的小卡片：透得见底下的东西。用最通透的 `.clear` 玻璃——
    /// `.regular` 压在白卡片上会自适应变得几乎不透明，看着就是一块白底。
    func glassCard(cornerRadius: CGFloat = 12) -> some View {
        glassEffect(.clear, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    /// 苹果纯原生清透液态玻璃罐边框：只保留边缘一圈可实时采样折射的玻璃环，
    /// 罐内保持完全透明，让球体与笑脸保持通透锐利。
    func jarGlassFrame(cornerRadius: CGFloat, width: CGFloat) -> some View {
        let outline = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return glassEffect(.clear, in: outline)
            .mask(outline.strokeBorder(lineWidth: width).opacity(0.68))
    }

    /// 随用户「卡片材质」偏好自适应的液态玻璃 / 柔和磨砂 / 纯净轻白卡片。
    func cadenoGlassCard(cornerRadius: CGFloat = 22, padding: CGFloat = 14) -> some View {
        modifier(CadenoGlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }

    /// 轻量环境柔光背景（仅在「液态玻璃」与特色皮肤下透出极淡四色光晕，让玻璃高光与折射自然浮现）。
    func cadenoCanvasBackground() -> some View {
        background(CadenoAmbientCanvas().ignoresSafeArea())
    }
}

private struct CadenoGlassCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let padding: CGFloat

    @Environment(\.cardMaterialStyle) private var materialStyle
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                switch materialStyle {
                case .liquidGlass:
                    shape
                        .fill(
                            colorScheme == .dark
                                ? AnyShapeStyle(Color.white.opacity(0.065))
                                : AnyShapeStyle(.ultraThinMaterial)
                        )
                        .overlay(
                            shape.fill(
                                LinearGradient(
                                    colors: colorScheme == .dark
                                        ? [Color.white.opacity(0.09), Color.white.opacity(0.02)]
                                        : [Color.white.opacity(0.68), Color.white.opacity(0.42)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .overlay(
                            shape.strokeBorder(
                                LinearGradient(
                                    colors: colorScheme == .dark
                                        ? [Color.white.opacity(0.22), Color.white.opacity(0.06)]
                                        : [Color.white.opacity(0.95), Color.black.opacity(0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                        )
                        .shadow(
                            color: colorScheme == .dark ? .black.opacity(0.28) : .black.opacity(0.055),
                            radius: colorScheme == .dark ? 14 : 16,
                            y: 6
                        )
                case .softFrost:
                    shape
                        .fill(Palette.card.opacity(colorScheme == .dark ? 0.86 : 0.92))
                        .overlay(
                            shape.strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05), lineWidth: 0.6)
                        )
                case .pureLight:
                    shape
                        .fill(Palette.card)
                }
            }
    }
}

/// 带极淡环境光晕与手账点阵的页面画布（保持表盘区域纯净通透，同时托起液态玻璃高光）。
struct CadenoAmbientCanvas: View {
    @Environment(\.dialSkinID) private var skinID
    @Environment(\.cardMaterialStyle) private var materialStyle
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let spec = skinID.spec
        let auraOpacity: Double = switch materialStyle {
        case .liquidGlass: 1.0
        case .softFrost: 0.42
        case .pureLight: 0.0
        }

        ZStack {
            spec.canvasColor(for: colorScheme)

            if auraOpacity > 0.01 {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    ZStack {
                        RadialGradient(
                            colors: [spec.laneColor(0).opacity(colorScheme == .dark ? 0.14 : 0.09), .clear],
                            center: .center, startRadius: 8, endRadius: w * 0.62
                        )
                        .frame(width: w * 1.1, height: w * 0.9)
                        .position(x: w * 0.12, y: h * 0.14)

                        RadialGradient(
                            colors: [spec.laneColor(1).opacity(colorScheme == .dark ? 0.11 : 0.08), .clear],
                            center: .center, startRadius: 8, endRadius: w * 0.58
                        )
                        .frame(width: w, height: w * 0.9)
                        .position(x: w * 0.90, y: h * 0.24)

                        RadialGradient(
                            colors: [spec.needleBottom.opacity(colorScheme == .dark ? 0.13 : 0.075), .clear],
                            center: .center, startRadius: 8, endRadius: w * 0.58
                        )
                        .frame(width: w, height: w)
                        .position(x: w * 0.16, y: h * 0.68)

                        RadialGradient(
                            colors: [spec.laneColor(2).opacity(colorScheme == .dark ? 0.10 : 0.07), .clear],
                            center: .center, startRadius: 8, endRadius: w * 0.60
                        )
                        .frame(width: w * 1.1, height: w * 0.9)
                        .position(x: w * 0.86, y: h * 0.78)
                    }
                    .opacity(auraOpacity)
                }
            }

            if spec.hasPaperDots {
                Canvas { context, size in
                    let step: CGFloat = 16
                    let dotColor = Color(hexString: "#786040").opacity(0.08)
                    var y: CGFloat = 8
                    while y < size.height {
                        var x: CGFloat = 8
                        while x < size.width {
                            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.4, height: 1.4)), with: .color(dotColor))
                            x += step
                        }
                        y += step
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Glass 配置的集中定义。iOS 26 的 Liquid Glass 系统 API 只出现在这个文件里。
enum GlassStyle {
    static func pill(tint: Color?, interactive: Bool) -> Glass {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint.opacity(0.20)) }
        if interactive { glass = glass.interactive() }
        return glass
    }

    static func prominent(tint: Color, interactive: Bool) -> Glass {
        var glass = Glass.regular.tint(tint)
        if interactive { glass = glass.interactive() }
        return glass
    }
}

/// 一组会互相融合的液态玻璃元素容器。
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 12
    @ViewBuilder var content: Content

    var body: some View {
        GlassEffectContainer(spacing: spacing) {
            content
        }
    }
}

/// 图标按钮的按下即时反馈。
struct PressableIcon: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(.spring(duration: 0.22, bounce: 0), value: configuration.isPressed)
    }
}

/// 设置页圆角方形彩色图标，与 iOS 系统「设置」保持一致的观感。
struct SettingsIcon: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 29

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(tint)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.50, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .accessibilityHidden(true)
    }
}

/// 主操作按钮。
struct ProminentButton: ButtonStyle {
    var tint: Color = Palette.blue

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(tint, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            // 按下即反馈，临界阻尼、不过冲
            .animation(.spring(response: 0.3, dampingFraction: 1), value: configuration.isPressed)
    }
}

/// 次级操作按钮：淡色底 + 强调色文字。
struct SecondaryButton: ButtonStyle {
    var tint: Color = Palette.blue

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(tint.opacity(configuration.isPressed ? 0.24 : 0.14), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 1), value: configuration.isPressed)
    }
}

/// 分区标题。
struct SectionHeader: View {
    let title: String
    var eyebrow: String?
    var badge: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                if let eyebrow {
                    Text(eyebrow)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text(title).font(.headline)
            }
            Spacer(minLength: 12)
            if let badge {
                Text(badge)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Palette.inset, in: Capsule())
            }
        }
    }
}

/// 统计数字块。
struct MetricTile: View {
    let label: String
    let value: String
    var detail: String?
    var tint: Color = Palette.blue
    var symbol: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tint)
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(tint)
                .contentTransition(.numericText())
                .monospacedDigit()
            if let detail {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .insetSurface(cornerRadius: 16, tint: tint)
    }
}

/// 班次色球。
struct ShiftOrb: View {
    let shift: ShiftDefinition
    var size: CGFloat = 38

    var body: some View {
        Text(shift.shortName)
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundStyle(shift.inkOnTint)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 2)
            .frame(width: size, height: size)
            .background(shift.tint, in: Circle())
    }
}

/// 标签小胶囊。
struct TagChip: View {
    let tag: DutyTag
    var body: some View {
        Text(tag.shortName)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tag.tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tag.tint.opacity(0.16), in: Capsule())
    }
}
