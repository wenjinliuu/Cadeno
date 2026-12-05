import Foundation

/// 玻璃球罐里的小球物理引擎（纯计算，不依赖 SpriteKit 或界面）。
///
/// 借鉴「位置约束动力学（Position-Based Dynamics）」：每一步先按速度和重力推进位置，
/// 再反复用空间哈希网格把重叠的球推开、把越界的球推回圆角矩形罐内，最后由位移反推速度。
/// 即使几百颗动态尺寸的笑脸与习惯球堆在一起也绝对稳定，停稳后自动休眠零耗电。
struct CadenoJarPhysics {
    struct Ball {
        var x: Double
        var y: Double
        var vx = 0.0
        var vy = 0.0
        var radius: Double
    }

    private(set) var balls: [Ball] = []
    private(set) var width = 0.0
    private(set) var height = 0.0
    /// 玻璃罐四个角的圆角半径。
    var corner = 30.0
    /// 重力（点 / 秒²），真机随陀螺仪实时调整。
    var gravityX = 0.0
    var gravityY = 1400.0
    /// 向上吹起翻滚的剩余秒数（摇一摇触发）。
    private(set) var blowing = 0.0
    /// 连续近似静止的帧数，达到阈值即自动休眠。
    private(set) var quietSteps = 0

    private var previousPositions: [(x: Double, y: Double)] = []
    private var heads: [Int] = []
    private var next: [Int] = []
    private var largestRadius = 0.0
    private var seed: UInt64 = 0x9E3779B97F4A7C15

    var isResting: Bool { blowing <= 0 && quietSteps >= 30 }

    private mutating func random() -> Double {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Double((seed >> 33) & 0xFFFFFF) / Double(0x1000000)
    }

    /// 按底部六角密排直接摆好整罐球，切换月份或合并/拆分时 0 延迟零掉帧。
    mutating func fillPacked(count: Int, radius: Double, width: Double, height: Double) {
        self.width = width
        self.height = height
        seed = 0x9E3779B97F4A7C15
        blowing = 0
        quietSteps = 30
        largestRadius = radius
        balls.removeAll(keepingCapacity: true)
        guard count > 0, radius > 0, width > 0, height > 0 else { return }

        let diameter = radius * 2
        var y = height - radius
        var row = 0
        let c = min(corner, min(width, height) / 2)

        while y >= radius && balls.count < count {
            let dy = max(c - y, y - (height - c), 0)
            let left: Double
            if c > radius && dy > 0 {
                left = c - max(0, (c - radius) * (c - radius) - dy * dy).squareRoot()
            } else {
                left = radius
            }
            let columns = max(1, Int((width / diameter).rounded(.down)))
            let firstX = (width - Double(columns - 1) * diameter) / 2
            let offset = row.isMultiple(of: 2) ? 0 : radius
            let xs = (0..<columns)
                .map { firstX + Double($0) * diameter - offset }
                .filter { $0 >= left && $0 <= width - left }
            let take = min(xs.count, count - balls.count)
            for x in xs.dropFirst((xs.count - take) / 2).prefix(take) {
                balls.append(Ball(x: x, y: y, radius: radius))
            }
            y -= radius * Double(3).squareRoot()
            row += 1
        }

        // 如果因圆角几何略微装不下，稍缩球径重新排布，确保数量一一对应
        if balls.count < count && radius > 4.0 {
            fillPacked(count: count, radius: radius * 0.9, width: width, height: height)
        }
    }

    /// 新投一颗球时从罐口上方轻盈落下，并把现有球平滑调整到最新动态半径。
    mutating func dropFromTop(newCount: Int, radius: Double, width: Double, height: Double) {
        let oldCount = balls.count
        guard newCount > oldCount, oldCount > 0,
              abs(self.width - width) < 1, abs(self.height - height) < 1 else {
            fillPacked(count: newCount, radius: radius, width: width, height: height)
            return
        }
        largestRadius = radius
        for i in balls.indices {
            balls[i].radius = radius
        }
        let added = newCount - oldCount
        for idx in 0..<added {
            let span = max(1, width - radius * 2 - 24)
            let x = radius + 12 + random() * span
            let y = radius + 6 + Double(idx) * radius * 0.4
            balls.append(Ball(x: x, y: min(height - radius, y), vx: (random() - 0.5) * 180, vy: 220, radius: radius))
        }
        quietSteps = 0
    }

