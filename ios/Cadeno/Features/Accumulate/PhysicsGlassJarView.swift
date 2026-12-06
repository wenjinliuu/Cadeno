import CoreMotion
import Observation
import SwiftUI
import UIKit

/// 苹果原生清透液态玻璃物理球罐（与 lottery-ios BallJarView 同款工艺）：
/// - 罐内完全透明，直接透出 App 纯白/纯黑画布；
/// - 边缘使用 iOS 26 原生 `.glassEffect(.clear)` 清透玻璃环 + 罐口柔和镜面高光；
/// - 球体采用矢量笑脸（心情）与 3D 图标玻璃球（习惯/追踪），球径随数量动态缩放；
/// - 轻点波纹弹跳、手指滑入零延迟拨动、点击「摇一摇」底部吹起翻滚、真机支持陀螺仪重力倾斜。
struct PhysicsGlassJarView: View {
    let jar: CadenoJarData
    let periodLabel: String
    let scopeTitle: String
    let emptyHint: String
    let accentColor: Color
    let actionLabel: String
    let onAction: () -> Void
    var height: CGFloat = 292

    @State private var scene = CadenoJarScene()
    @State private var size = CGSize.zero
    @State private var isVisible = false
    @State private var shakes = 0
    @State private var touches = 0
    @State private var fingerPoint: CGPoint?
    @State private var dragStart: CGPoint?
    @State private var hasDragged = false
    @State private var lastDragSample: (point: CGPoint, time: Date)?
    @State private var isBreakdownPresented = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.orbVisualStyle) private var orbVisualStyle

    private static let corner: CGFloat = 30
    private static let frameWidth: CGFloat = 7.5
    private var isActive: Bool { isVisible && scenePhase == .active && !jar.isEmpty }
    private var visibleCount: Int {
        min(jar.totalCount, CadenoJarBuilder.capacity(width: size.width, height: size.height, corner: Self.corner))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.corner, style: .continuous)
        VStack(alignment: .leading, spacing: 10) {
            jarHeaderBar

            CadenoJarCanvasLayer(scene: scene)
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGSize.self, of: { $0.size }) { size = $0 }
                // 罐内完全透明，直接透出主画布，只保留原生液态玻璃边框与罐口镜面高光
                .background(Color.clear)
                .clipShape(shape)
                .overlay {
                    if let point = fingerPoint {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color.primary.opacity(colorScheme == .dark ? 0.16 : 0.08),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 44
                                )
                            )
                            .frame(width: 88, height: 88)
                            .position(point)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                .overlay(alignment: .top) {
                    // 玻璃罐口轻盈的镜面高光弧，增强通透器皿质感
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(colorScheme == .dark ? 0.18 : 0.76),
                                    .white.opacity(0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 4)
                        .padding(.horizontal, 30)
                        .padding(.top, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .overlay {
                    // 苹果纯原生清透 Liquid Glass 边缘环
                    Color.clear
                        .jarGlassFrame(cornerRadius: Self.corner, width: Self.frameWidth)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .overlay {
                    shape
                        .strokeBorder(
                            LinearGradient(
                                colors: colorScheme == .dark
                                    ? [Color.white.opacity(0.22), Color.white.opacity(0.08)]
                                    : [Color.black.opacity(0.07), Color.black.opacity(0.11)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .overlay {
                    if jar.isEmpty {
                        VStack(spacing: 8) {
                            MoodSmileyOrb(mood: .radiant, size: 42)
                                .opacity(0.65)
                            Text(emptyHint)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 28)
                        .allowsHitTesting(false)
                    }
                }
                .contentShape(shape)
                // 0 延迟响应：手指轻点激起波纹弹跳，滑动直接搅动笑脸与习惯球
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !jar.isEmpty else { return }
                            let now = Date()
                            let location = value.location
                            if dragStart == nil {
                                dragStart = location
                                hasDragged = false
                                lastDragSample = (location, now)
                                fingerPoint = location
                                return
                            }
                            fingerPoint = location
                            if let start = dragStart, !hasDragged {
                                if hypot(location.x - start.x, location.y - start.y) > 4 {
                                    hasDragged = true
                                    touches += 1
                                }
                            }
                            if hasDragged, let previous = lastDragSample {
                                let dt = max(now.timeIntervalSince(previous.time), 1.0 / 120.0)
                                let vx = (location.x - previous.point.x) / dt
                                let vy = (location.y - previous.point.y) / dt
                                scene.stir(at: location, velocity: CGSize(width: vx, height: vy))
                            }
                            lastDragSample = (location, now)
                        }
                        .onEnded { value in
                            if !jar.isEmpty && !hasDragged {
                                scene.poke(at: value.location)
                                touches += 1
                            }
                            withAnimation(.easeOut(duration: 0.18)) {
                                fingerPoint = nil
                            }
                            dragStart = nil
                            hasDragged = false
                            lastDragSample = nil
                        }
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(scopeTitle)，\(periodLabel)共积攒 \(jar.totalCount) 颗球")
                .accessibilityHint(jar.isEmpty ? "点右上角按钮投入第一颗球" : "轻点或滑动可拨动玻璃罐里的球")
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: shakes)
        .sensoryFeedback(.impact(weight: .light), trigger: touches)
        .onChange(of: jar, initial: true) { oldValue, newValue in
            let dropped = newValue.totalCount > oldValue.totalCount && oldValue.totalCount > 0 && isVisible
            load(dropNew: dropped)
        }
        .onChange(of: size) { _, _ in load(dropNew: false) }
        .onChange(of: orbVisualStyle) { _, _ in load(dropNew: false) }
        .onScrollVisibilityChange(threshold: 0.1) { isVisible = $0 }
        .onChange(of: isActive && !reduceMotion, initial: true) { _, active in
            if active && !DemoData.isEnabled { scene.startMotion() }
            else { scene.stopMotion() }
        }
        .onDisappear { scene.stopMotion() }
        .task(id: isActive && scene.isAnimating) {
            guard isActive, scene.isAnimating else { return }
            let clock = ContinuousClock()
            var nextFrame = clock.now
            while !Task.isCancelled && scene.isAnimating {
                scene.advance()
                nextFrame = max(nextFrame + .microseconds(16_667), clock.now)
                try? await clock.sleep(until: nextFrame)
            }
        }
    }

    // MARK: - 罐口悬浮液态玻璃控制条（分布胶囊 + 摇一摇 + 投球）

    private var jarHeaderBar: some View {
        GlassGroup(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    isBreakdownPresented.toggle()
                } label: {
                    HStack(spacing: 6) {
                        previewMiniOrbs
                        Text(summaryCaption)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        if !jar.isEmpty {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .glassPill(interactive: !jar.isEmpty)
                    .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .disabled(jar.isEmpty)
                .accessibilityLabel("\(scopeTitle)\(summaryCaption)")
                .accessibilityHint(jar.isEmpty ? "" : "轻点查看罐内笑脸与习惯分布明细")
                .popover(isPresented: $isBreakdownPresented,
                         attachmentAnchor: .rect(.bounds),
                         arrowEdge: .top) {
                    CadenoJarBreakdownCard(
                        jar: jar,
                        visibleCount: visibleCount,
                        periodLabel: periodLabel,
                        scopeTitle: scopeTitle
                    )
                    .presentationCompactAdaptation(.popover)
                }

                Spacer(minLength: 4)

                Button {
                    scene.shake()
                    shakes += 1
                } label: {
                    Label("摇一摇", systemImage: "wind")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(jar.isEmpty ? Color.secondary : Color.primary)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 36)
                        .glassPill(interactive: !jar.isEmpty)
                        .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .disabled(jar.isEmpty)
                .accessibilityLabel("摇一摇玻璃罐")

                Button(action: onAction) {
                    Label(actionLabel, systemImage: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(accentColor, in: Capsule())
                        .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(PressableIcon())
                .accessibilityLabel(actionLabel)
            }
        }
    }

    @ViewBuilder
    private var previewMiniOrbs: some View {
        let top = jar.topStyles(limit: 3)
        if !top.isEmpty {
            HStack(spacing: -4) {
                ForEach(top, id: \.self) { style in
                    switch style {
                    case let .mood(level):
                        MoodSmileyOrb(mood: level, size: 15)
                            .overlay(Circle().strokeBorder(Palette.canvas, lineWidth: 1))
                    case let .tracker(_, colorHex, symbol, _):
                        TrackerOrbView(colorHex: colorHex, symbol: symbol, size: 15)
                            .overlay(Circle().strokeBorder(Palette.canvas, lineWidth: 1))
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }

    private var summaryCaption: String {
        if jar.isEmpty { return "\(scopeTitle) · 暂无" }
        return "\(scopeTitle) · \(jar.totalCount.formatted()) 颗"
    }

    private func load(dropNew: Bool) {
        guard size.width > 0, size.height > 0 else { return }
        let orbs = jar.orbs(limit: visibleCount)
        scene.load(orbs, size: size, corner: Self.corner, orbStyle: orbVisualStyle, dropNew: dropNew)
    }
}

// MARK: - 点击统计胶囊弹出的液态玻璃分布明细卡

struct CadenoJarBreakdownCard: View {
    let jar: CadenoJarData
    let visibleCount: Int
    let periodLabel: String
    let scopeTitle: String

    @Environment(\.dismiss) private var dismiss

    private var isScaled: Bool { visibleCount > 0 && visibleCount < jar.totalCount }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(scopeTitle)明细")
                        .font(.headline)
                    Text(isScaled
                         ? "\(periodLabel) · 共 \(jar.totalCount.formatted()) 颗 · 罐内示意 \(visibleCount.formatted()) 颗"
                         : "\(periodLabel) · 共 \(jar.totalCount.formatted()) 颗")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭明细")
            }

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    let moodItems = jar.items.filter(\.isMood)
                    let habitItems = jar.items.filter { !$0.isMood }

                    if !moodItems.isEmpty {
                        sectionBlock(title: "心情笑脸", count: jar.moodCount, items: moodItems)
                    }
                    if !habitItems.isEmpty {
                        sectionBlock(title: "习惯与积攒", count: jar.habitCount, items: habitItems)
                    }
                }
            }
            .frame(maxHeight: 320)
        }
        .padding(16)
        .frame(width: 296)
    }

    private func sectionBlock(title: String, count: Int, items: [JarBreakdownItem]) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(count.formatted()) 颗")
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            ForEach(items) { item in
                let share = jar.totalCount > 0 ? Double(item.count) / Double(jar.totalCount) : 0
                let tint: Color = switch item.style {
                case let .mood(level): Color(hexString: level.colorHex)
                case let .tracker(_, hex, _, _): Color(hexString: hex)
                }

                HStack(spacing: 8) {
                    switch item.style {
                    case let .mood(level):
                        MoodSmileyOrb(mood: level, size: 18)
                    case let .tracker(_, hex, symbol, _):
                        TrackerOrbView(colorHex: hex, symbol: symbol, size: 18)
                    }

                    Text(item.title)
                        .font(.caption.weight(.medium))
                        .frame(width: 62, alignment: .leading)
                        .lineLimit(1)

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(tint)
                                .frame(width: max(4, proxy.size.width * share))
                        }
                    }
                    .frame(height: 6)

                    HStack(spacing: 4) {
                        Text("\(item.count)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                        if item.costAmount > 0 {
                            Text(String(format: "¥%.0f", item.costAmount))
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        } else {
                            Text(String(format: "%.0f%%", share * 100))
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 28, alignment: .trailing)
                        }
                    }
                    .fixedSize()
                }
            }
        }
    }
}

