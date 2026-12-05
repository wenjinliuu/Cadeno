import SwiftUI
import UIKit

/// 专属 3D 矢量笑脸心情球：用于玻璃球罐、今日表盘心情角标、投球抽屉、历史列表与分享海报。
/// 所有表情均由纯矢量几何路径绘制，在 14pt 到 104pt 任意动态球径下都保持锐利可爱。
struct MoodSmileyOrb: View {
    let mood: MoodLevel
    var size: CGFloat = 40
    var showShadow: Bool = false

    var body: some View {
        let base = Color(hexString: mood.colorHex)
        let hi = Color(hexString: mood.highlightHex)
        let deep = Color(hexString: ColorMath.at(mood.colorHex, lightness: 0.48))

        ZStack {
            // 3D 玻璃珠体渐变
            Circle()
                .fill(
                    RadialGradient(
                        colors: [hi, base, deep],
                        center: UnitPoint(x: 0.34, y: 0.26),
                        startRadius: size * 0.04,
                        endRadius: size * 0.62
                    )
                )

            // 顶部柔白玻璃反光斑
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.62), .white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.42, height: size * 0.22)
                .rotationEffect(.degrees(-24))
                .offset(x: -size * 0.14, y: -size * 0.24)

            // 底部柔和环境反光弧
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.50), .white.opacity(0.08), .white.opacity(0.28)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.8, size * 0.032)
                )

            // 专属矢量笑脸五官
            MoodFaceCanvas(mood: mood)
                .padding(size * 0.14)
        }
        .frame(width: size, height: size)
        .shadow(color: showShadow ? base.opacity(0.32) : .clear, radius: showShadow ? size * 0.18 : 0, y: showShadow ? size * 0.08 : 0)
        .accessibilityHidden(true)
    }
}

/// 独立矢量五官绘制层（与 `MoodSmileyOrb` 和玻璃罐离屏渲染共用）。
struct MoodFaceCanvas: View {
    let mood: MoodLevel

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeW = max(1.4, w * 0.095)
            let ink = Color.white.opacity(0.96)
            let shadowInk = Color.black.opacity(0.10)
            let style = StrokeStyle(lineWidth: strokeW, lineCap: .round, lineJoin: .round)

            func drawStroke(_ path: Path) {
                let shifted = path.applying(CGAffineTransform(translationX: 0, y: max(0.5, w * 0.025)))
                context.stroke(shifted, with: .color(shadowInk), style: style)
                context.stroke(path, with: .color(ink), style: style)
            }