    /// 摇一摇：底部中央一股气流向上吹起，整罐球轻盈翻滚。
    mutating func blow(seconds: Double = 1.5) {
        blowing = seconds
        quietSteps = 0
    }

    /// 手指轻点罐内某点：周围的球产生径向弹跳波纹。
    mutating func poke(at x: Double, y: Double, radius: Double = 92, strength: Double = 800) {
        guard !balls.isEmpty, width > 0, height > 0 else { return }
        quietSteps = 0
        var hitAny = false
        for index in balls.indices {
            let dx = balls[index].x - x
            let dy = balls[index].y - y
            let dist = (dx * dx + dy * dy).squareRoot()
            guard dist < radius else { continue }
            hitAny = true
            let falloff = 1.0 - dist / radius
            let ux = dist > 0.001 ? dx / dist : (random() - 0.5) * 2
            let uy = dist > 0.001 ? dy / dist : -1.0
            let impulse = strength * (0.45 + 0.55 * falloff)
            balls[index].vx += ux * impulse
            balls[index].vy += uy * impulse - strength * 0.44 * falloff
        }
        // 点在球堆上方的留白区域时，让正下方一片球轻盈跳起
        if !hitAny {
            let band = max(radius * 1.15, 86)
            for index in balls.indices {
                let dx = balls[index].x - x
                let absX = abs(dx)
                guard absX < band else { continue }
                let falloff = 1.0 - absX / band
                balls[index].vx += (dx >= 0 ? 1 : -1) * strength * 0.28 * falloff
                balls[index].vy -= strength * 0.60 * falloff
            }
        }
    }

    /// 手指滑过罐内搅动：指尖附近的球零延迟跟随滑动方向流动。
    mutating func stir(at x: Double, y: Double, vx: Double, vy: Double, radius: Double = 96) {
        guard !balls.isEmpty, width > 0, height > 0 else { return }
        quietSteps = 0
        let clampedVX = min(max(vx, -1200), 1200)
        let clampedVY = min(max(vy, -1200), 1200)
        for index in balls.indices {
            let dx = balls[index].x - x
            let dy = balls[index].y - y
            let dist = (dx * dx + dy * dy).squareRoot()
            guard dist < radius else { continue }
            let falloff = 1.0 - dist / radius
            let follow = 0.62 * falloff
            balls[index].vx = balls[index].vx * (1 - follow * 0.5) + clampedVX * follow
            balls[index].vy = balls[index].vy * (1 - follow * 0.5) + clampedVY * follow
            if dist > 0.001 && dist < radius * 0.45 {
                let push = (1.0 - dist / (radius * 0.45)) * 220
                balls[index].vx += (dx / dist) * push
                balls[index].vy += (dy / dist) * push
            }
        }
    }

    mutating func wake() { quietSteps = 0 }