// MARK: - 60fps Canvas 渲染层与精灵缓存

private struct CadenoJarCanvasLayer: View {
    let scene: CadenoJarScene

    var body: some View {
        let frame = scene.frame
        return Canvas { context, _ in
            scene.draw(in: &context, frame: frame)
        }
    }
}

@MainActor @Observable
final class CadenoJarScene {
    private(set) var frame = 0
    private(set) var isAnimating = false

    @ObservationIgnored private var physics = CadenoJarPhysics()
    @ObservationIgnored private var styles: [JarOrbStyle] = []
    @ObservationIgnored private var sprites: [JarOrbStyle: Image] = [:]
    @ObservationIgnored private var cachedOrbStyle: OrbVisualStyle?
    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private var restGravity = (x: 0.0, y: 1.0)

    func load(_ styles: [JarOrbStyle],
              size: CGSize,
              corner: CGFloat,
              orbStyle: OrbVisualStyle = .glass,
              dropNew: Bool = false) {
        guard size.width > 0, size.height > 0 else { return }
        self.styles = styles

        if cachedOrbStyle != orbStyle {
            sprites.removeAll()
            cachedOrbStyle = orbStyle
        }

        for style in Set(styles) where sprites[style] == nil {
            let content: AnyView = switch style {
            case let .mood(level):
                AnyView(MoodSmileyOrb(mood: level, size: 48, style: orbStyle))
            case let .tracker(_, colorHex, symbol, _):
                AnyView(TrackerOrbView(colorHex: colorHex, symbol: symbol, size: 48, style: orbStyle))
            }
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            if let uiImage = renderer.uiImage {
                sprites[style] = Image(uiImage: uiImage)
            }
        }

        physics.corner = corner
        let radius = CadenoJarBuilder.radius(count: styles.count, width: size.width, height: size.height, corner: corner)
        if dropNew && !DemoData.isEnabled {
            physics.dropFromTop(newCount: styles.count, radius: radius, width: size.width, height: size.height)
            isAnimating = true
        } else {
            physics.fillPacked(count: styles.count, radius: radius, width: size.width, height: size.height)
            isAnimating = false
        }
        restGravity = (0, 1)
        physics.gravityX = 0
        physics.gravityY = 1400
        frame &+= 1
    }

