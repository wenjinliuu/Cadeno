import SwiftUI

// MARK: - 重绘心情球与习惯矢量球（3 套可选风格：清透琉璃微颜 / 丝绒柔光潮玩 / 极简情绪色珠）

private struct MoodOrbPalette {
    let hi: Color
    let mid: Color
    let deep: Color
    let edge: Color
    let rim: Color
    let caustic: Color
    let ink: Color
    let blush: Color
    let clayHi: Color
    let clayMid: Color
    let clayDeep: Color
    let clayBounce: Color
    let minA: Color
    let minB: Color
    let minC: Color

    static func forMood(_ mood: MoodLevel) -> MoodOrbPalette {
        switch mood {
        case .radiant:
            return MoodOrbPalette(
                hi: Color(hexString: "#FFF8D6"), mid: Color(hexString: "#FFD466"),
                deep: Color(hexString: "#F59316"), edge: Color(hexString: "#CC6B00"),
                rim: Color(hexString: "#FFEAA3"), caustic: Color(hexString: "#FFF5C2"),
                ink: Color(hexString: "#6B3800"), blush: Color(hexString: "#FF5E3A"),
                clayHi: Color(hexString: "#FFEAB0"), clayMid: Color(hexString: "#FFC94D"),
                clayDeep: Color(hexString: "#E8921F"), clayBounce: Color(hexString: "#FFE3A3"),
                minA: Color(hexString: "#FFE999"), minB: Color(hexString: "#FFB636"), minC: Color(hexString: "#FF8624")
            )
        case .calm:
            return MoodOrbPalette(
                hi: Color(hexString: "#E4FFF1"), mid: Color(hexString: "#6AEAA9"),
                deep: Color(hexString: "#17B96D"), edge: Color(hexString: "#0B7D48"),
                rim: Color(hexString: "#BFFFE0"), caustic: Color(hexString: "#D6FFEB"),
                ink: Color(hexString: "#0B4D2E"), blush: Color(hexString: "#FF8A7A"),
                clayHi: Color(hexString: "#C7FBE0"), clayMid: Color(hexString: "#5CE09B"),
                clayDeep: Color(hexString: "#20B36B"), clayBounce: Color(hexString: "#B2F5D4"),
                minA: Color(hexString: "#A9F9CF"), minB: Color(hexString: "#34D88A"), minC: Color(hexString: "#0FA968")
            )
        case .okay:
            return MoodOrbPalette(
                hi: Color(hexString: "#E8F6FF"), mid: Color(hexString: "#7FCBFF"),
                deep: Color(hexString: "#248AF0"), edge: Color(hexString: "#115CAD"),
                rim: Color(hexString: "#C7E8FF"), caustic: Color(hexString: "#DCF2FF"),
                ink: Color(hexString: "#0D3E73"), blush: Color(hexString: "#FF91A4"),
                clayHi: Color(hexString: "#CCE9FF"), clayMid: Color(hexString: "#6CC0FF"),
                clayDeep: Color(hexString: "#2A88E5"), clayBounce: Color(hexString: "#B8E0FF"),
                minA: Color(hexString: "#B0E0FF"), minB: Color(hexString: "#42ABFF"), minC: Color(hexString: "#1E7BE0")
            )
        case .tired:
            return MoodOrbPalette(
                hi: Color(hexString: "#F3EEFF"), mid: Color(hexString: "#C5B0FF"),
                deep: Color(hexString: "#7A59EC"), edge: Color(hexString: "#4C2FB3"),
                rim: Color(hexString: "#E0D4FF"), caustic: Color(hexString: "#ECE4FF"),
                ink: Color(hexString: "#331D70"), blush: Color(hexString: "#F48FB1"),
                clayHi: Color(hexString: "#E3D7FF"), clayMid: Color(hexString: "#B59BFF"),
                clayDeep: Color(hexString: "#7C5CE0"), clayBounce: Color(hexString: "#D6C8FF"),
                minA: Color(hexString: "#D9C9FF"), minB: Color(hexString: "#9B7EFF"), minC: Color(hexString: "#6C4CE0")
            )
        case .low:
            return MoodOrbPalette(
                hi: Color(hexString: "#FFECEF"), mid: Color(hexString: "#FFA4B2"),
                deep: Color(hexString: "#E84D67"), edge: Color(hexString: "#A8243C"),
                rim: Color(hexString: "#FFD1D9"), caustic: Color(hexString: "#FFE2E7"),
                ink: Color(hexString: "#661526"), blush: Color(hexString: "#FF5470"),
                clayHi: Color(hexString: "#FFD4DC"), clayMid: Color(hexString: "#FF94A5"),
                clayDeep: Color(hexString: "#E0526B"), clayBounce: Color(hexString: "#FFC4CF"),
                minA: Color(hexString: "#FFC4CE"), minB: Color(hexString: "#FF7088"), minC: Color(hexString: "#E04260")
            )
        }
    }
}

