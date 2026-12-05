import SpriteKit

/// 敌人 —— 用 ht 系列怪物精灵，简单追逐 AI
final class Enemy: SKSpriteNode {

    var hp: Int = 40
    private var frames: [SKTexture] = []
    private var speed: CGFloat

    init(position: CGPoint, speed: CGFloat = 70) {
        let frames = SpriteStore.shared.enemyFrames()
        let first = frames.first ?? SKTexture(imageNamed: "ht_0")
        super.init(texture: first, color: .clear, size: CGSize(width: 70, height: 80))
        self.frames = frames
        self.speed = speed
        self.position = position
        zPosition = 15

        let anim = SKAction.animate(with: frames, timePerFrame: 0.15)
        run(.repeatForever(anim), withKey: "walk")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 朝主角移动
    func chase(_ hero: Hero, dt: TimeInterval) {
        let dx = hero.position.x - position.x
        let dy = hero.position.y - position.y
        let dist = hypot(dx, dy)
        guard dist > 1 else { return }
        position.x += (dx / dist) * speed * CGFloat(dt)
        position.y += (dy / dist) * speed * CGFloat(dt)
    }

    func hit() -> Bool {
        hp -= 10
        let flash = SKAction.sequence([
            .colorize(with: .white, colorBlendFactor: 0.9, duration: 0.06),
            .colorize(withColorBlendFactor: 0.0, duration: 0.06)
        ])
        run(flash)
        return hp <= 0
    }
}