    mutating func step(_ dt: Double) {
        guard !balls.isEmpty, width > 0, height > 0 else { return }
        let substeps = 2
        let h = dt / Double(substeps)
        let jetCentre = blowing > 0 ? width * (0.5 + 0.18 * sin(blowing * 9)) : 0
        var moving = 0
        if previousPositions.count != balls.count {
            previousPositions = Array(repeating: (0, 0), count: balls.count)
        }

        for _ in 0..<substeps {
            for index in balls.indices {
                var ball = balls[index]
                previousPositions[index] = (ball.x, ball.y)
                var ax = gravityX, ay = gravityY
                if blowing > 0 {
                    let offset = (ball.x - jetCentre) / max(width * 0.22, 1)
                    let jet = exp(-offset * offset)
                    let depth = 0.35 + 0.65 * ball.y / height
                    ay -= 9000 * jet * depth * (0.7 + random() * 0.6)
                    ax += (ball.x < jetCentre ? -1 : 1) * 1500 * jet * (1 - ball.y / height)
                    ax += (random() - 0.5) * 2400
                }
                ball.vx += ax * h
                ball.vy += ay * h
                let limit = ball.radius * 0.8 / h
                let speedSquared = ball.vx * ball.vx + ball.vy * ball.vy
                if speedSquared > limit * limit {
                    let speed = speedSquared.squareRoot()
                    ball.vx *= limit / speed
                    ball.vy *= limit / speed
                }
                ball.x += ball.vx * h
                ball.y += ball.vy * h
                balls[index] = ball
            }
            for _ in 0..<3 { separate() }
            for index in balls.indices {
                balls[index].vx = (balls[index].x - previousPositions[index].x) / h * 0.985
                balls[index].vy = (balls[index].y - previousPositions[index].y) / h * 0.985
            }
        }

        for ball in balls where abs(ball.vx) + abs(ball.vy) > 14 { moving += 1 }
        if blowing > 0 { blowing = max(blowing - dt, 0) }
        quietSteps = moving * 50 <= balls.count ? quietSteps + 1 : 0
    }

    private mutating func separate() {
        let count = balls.count
        guard count > 0 else { return }
        let cell = max(largestRadius * 2, 1)
        let columns = Int(width / cell) + 1
        let rows = Int(height / cell) + 1
        let cellCount = columns * rows
        if heads.count != cellCount { heads = Array(repeating: -1, count: cellCount) }
        else { for index in heads.indices { heads[index] = -1 } }
        if next.count != count { next = Array(repeating: -1, count: count) }

        func slot(_ ball: Ball) -> (Int, Int) {
            (min(max(Int(ball.x / cell), 0), columns - 1), min(max(Int(ball.y / cell), 0), rows - 1))
        }

        for index in 0..<count {
            let (cx, cy) = slot(balls[index])
            next[index] = heads[cy * columns + cx]
            heads[cy * columns + cx] = index
        }

        for index in 0..<count {
            let (cx, cy) = slot(balls[index])
            for ny in max(cy - 1, 0)...min(cy + 1, rows - 1) {
                for nx in max(cx - 1, 0)...min(cx + 1, columns - 1) {
                    var other = heads[ny * columns + nx]
                    while other >= 0 {
                        if other > index {
                            let dx = balls[other].x - balls[index].x
                            let dy = balls[other].y - balls[index].y
                            let reach = balls[other].radius + balls[index].radius
                            let squared = dx * dx + dy * dy
                            if squared < reach * reach {
                                let distance = max(squared.squareRoot(), 0.0001)
                                let overlap = reach - distance
                                let mine = balls[index].radius * balls[index].radius
                                let theirs = balls[other].radius * balls[other].radius
                                let share = theirs / (mine + theirs)
                                let ux = squared > 0 ? dx / distance : 1
                                let uy = squared > 0 ? dy / distance : 0
                                balls[index].x -= ux * overlap * share
                                balls[index].y -= uy * overlap * share
                                balls[other].x += ux * overlap * (1 - share)
                                balls[other].y += uy * overlap * (1 - share)
                            }
                        }
                        other = next[other]
                    }
                }
            }
        }
        for index in 0..<count { contain(&balls[index]) }
    }

    private func contain(_ ball: inout Ball) {
        let r = ball.radius
        ball.x = min(max(ball.x, r), width - r)
        ball.y = min(max(ball.y, r), height - r)
        let c = min(corner, min(width, height) / 2)
        guard c > r else { return }
        let cx = ball.x < c ? c : (ball.x > width - c ? width - c : ball.x)
        let cy = ball.y < c ? c : (ball.y > height - c ? height - c : ball.y)
        guard cx != ball.x, cy != ball.y else { return }
        let dx = ball.x - cx
        let dy = ball.y - cy
        let distance = (dx * dx + dy * dy).squareRoot()
        if distance > c - r, distance > 0 {
            ball.x = cx + dx / distance * (c - r)
            ball.y = cy + dy / distance * (c - r)
        }
    }
}