/// 重绘后的矢量心情球：默认自动跟随全局 `\.orbVisualStyle`（也可传 `style` 强制预览对比）。
struct MoodSmileyOrb: View {
    let mood: MoodLevel
    var size: CGFloat = 40
    var showShadow: Bool = false
    var style: OrbVisualStyle? = nil

    @Environment(\.orbVisualStyle) private var envStyle

    private var activeStyle: OrbVisualStyle { style ?? envStyle }

    var body: some View {
        let p = MoodOrbPalette.forMood(mood)
        Group {
            switch activeStyle {
            case .glass:
                glassBody(p)
            case .clay:
                clayBody(p)
            case .minimal:
                minimalBody(p)
            }
        }
        .frame(width: size, height: size)
        .shadow(
            color: showShadow ? p.deep.opacity(0.28) : p.deep.opacity(0.14),
            radius: showShadow ? size * 0.16 : size * 0.05,
            y: showShadow ? size * 0.07 : size * 0.025
        )
        .accessibilityHidden(true)
    }

    private func glassBody(_ p: MoodOrbPalette) -> some View {
        ZStack {
            // 1. 光学琉璃球体渐变（带边缘菲涅尔压暗）
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: p.hi, location: 0.0),
                            .init(color: p.mid, location: 0.44),
                            .init(color: p.deep, location: 0.86),
                            .init(color: p.edge, location: 1.0),
                        ],
                        center: UnitPoint(x: 0.35, y: 0.24),
                        startRadius: size * 0.02,
                        endRadius: size * 0.68
                    )
                )

            // 2. 底部光学焦散折射光（弹珠汽水般通透发光感）
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: p.caustic.opacity(0.86), location: 0.0),
                            .init(color: p.mid.opacity(0.22), location: 0.56),
                            .init(color: p.deep.opacity(0.0), location: 1.0),
                        ],
                        center: UnitPoint(x: 0.54, y: 0.82),
                        startRadius: 0,
                        endRadius: size * 0.44
                    )
                )

            Ellipse()
                .fill(Color.white.opacity(0.28))
                .frame(width: size * 0.44, height: size * 0.18)
                .offset(x: size * 0.02, y: size * 0.29)

            // 3. 悬浮在玻璃球内的精致深色微表情 + 微腮红
            MoodFaceCanvas(mood: mood, ink: p.ink, blush: p.blush, isClay: false)
                .opacity(0.93)

            // 4. 球面前层柔白镜面罩光（让表情像真的封在水晶珠里）
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.68), .white.opacity(0.08), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.62, height: size * 0.36)
                .offset(x: -size * 0.03, y: -size * 0.23)

            // 5. 左上锐利弯月高光 + 次级光点
            Ellipse()
                .fill(Color.white.opacity(0.84))
                .frame(width: size * 0.21, height: size * 0.10)
                .rotationEffect(.degrees(-29))
                .offset(x: -size * 0.165, y: -size * 0.265)

            Circle()
                .fill(Color.white.opacity(0.72))
                .frame(width: max(1.2, size * 0.048), height: max(1.2, size * 0.048))
                .offset(x: -size * 0.265, y: -size * 0.16)

            // 6. 菲涅尔外缘高光描边
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.92), .white.opacity(0.16), p.rim.opacity(0.74)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.8, size * 0.024)
                )
        }
    }

    private func clayBody(_ p: MoodOrbPalette) -> some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: p.clayHi, location: 0.0),
                            .init(color: p.clayMid, location: 0.48),
                            .init(color: p.clayDeep, location: 1.0),
                        ],
                        center: UnitPoint(x: 0.38, y: 0.26),
                        startRadius: size * 0.03,
                        endRadius: size * 0.68
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [p.clayBounce.opacity(0.55), .clear],
                        center: UnitPoint(x: 0.5, y: 0.88),
                        startRadius: 0,
                        endRadius: size * 0.48
                    )
                )

            Ellipse()
                .fill(Color.white.opacity(0.32))
                .frame(width: size * 0.38, height: size * 0.20)
                .rotationEffect(.degrees(-14))
                .offset(x: -size * 0.12, y: -size * 0.26)

            Circle()
                .strokeBorder(Color.white.opacity(0.45), lineWidth: max(0.7, size * 0.018))

            MoodFaceCanvas(mood: mood, ink: p.ink, blush: p.blush, isClay: true)
        }
    }

    private func minimalBody(_ p: MoodOrbPalette) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: p.minA, location: 0.0),
                            .init(color: p.minB, location: 0.48),
                            .init(color: p.minC, location: 1.0),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.56), .clear],
                        center: UnitPoint(x: 0.32, y: 0.22),
                        startRadius: 0,
                        endRadius: size * 0.52
                    )
                )

            MinimalMoodGlyphCanvas(mood: mood, size: size)

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.88), .white.opacity(0.14), .white.opacity(0.46)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.8, size * 0.022)
                )
        }
    }
}

