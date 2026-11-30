import CoreMotion
import SpriteKit
import SwiftUI
import UIKit

/// 玻璃球罐里的一颗物理玻璃珠（同时供「心情罐」与「奶茶/健身等主题罐」复用）。
struct JarMarble: Identifiable, Hashable, Sendable {
    let id: String
    let colorHex: String
    let highlightHex: String
    let symbol: String
    let label: String
}

/// 物理玻璃球罐视图：底层由 SpriteKit 驱动真实重力、弹跳与球体碰撞（真机跟随陀螺仪倾斜晃动），
/// 上层叠加通透玻璃罐轮廓、高光条与轻点晃动反馈。
struct PhysicsGlassJarView: View {
    let title: String
    let subtitle: String
    let marbles: [JarMarble]
    let emptyHint: String
    let accentColor: Color
    let actionLabel: String
    let onAction: () -> Void

    @State private var scene = GlassJarScene()
    @State private var shakeTick = 0

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                Button(action: onAction) {
                    Label(actionLabel, systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(accentColor, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            // 玻璃罐主体（固定舒适高度，外框拟真玻璃材质）
            ZStack {
                // 罐内柔光底
                jarShape
                    .fill(
                        LinearGradient(
                            colors: [
                                accentColor.opacity(0.06),
                                Palette.inset.opacity(0.65),
                                accentColor.opacity(0.09),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // SpriteKit 物理碰撞场景
                SpriteView(scene: scene, options: [.allowsTransparency])
                    .clipShape(jarShape)
                    .allowsHitTesting(false)

                if marbles.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.title2)
                            .foregroundStyle(.tertiary)
                        Text(emptyHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 28)
                }

                // 玻璃高光与罐口细节
                jarOverlay
            }
            .frame(width: 236, height: 244)
            .contentShape(Rectangle())
            .onTapGesture {
                shakeTick += 1
                scene.nudgeMarbles()
            }
            .sensoryFeedback(.impact(weight: .light), trigger: shakeTick)
            .onAppear {
                scene.configure(size: CGSize(width: 236, height: 244))
                scene.sync(marbles: marbles)
                scene.startMotion()
            }
            .onDisappear {
                scene.stopMotion()
            }
            .onChange(of: marbles) { _, newValue in
                scene.sync(marbles: newValue)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title)，当前共有 \(marbles.count) 颗球。\(subtitle)")
            .accessibilityHint("轻点可轻晃玻璃罐")
        }
        .frame(maxWidth: .infinity)
        .card(cornerRadius: 24, padding: 16)
    }

    private var jarShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 42, style: .continuous)
    }

    private var jarOverlay: some View {
        ZStack {
            // 顶部磨砂罐盖与瓶口环
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .frame(width: 112, height: 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(.white.opacity(0.45), lineWidth: 1)
                    )
                    .offset(y: -5)
                Spacer()
            }

            // 玻璃外缘高光描边
            jarShape
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.65), .secondary.opacity(0.18), .white.opacity(0.38)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )

            // 左侧玻璃反光弧带
            HStack {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.48), .white.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 8, height: 146)
                    .padding(.leading, 14)
                    .padding(.top, 12)
                Spacer()
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - SpriteKit 物理玻璃罐场景

final class GlassJarScene: SKScene {
    private var marbleNodes: [String: SKNode] = [:]
    private var configured = false
    private let motionManager = CMMotionManager()
    private static var textureCache: [String: SKTexture] = [:]

    func configure(size: CGSize) {
        self.size = size
        scaleMode = .resizeFill
        backgroundColor = .clear
        physicsWorld.gravity = CGVector(dx: 0, dy: -8.5)
        guard !configured else { return }
        configured = true
        buildContainerWalls()
    }