            switch mood {
            case .radiant:
                // 弯弯笑眼 ^ ^
                var leftEye = Path()
                leftEye.move(to: CGPoint(x: w * 0.17, y: h * 0.44))
                leftEye.addQuadCurve(to: CGPoint(x: w * 0.39, y: h * 0.44),
                                     control: CGPoint(x: w * 0.28, y: h * 0.26))
                drawStroke(leftEye)

                var rightEye = Path()
                rightEye.move(to: CGPoint(x: w * 0.61, y: h * 0.44))
                rightEye.addQuadCurve(to: CGPoint(x: w * 0.83, y: h * 0.44),
                                      control: CGPoint(x: w * 0.72, y: h * 0.26))
                drawStroke(rightEye)

                // 腮红微光点
                let cheekW = w * 0.14
                let cheekH = h * 0.09
                context.fill(Path(ellipseIn: CGRect(x: w * 0.11, y: h * 0.51, width: cheekW, height: cheekH)),
                             with: .color(Color.white.opacity(0.32)))
                context.fill(Path(ellipseIn: CGRect(x: w * 0.75, y: h * 0.51, width: cheekW, height: cheekH)),
                             with: .color(Color.white.opacity(0.32)))

                // 灿烂大笑弧
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.25, y: h * 0.60))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.75, y: h * 0.60),
                                   control: CGPoint(x: w * 0.50, y: h * 0.90))
                drawStroke(mouth)

            case .calm:
                // 温柔圆点眼
                let eyeR = max(1.4, w * 0.062)
                context.fill(Path(ellipseIn: CGRect(x: w * 0.29 - eyeR, y: h * 0.41 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))
                context.fill(Path(ellipseIn: CGRect(x: w * 0.71 - eyeR, y: h * 0.41 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))

                // 惬意微笑
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.30, y: h * 0.62))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.70, y: h * 0.62),
                                   control: CGPoint(x: w * 0.50, y: h * 0.80))
                drawStroke(mouth)

            case .okay:
                // 清澈圆眼
                let eyeR = max(1.4, w * 0.060)
                context.fill(Path(ellipseIn: CGRect(x: w * 0.30 - eyeR, y: h * 0.42 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))
                context.fill(Path(ellipseIn: CGRect(x: w * 0.70 - eyeR, y: h * 0.42 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))

                // 平静浅弯线
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.34, y: h * 0.66))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.66, y: h * 0.66),
                                   control: CGPoint(x: w * 0.50, y: h * 0.71))
                drawStroke(mouth)

            case .tired:
                // 困倦微眯眼
                var leftEye = Path()
                leftEye.move(to: CGPoint(x: w * 0.20, y: h * 0.44))
                leftEye.addQuadCurve(to: CGPoint(x: w * 0.40, y: h * 0.44),
                                     control: CGPoint(x: w * 0.30, y: h * 0.52))
                drawStroke(leftEye)

                var rightEye = Path()
                rightEye.move(to: CGPoint(x: w * 0.60, y: h * 0.44))
                rightEye.addQuadCurve(to: CGPoint(x: w * 0.80, y: h * 0.44),
                                      control: CGPoint(x: w * 0.70, y: h * 0.52))
                drawStroke(rightEye)

                // 轻叹小圆嘴
                let mw = w * 0.16
                let mh = h * 0.12
                let mouth = Path(ellipseIn: CGRect(x: w * 0.50 - mw / 2, y: h * 0.63, width: mw, height: mh))
                drawStroke(mouth)

            case .low:
                // 委屈小点眼
                let eyeR = max(1.3, w * 0.056)
                context.fill(Path(ellipseIn: CGRect(x: w * 0.30 - eyeR, y: h * 0.43 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))
                context.fill(Path(ellipseIn: CGRect(x: w * 0.70 - eyeR, y: h * 0.43 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                             with: .color(ink))

                // 轻微八字眉
                var leftBrow = Path()
                leftBrow.move(to: CGPoint(x: w * 0.20, y: h * 0.31))
                leftBrow.addLine(to: CGPoint(x: w * 0.37, y: h * 0.25))
                drawStroke(leftBrow)

                var rightBrow = Path()
                rightBrow.move(to: CGPoint(x: w * 0.80, y: h * 0.31))
                rightBrow.addLine(to: CGPoint(x: w * 0.63, y: h * 0.25))
                drawStroke(rightBrow)

                // 下弯小嘴
                var mouth = Path()
                mouth.move(to: CGPoint(x: w * 0.30, y: h * 0.74))
                mouth.addQuadCurve(to: CGPoint(x: w * 0.70, y: h * 0.74),
                                   control: CGPoint(x: w * 0.50, y: h * 0.58))
                drawStroke(mouth)
            }
        }
    }
}

/// 习惯与追踪器对应的 3D 玻璃彩球（与 `MoodSmileyOrb` 保持同一材质与光影语言）。
struct TrackerOrbView: View {
    let colorHex: String
    let symbol: String
    var size: CGFloat = 40

    var body: some View {
        let base = Color(hexString: colorHex)
        let hi = Color(hexString: ColorMath.at(colorHex, lightness: 0.86))
        let deep = Color(hexString: ColorMath.at(colorHex, lightness: 0.46))

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [hi, base, deep],
                        center: UnitPoint(x: 0.34, y: 0.26),
                        startRadius: size * 0.04,
                        endRadius: size * 0.62
                    )
                )

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.56), .white.opacity(0.04)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.42, height: size * 0.21)
                .rotationEffect(.degrees(-24))
                .offset(x: -size * 0.14, y: -size * 0.24)

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.46), .white.opacity(0.08), .white.opacity(0.24)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.8, size * 0.032)
                )

            Image(systemName: symbol)
                .font(.system(size: max(8, size * 0.42), weight: .bold))
                .foregroundStyle(.white.opacity(0.95))
                .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