/// 精致深色微表情绘制层（含眸光高光点与柔和椭圆形腮红，彻底告别生硬粗白线）。
struct MoodFaceCanvas: View {
    let mood: MoodLevel
    var ink: Color = Color(hexString: "#0B4D2E")
    var blush: Color = Color(hexString: "#FF8A7A")
    var isClay: Bool = false

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let blushOp: Double = isClay ? 0.44 : 0.34

            func drawBlush(cxLeft: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat, mult: Double = 1.0) {
                let left = CGRect(x: (cxLeft - rx) * w, y: (cy - ry) * h, width: rx * 2 * w, height: ry * 2 * h)
                let right = CGRect(x: (1 - cxLeft - rx) * w, y: (cy - ry) * h, width: rx * 2 * w, height: ry * 2 * h)
                context.fill(Path(ellipseIn: left), with: .color(blush.opacity(blushOp * mult)))
                context.fill(Path(ellipseIn: right), with: .color(blush.opacity(blushOp * mult)))
            }

            func drawEyeWithCatchlight(cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat, secondDot: Bool = false) {
                let rect = CGRect(x: (cx - rx) * w, y: (cy - ry) * h, width: rx * 2 * w, height: ry * 2 * h)
                context.fill(Path(ellipseIn: rect), with: .color(ink))
                let cr = max(0.6, w * 0.013)
                let cRect = CGRect(x: (cx - 0.013) * w - cr, y: (cy - 0.018) * h - cr, width: cr * 2, height: cr * 2)
                context.fill(Path(ellipseIn: cRect), with: .color(.white.opacity(0.92)))
                if secondDot {
                    let sr = max(0.4, w * 0.0075)
                    let sRect = CGRect(x: (cx + 0.013) * w - sr, y: (cy + 0.016) * h - sr, width: sr * 2, height: sr * 2)
                    context.fill(Path(ellipseIn: sRect), with: .color(.white.opacity(0.75)))
                }
            }

