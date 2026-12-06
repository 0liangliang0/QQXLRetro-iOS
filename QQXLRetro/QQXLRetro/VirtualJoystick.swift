import SpriteKit

/// 虚拟摇杆 —— 对应原作 J2ME 的 keyPressed/keyReleased 方向键输入
final class VirtualJoystick: SKNode {

    private let base = SKShapeNode(circleOfRadius: 70)
    private let knob = SKShapeNode(circleOfRadius: 30)
    private var trackingTouch: UITouch?

    /// 归一化方向向量，x/y 范围 [-1, 1]
    private(set) var velocity = CGVector(dx: 0, dy: 0)

    override init() {
        super.init()
        base.fillColor = SKColor(white: 0.15, alpha: 0.45)
        base.strokeColor = SKColor(white: 0.8, alpha: 0.6)
        base.lineWidth = 3
        addChild(base)

        knob.fillColor = SKColor(red: 0.31, green: 0.55, blue: 1.0, alpha: 0.9, alpha: 1)
        knob.strokeColor = .white
        knob.lineWidth = 2
        addChild(knob)
        zPosition = 100
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func touchesBegan(_ touches: Set<UITouch>, in scene: SKScene) {
        guard trackingTouch == nil, let touch = touches.first else { return }
        trackingTouch = touch
        update(with: touch, in: scene)
    }

    func touchesMoved(_ touches: Set<UITouch>, in scene: SKScene) {
        guard let touch = touches.first, touch === trackingTouch else { return }
        update(with: touch, in: scene)
    }

    func touchesEnded(_ touches: Set<UITouch>) {
        guard let touch = touches.first, touch === trackingTouch else { return }
        trackingTouch = nil
        velocity = .zero
        knob.position = .zero
    }

    private func update(with touch: UITouch, in scene: SKScene) {
        let loc = touch.location(in: self)
        let maxR: CGFloat = 70
        let dist = hypot(loc.x, loc.y)
        let clamped = min(dist, maxR)
        let ratio: CGFloat = dist > 0 ? clamped / dist : 0
        knob.position = CGPoint(x: loc.x * ratio, y: loc.y * ratio)

        if dist > 8 {
            velocity = CGVector(dx: loc.x / dist, dy: loc.y / dist)
        } else {
            velocity = .zero
        }
    }
}