    private func buildContainerWalls() {
        let inset: CGFloat = 10
        let rect = CGRect(x: inset, y: inset, width: max(40, size.width - inset * 2), height: max(40, size.height - inset * 2))
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 34)
        let body = SKPhysicsBody(edgeLoopFrom: path.cgPath)
        body.friction = 0.25
        body.restitution = 0.36
        physicsBody = body
    }

    func sync(marbles: [JarMarble]) {
        let visible = Array(marbles.prefix(48))
        let desiredIDs = Set(visible.map(\.id))

        // 移除不再属于当前月/当前罐的球
        for (id, node) in marbleNodes where !desiredIDs.contains(id) {
            node.removeFromParent()
            marbleNodes.removeValue(forKey: id)
        }

        let radius = marbleRadius(for: visible.count)
        for (index, marble) in visible.enumerated() {
            if marbleNodes[marble.id] != nil { continue }
            let texture = Self.orbTexture(colorHex: marble.colorHex,
                                          highlightHex: marble.highlightHex,
                                          symbol: marble.symbol,
                                          diameter: radius * 2)
            let node = SKSpriteNode(texture: texture, size: CGSize(width: radius * 2, height: radius * 2))
            // 确定性落点横向分布，避免所有球堆在正中
            let spread = max(20, size.width - radius * 2 - 32)
            let lane = CGFloat((index * 37 + 13) % 100) / 100.0
            let x = radius + 16 + lane * spread
            let y = size.height - radius - 18 - CGFloat((index % 4) * 6)
            node.position = CGPoint(x: x, y: max(radius + 16, y))

            let body = SKPhysicsBody(circleOfRadius: radius - 0.5)
            body.restitution = 0.42
            body.friction = 0.2
            body.linearDamping = 0.35
            body.angularDamping = 0.45
            body.allowsRotation = true
            node.physicsBody = body

            addChild(node)
            marbleNodes[marble.id] = node
        }
    }

    /// 轻点玻璃罐给球体一个随机微弹跳脉冲。
    func nudgeMarbles() {
        for node in marbleNodes.values {
            let dx = CGFloat.random(in: -14...14)
            let dy = CGFloat.random(in: 18...34)
            node.physicsBody?.applyImpulse(CGVector(dx: dx, dy: dy))
        }
    }

    func startMotion() {
        #if !targetEnvironment(simulator)
        guard motionManager.isDeviceMotionAvailable, !motionManager.isDeviceMotionActive else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let gravity = motion?.gravity else { return }
            self.physicsWorld.gravity = CGVector(dx: gravity.x * 11.5, dy: gravity.y * 11.5)
        }
        #endif
    }

    func stopMotion() {
        #if !targetEnvironment(simulator)
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }
        #endif
    }

    private func marbleRadius(for count: Int) -> CGFloat {
        switch count {
        case 0...10: 22
        case 11...22: 18.5
        case 23...34: 15.5
        default: 13.5
        }
    }

    /// 生成带 3D 球体高光、柔影与内部符号的离屏贴图并按外观缓存。
    private static func orbTexture(colorHex: String, highlightHex: String, symbol: String, diameter: CGFloat) -> SKTexture {
        let key = "\(colorHex)|\(highlightHex)|\(symbol)|\(Int(diameter.rounded()))"
        if let cached = textureCache[key] { return cached }

        let size = CGSize(width: diameter, height: diameter)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)
            cg.addEllipse(in: rect.insetBy(dx: 0.5, dy: 0.5))
            cg.clip()

            let hi = UIColor(hexString: highlightHex)
            let base = UIColor(hexString: colorHex)
            let colors = [hi.cgColor, base.cgColor, base.withAlphaComponent(0.92).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 0.58, 1.0]) {
                let startCenter = CGPoint(x: diameter * 0.34, y: diameter * 0.28)
                let endCenter = CGPoint(x: diameter * 0.5, y: diameter * 0.5)
                cg.drawRadialGradient(gradient,
                                      startCenter: startCenter, startRadius: diameter * 0.05,
                                      endCenter: endCenter, endRadius: diameter * 0.54,
                                      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }

            // 玻璃球顶部柔白高光点
            let glossRect = CGRect(x: diameter * 0.20, y: diameter * 0.14, width: diameter * 0.34, height: diameter * 0.20)
            cg.setFillColor(UIColor.white.withAlphaComponent(0.45).cgColor)
            cg.fillEllipse(in: glossRect)

            // 居中符号图标
            let config = UIImage.SymbolConfiguration(pointSize: diameter * 0.40, weight: .bold)
            if let symImg = UIImage(systemName: symbol, withConfiguration: config)?
                .withTintColor(.white.withAlphaComponent(0.95), renderingMode: .alwaysOriginal) {
                let symSize = symImg.size
                let origin = CGPoint(x: (diameter - symSize.width) / 2, y: (diameter - symSize.height) / 2)
                symImg.draw(at: origin)
            }

            // 细微亮边
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.35).cgColor)
            cg.setLineWidth(1.2)
            cg.strokeEllipse(in: rect.insetBy(dx: 1, dy: 1))
        }
        let texture = SKTexture(image: image)
        textureCache[key] = texture
        return texture
    }
}