            switch mood {
            case .radiant:
                drawBlush(cxLeft: 0.265, cy: 0.545, rx: 0.072, ry: 0.041)
                let eyeStyle = StrokeStyle(lineWidth: max(1.1, w * 0.041), lineCap: .round, lineJoin: .round)
                var lEye = Path()
                lEye.move(to: CGPoint(x: w * 0.305, y: h * 0.465))
                lEye.addQuadCurve(to: CGPoint(x: w * 0.418, y: h * 0.465), control: CGPoint(x: w * 0.362, y: h * 0.385))
                context.stroke(lEye, with: .color(ink), style: eyeStyle)

                var rEye = Path()
                rEye.move(to: CGPoint(x: w * 0.582, y: h * 0.465))
                rEye.addQuadCurve(to: CGPoint(x: w * 0.695, y: h * 0.465), control: CGPoint(x: w * 0.638, y: h * 0.385))
                context.stroke(rEye, with: .color(ink), style: eyeStyle)

                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.395, y: h * 0.56))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.605, y: h * 0.56), control: CGPoint(x: w * 0.50, y: h * 0.70))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.395, y: h * 0.56), control: CGPoint(x: w * 0.50, y: h * 0.582))
                mouth.closeSubpath()
                context.fill(mouth, with: .color(ink.opacity(0.90)))

                var tongue = Path()
                tongue.move(to: CGPoint(x: w * 0.445, y: h * 0.618))
                tongue.addQuadCurve(to: CGPoint(x: w * 0.555, y: h * 0.618), control: CGPoint(x: w * 0.50, y: h * 0.665))
                tongue.addQuadCurve(to: CGPoint(x: w * 0.445, y: h * 0.618), control: CGPoint(x: w * 0.50, y: h * 0.602))
                tongue.closeSubpath()
                context.fill(tongue, with: .color(blush.opacity(0.72)))

            case .calm:
                drawBlush(cxLeft: 0.27, cy: 0.555, rx: 0.064, ry: 0.035, mult: 0.78)
                drawEyeWithCatchlight(cx: 0.362, cy: 0.462, rx: 0.036, ry: 0.044)
                drawEyeWithCatchlight(cx: 0.638, cy: 0.462, rx: 0.036, ry: 0.044)
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.412, y: h * 0.575))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.588, y: h * 0.575), control: CGPoint(x: w * 0.50, y: h * 0.652))
                context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: max(1.0, w * 0.037), lineCap: .round))

            case .okay:
                drawBlush(cxLeft: 0.275, cy: 0.555, rx: 0.056, ry: 0.031, mult: 0.62)
                drawEyeWithCatchlight(cx: 0.365, cy: 0.475, rx: 0.034, ry: 0.039)
                drawEyeWithCatchlight(cx: 0.635, cy: 0.475, rx: 0.034, ry: 0.039)
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.43, y: h * 0.595))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.57, y: h * 0.595), control: CGPoint(x: w * 0.50, y: h * 0.62))
                context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: max(1.0, w * 0.035), lineCap: .round))

            case .tired:
                drawBlush(cxLeft: 0.27, cy: 0.555, rx: 0.062, ry: 0.034, mult: 0.70)
                let eyeStyle = StrokeStyle(lineWidth: max(1.0, w * 0.037), lineCap: .round)
                var lEye = Path()
                lEye.move(to: CGPoint(x: w * 0.305, y: h * 0.472))
                lEye.addQuadCurve(to: CGPoint(x: w * 0.42, y: h * 0.472), control: CGPoint(x: w * 0.362, y: h * 0.53))
                context.stroke(lEye, with: .color(ink), style: eyeStyle)

                var rEye = Path()
                rEye.move(to: CGPoint(x: w * 0.58, y: h * 0.472))
                rEye.addQuadCurve(to: CGPoint(x: w * 0.695, y: h * 0.472), control: CGPoint(x: w * 0.638, y: h * 0.53))
                context.stroke(rEye, with: .color(ink), style: eyeStyle)

                let mRect = CGRect(x: w * 0.46, y: h * 0.577, width: w * 0.08, height: h * 0.062)
                context.fill(Path(ellipseIn: mRect), with: .color(ink.opacity(0.78)))
                let hiRect = CGRect(x: w * 0.482, y: h * 0.592, width: w * 0.036, height: h * 0.024)
                context.fill(Path(ellipseIn: hiRect), with: .color(.white.opacity(0.24)))

            case .low:
                drawBlush(cxLeft: 0.275, cy: 0.56, rx: 0.060, ry: 0.033, mult: 0.75)
                let browStyle = StrokeStyle(lineWidth: max(0.85, w * 0.028), lineCap: .round)
                var lBrow = Path()
                lBrow.move(to: CGPoint(x: w * 0.305, y: h * 0.392))
                lBrow.addQuadCurve(to: CGPoint(x: w * 0.405, y: h * 0.358), control: CGPoint(x: w * 0.358, y: h * 0.382))
                context.stroke(lBrow, with: .color(ink.opacity(0.70)), style: browStyle)

                var rBrow = Path()
                rBrow.move(to: CGPoint(x: w * 0.695, y: h * 0.392))
                rBrow.addQuadCurve(to: CGPoint(x: w * 0.595, y: h * 0.358), control: CGPoint(x: w * 0.642, y: h * 0.382))
                context.stroke(rBrow, with: .color(ink.opacity(0.70)), style: browStyle)

                drawEyeWithCatchlight(cx: 0.365, cy: 0.485, rx: 0.037, ry: 0.042, secondDot: true)
                drawEyeWithCatchlight(cx: 0.635, cy: 0.485, rx: 0.037, ry: 0.042, secondDot: true)

                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.428, y: h * 0.626))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.572, y: h * 0.626), control: CGPoint(x: w * 0.50, y: h * 0.566))
                context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: max(1.0, w * 0.035), lineCap: .round))
            }
        }
    }
}

