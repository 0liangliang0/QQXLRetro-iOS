import SpriteKit

/// 主角 —— 用 he0 系列角色精灵，支持行走动画、朝向、技能释放
final class Hero: SKSpriteNode {

    var hp: Int = 100 { didSet { onHPChanged?(hp) } }
    var maxHP: Int = 100
    var mp: Int = 60  { didSet { onMPChanged?(mp) } }
    var maxMP: Int = 60
    var facingRight = true

    var onHPChanged: ((Int) -> Void)?
    var onMPChanged: ((Int) -> Void)?

    private var walkFrames: [SKTexture] = []
    private var isAttacking = false

    init() {
        let frames = SpriteStore.shared.heroFrames()
        let first = frames.first ?? SKTexture(imageNamed: "he0_0")
        super.init(texture: first, color: .clear, size: CGSize(width: 120, height: 80))
        self.walkFrames = frames
        zPosition = 20

        // 行走循环动画
        let walk = SKAction.animate(with: frames, timePerFrame: 0.12)
        run(.repeatForever(walk), withKey: "walk")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 按摇杆方向移动，速度 260 点/秒
    func move(by velocity: CGVector, dt: TimeInterval) {
        let speed: CGFloat = 260
        position.x += velocity.dx * speed * CGFloat(dt)
        position.y += velocity.dy * speed * CGFloat(dt)

        // 边界限制
        let halfW = size.width / 2
        let halfH = size.height / 2
        position.x = max(halfW, min(position.x, 750 - halfW))
        position.y = max(halfH + 120, min(position.y, 1334 - halfH - 200))

        if velocity.dx > 0.1 { facingRight = true }
        else if velocity.dx < -0.1 { facingRight = false }
        xScale = facingRight ? 1 : -1
    }

    /// 释放技能：播放 pt 系列特效，消耗法力，带冷却
    func castSkill(at target: CGPoint) {
        guard !isAttacking, mp >= 15 else { return }
        isAttacking = true
        mp -= 15

        let frames = SpriteStore.shared.skillFrames()
        let effect = SKSpriteNode(texture: frames.first)
        effect.position = CGPoint(x: target.x - position.x, y: target.y - position.y)
        effect.size = CGSize(width: 90, height: 90)
        effect.zPosition = 40
        addChild(effect)

        let anim = SKAction.animate(with: frames, timePerFrame: 0.06)
        let fade = SKAction.fadeOut(withDuration: 0.15)
        let remove = SKAction.removeFromParent()
        effect.run(.sequence([anim, fade, remove]))

        let wait = SKAction.wait(forDuration: 0.5)
        run(.sequence([wait, SKAction.run { [weak self] in self?.isAttacking = false }]))
    }

    func takeDamage(_ amount: Int) {
        hp = max(0, hp - amount)
        let blink = SKAction.sequence([
            .colorize(with: .red, colorBlendFactor: 0.7, duration: 0.08),
            .colorize(withColorBlendFactor: 0.0, duration: 0.08)
        ])
        run(blink)
    }

    func heal(_ amount: Int) { hp = min(maxHP, hp + amount) }
    func restoreMP(_ amount: Int) { mp = min(maxMP, mp + amount) }
}