    func startMotion() {
        #if !targetEnvironment(simulator)
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, _ in
            guard let gravity = sample?.gravity else { return }
            let x = gravity.x
            let y = -gravity.y
            Task { @MainActor in self?.updateGravity(x: x, y: y) }
        }
        #endif
    }

    func stopMotion() {
        #if !targetEnvironment(simulator)
        if motion.isDeviceMotionActive {
            motion.stopDeviceMotionUpdates()
        }
        #endif
    }

    private func updateGravity(x: Double, y: Double) {
        guard motion.isDeviceMotionActive, !styles.isEmpty else { return }
        physics.gravityX = x * 1400
        physics.gravityY = y * 1400
        if !isAnimating && abs(x - restGravity.x) + abs(y - restGravity.y) > 0.12 {
            physics.wake()
            isAnimating = true
        }
    }

    func shake() {
        guard !styles.isEmpty else { return }
        physics.blow()
        isAnimating = true
    }

    func poke(at point: CGPoint) {
        guard !styles.isEmpty else { return }
        physics.poke(at: point.x, y: point.y)
        isAnimating = true
    }

    func stir(at point: CGPoint, velocity: CGSize) {
        guard !styles.isEmpty else { return }
        physics.stir(at: point.x, y: point.y, vx: velocity.width, vy: velocity.height)
        isAnimating = true
    }

    func advance() {
        if !physics.isResting { physics.step(1.0 / 60) }
        if physics.isResting {
            restGravity = (physics.gravityX / 1400, physics.gravityY / 1400)
            isAnimating = false
        }
        frame &+= 1
    }

    func draw(in context: inout GraphicsContext, frame _: Int) {
        let resolved = sprites.mapValues { context.resolve($0) }
        for (style, ball) in zip(styles, physics.balls) {
            let diameter = ball.radius * 2
            let rect = CGRect(
                x: ball.x - ball.radius,
                y: ball.y - ball.radius,
                width: diameter,
                height: diameter
            ).insetBy(dx: 0.25, dy: 0.25)
            if let sprite = resolved[style] {
                context.draw(sprite, in: rect)
            } else {
                let hex: String = switch style {
                case let .mood(level): level.colorHex
                case let .tracker(_, colorHex, _, _): colorHex
                }
                context.fill(Path(ellipseIn: rect), with: .color(Color(hexString: hex)))
            }
        }
    }
}