/// 风格 3（极简情绪色珠）的抽象几何情绪符号。
private struct MinimalMoodGlyphCanvas: View {
    let mood: MoodLevel
    let size: CGFloat

    var body: some View {
        switch mood {
        case .tired:
            Image(systemName: "moon.fill")
                .font(.system(size: max(7, size * 0.38), weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.92))
        case .low:
            Image(systemName: "drop")
                .font(.system(size: max(7, size * 0.38), weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.92))
        case .radiant, .calm, .okay:
            Canvas { context, sz in
                let w = sz.width
                let h = sz.height
                let white = Color.white

                switch mood {
                case .radiant:
                    var spark = Path()
                    spark.move(to: CGPoint(x: w * 0.50, y: h * 0.27))
                    spark.addCurve(to: CGPoint(x: w * 0.73, y: h * 0.50),
                                   control1: CGPoint(x: w * 0.52, y: h * 0.41),
                                   control2: CGPoint(x: w * 0.59, y: h * 0.48))
                    spark.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.73),
                                   control1: CGPoint(x: w * 0.59, y: h * 0.52),
                                   control2: CGPoint(x: w * 0.52, y: h * 0.59))
                    spark.addCurve(to: CGPoint(x: w * 0.27, y: h * 0.50),
                                   control1: CGPoint(x: w * 0.48, y: h * 0.59),
                                   control2: CGPoint(x: w * 0.41, y: h * 0.52))
                    spark.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.27),
                                   control1: CGPoint(x: w * 0.41, y: h * 0.48),
                                   control2: CGPoint(x: w * 0.48, y: h * 0.41))
                    spark.closeSubpath()
                    context.fill(spark, with: .color(white.opacity(0.92)))

                case .calm:
                    var wave1 = Path()
                    wave1.move(to: CGPoint(x: w * 0.27, y: h * 0.45))
                    wave1.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.45), control: CGPoint(x: w * 0.385, y: h * 0.355))
                    wave1.addQuadCurve(to: CGPoint(x: w * 0.73, y: h * 0.45), control: CGPoint(x: w * 0.615, y: h * 0.545))
                    context.stroke(wave1, with: .color(white.opacity(0.92)),
                                   style: StrokeStyle(lineWidth: max(1.2, w * 0.044), lineCap: .round))

                    var wave2 = Path()
                    wave2.move(to: CGPoint(x: w * 0.31, y: h * 0.58))
                    wave2.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.58), control: CGPoint(x: w * 0.405, y: h * 0.51))
                    wave2.addQuadCurve(to: CGPoint(x: w * 0.69, y: h * 0.58), control: CGPoint(x: w * 0.595, y: h * 0.65))
                    context.stroke(wave2, with: .color(white.opacity(0.70)),
                                   style: StrokeStyle(lineWidth: max(1.1, w * 0.040), lineCap: .round))

                case .okay:
                    let ring = Path(ellipseIn: CGRect(x: w * 0.34, y: h * 0.34, width: w * 0.32, height: h * 0.32))
                    context.stroke(ring, with: .color(white.opacity(0.86)), lineWidth: max(1.2, w * 0.044))
                    let dot = Path(ellipseIn: CGRect(x: w * 0.452, y: h * 0.452, width: w * 0.096, height: h * 0.096))
                    context.fill(dot, with: .color(white.opacity(0.95)))

                case .tired, .low:
                    break
                }
            }
        }
    }
}

