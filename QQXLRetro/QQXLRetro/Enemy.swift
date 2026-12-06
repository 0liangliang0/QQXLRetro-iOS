import SpriteKit

/// 敌人类型
enum EnemyTier {
    case normal, elite, boss

    var hpMultiplier: Int {
        switch self { case .normal: return 1; case .elite: return 2; case .boss: return 6 }
    }
    var speed: CGFloat {
        switch self { case .normal: return 65; case .elite: return 85; case .boss: return 45 }
    }
    var damage: Int {
        switch self { case .normal: return 6; case .elite: return 11; case .boss: return 20 }
    }
    var exp: Int {
        switch self { case .normal: return 20; case .elite: return 50; case .boss: return 200 }
    }
    var scale: CGFloat {
        switch self { case .normal: return 1.0; case .elite: return 1.3; case .boss: return 2.0 }
    }
    var name: String {
        switch self { case .normal: return "妖怪"; case .elite: return "精英"; case .boss: return "BOSS" }
    }
}

/// 敌人 —— 追逐 AI + 三档难度
final class Enemy: SKSpriteNode {

    let tier: EnemyTier
    var hp: Int
    let maxHp: Int
    private var frames: [SKTexture] = []
    private var moveSpeed: CGFloat
    private var hpBarFill: SKShapeNode?

    init(tier: EnemyTier, position: CGPoint, level: Int) {
        self.tier = tier
        let baseHP = 30 + level * 8
        self.maxHp = baseHP * tier.hpMultiplier
        self.hp = maxHp
        self.moveSpeed = tier.speed

        let all = SpriteStore.shared.monsterFrames()
        let boss = SpriteStore.shared.bossFrames()
        let chosen = tier == .boss ? boss : all.randomElement() ?? all[0]
        let first = chosen.first ?? SKTexture(imageNamed: "he0_0")

        super.init(texture: first, color: .clear, size: CGSize(width: 96, height: 96))
        self.frames = chosen
        self.position = position
        zPosition = 15
        setScale(tier.scale)

        let anim = SKAction.animate(with: chosen, timePerFrame: 0.18)
        run(.repeatForever(anim), withKey: "walk")

        // 血条
        let barBg = SKShapeNode(rectOf: CGSize(width: 60, height: 6), cornerRadius: 3)
        barBg.fillColor = .black
        barBg.strokeColor = .clear
        barBg.position = CGPoint(x: 0, y: 50)
        addChild(barBg)

        let fill = SKShapeNode(rectOf: CGSize(width: 56, height: 4), cornerRadius: 2)
        fill.fillColor = tier == .boss ? .orange : .green
        fill.strokeColor = .clear
        fill.position = CGPoint(x: 0, y: 50)
        addChild(fill)
        hpBarFill = fill
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func chase(_ hero: Hero, dt: TimeInterval) {
        let dx = hero.position.x - position.x
        let dy = hero.position.y - position.y
        let dist = hypot(dx, dy)
        guard dist > 1 else { return }
        position.x += (dx / dist) * moveSpeed * CGFloat(dt)
        position.y += (dy / dist) * moveSpeed * CGFloat(dt)
    }

    /// 受击，返回是否死亡
    func hit(damage: Int) -> Bool {
        hp -= damage
        let flash = SKAction.sequence([
            .colorize(with: .white, colorBlendFactor: 0.9, duration: 0.06),
            .colorize(withColorBlendFactor: 0.0, duration: 0.06)
        ])
        run(flash)
        let ratio = max(0, CGFloat(hp) / CGFloat(maxHp))
        hpBarFill?.xScale = ratio
        hpBarFill?.position.x = -56 * (1 - ratio) / 2
        return hp <= 0
    }
}