/// 习惯与追踪器对应的光学矢量玻璃球（与 `MoodSmileyOrb` 同源三套风格，统一线宽 SF Symbols）。
struct TrackerOrbView: View {
    let colorHex: String
    let symbol: String
    var size: CGFloat = 40
    var style: OrbVisualStyle? = nil

    @Environment(\.orbVisualStyle) private var envStyle

    private var activeStyle: OrbVisualStyle { style ?? envStyle }

    var body: some View {
        let base = Color(hexString: colorHex)
        let hi = Color(hexString: ColorMath.at(colorHex, lightness: 0.92))
        let mid = Color(hexString: ColorMath.at(colorHex, lightness: 0.72))
        let deep = Color(hexString: ColorMath.at(colorHex, lightness: 0.52))
        let edge = Color(hexString: ColorMath.at(colorHex, lightness: 0.38))
        let caustic = Color(hexString: ColorMath.at(colorHex, lightness: 0.88))

        ZStack {
            switch activeStyle {
            case .glass:
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: hi, location: 0.0),
                                .init(color: mid, location: 0.42),
                                .init(color: deep, location: 0.85),
                                .init(color: edge, location: 1.0),
                            ],
                            center: UnitPoint(x: 0.34, y: 0.22),
                            startRadius: size * 0.02,
                            endRadius: size * 0.70
                        )
                    )
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [caustic.opacity(0.80), .clear],
                            center: UnitPoint(x: 0.55, y: 0.82),
                            startRadius: 0,
                            endRadius: size * 0.44
                        )
                    )
                Image(systemName: symbol)
                    .font(.system(size: max(8, size * 0.40), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.96))
                    .shadow(color: edge.opacity(0.32), radius: 1.5, y: 0.8)
                    .offset(y: size * 0.015)

                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.64), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.60, height: size * 0.32)
                    .offset(x: -size * 0.03, y: -size * 0.24)

                Ellipse()
                    .fill(Color.white.opacity(0.82))
                    .frame(width: size * 0.20, height: size * 0.092)
                    .rotationEffect(.degrees(-29))
                    .offset(x: -size * 0.165, y: -size * 0.27)

                Circle()
                    .fill(Color.white.opacity(0.70))
                    .frame(width: max(1.1, size * 0.044), height: max(1.1, size * 0.044))
                    .offset(x: -size * 0.26, y: -size * 0.165)

                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.92), .white.opacity(0.14), hi.opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(0.8, size * 0.024)
                    )

            case .clay:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hexString: ColorMath.at(colorHex, lightness: 0.86)),
                                mid,
                                deep,
                            ],
                            center: UnitPoint(x: 0.36, y: 0.24),
                            startRadius: size * 0.03,
                            endRadius: size * 0.68
                        )
                    )
                Ellipse()
                    .fill(Color.white.opacity(0.34))
                    .frame(width: size * 0.36, height: size * 0.18)
                    .rotationEffect(.degrees(-14))
                    .offset(x: -size * 0.12, y: -size * 0.27)
                Circle()
                    .strokeBorder(Color.white.opacity(0.48), lineWidth: max(0.7, size * 0.018))
                Image(systemName: symbol)
                    .font(.system(size: max(8, size * 0.40), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))

            case .minimal:
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [hi, mid.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Circle().strokeBorder(base.opacity(0.36), lineWidth: max(0.9, size * 0.028))
                    )
                Image(systemName: symbol)
                    .font(.system(size: max(8, size * 0.40), weight: .semibold))
                    .foregroundStyle(deep)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: activeStyle == .minimal ? .clear : deep.opacity(0.16), radius: size * 0.055, y: size * 0.025)
        .accessibilityHidden(true)
    }
}
