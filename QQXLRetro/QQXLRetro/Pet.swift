import SpriteKit

/// 战斗宠物 —— 跟随主角、自动索敌、自动攻击、可升级、死亡后复活
final class Pet: SKSpriteNode {

    let def: PetDef
    var level: Int
    var hp: Int
    var maxHP: Int { def.baseHP + (level - 1) * 15 }
    var attack: Int { def.baseAttack + (level - 1) * 3 }

    private var frames: [SKTexture] = []
    private var attackTimer: TimeInterval = 0
    private var respawnTimer: TimeInterval = 0
    private var isDead = false
    private var followOffset = CGPoint(x: -90, y: -30)

    /// 攻击命中回调（由 GameScene 处理伤害与击杀）
    var onAttack: ((_ enemy: Enemy, _ damage: Int) -> Void)?
    var onStateChanged: (() -> Void)?

    init(def: PetDef, level: Int) {
        self.def = def
        self.level = level
        self.hp = def.baseHP + (level - 1) * 15

        let textures = SpriteStore.shared.frames(def.frames)
        self.frames = textures.isEmpty ? [SpriteStore.shared.texture("a0_0")] : textures
        super.init(texture: self.frames.first, color: .clear, size: CGSize(width: 84, height: 84))
        self.zPosition = 19
        self.name = "battlePet"

        let anim = SKAction.animate(with: self.frames, timePerFrame: 0.18)
        run(.repeatForever(anim), withKey: "petAnim")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 每帧更新：跟随主角 + 自动攻击最近的敌人（在主角附近）
    func update(dt: TimeInterval, hero: Hero, enemies: [Enemy]) {
        if isDead {
            respawnTimer -= dt
            if respawnTimer <= 0 { respawn(hero: hero) }
            return
        }

        // 平滑跟随主角（世界坐标，pet 直接加在 scene 上）
        let target = CGPoint(x: hero.position.x + followOffset.x,
                             y: hero.position.y + followOffset.y)
        let dx = target.x - position.x
        let dy = target.y - position.y
        let dist = hypot(dx, dy)
        if dist > 8 {
            let step: CGFloat = min(dist, 420 * CGFloat(dt))
            position.x += dx / dist * step
            position.y += dy / dist * step
        }
        // 朝向
        xScale = dx < 0 ? -1 : 1

        // 自动索敌：主角 200 范围内最近的敌人
        attackTimer -= dt
        guard attackTimer <= 0 else { return }
        var nearest: Enemy?
        var minD: CGFloat = 200
        for e in enemies {
            let d = hypot(hero.position.x - e.position.x, hero.position.y - e.position.y)
            if d < minD { minD = d; nearest = e }
        }
        guard let targetEnemy = nearest else { return }

        attackTimer = 1.0
        performAttack(at: targetEnemy)
        onAttack?(targetEnemy, attack)
    }

    private func performAttack(at enemy: Enemy) {
        let dir = CGVector(dx: enemy.position.x - position.x,
                           dy: enemy.position.y - position.y)
        let length = max(1, hypot(dir.dx, dir.dy))
        let norm = CGVector(dx: dir.dx / length, dy: dir.dy / length)

        // 宠物弹幕
        let bullet = SKSpriteNode(texture: SpriteStore.shared.texture("pt_1"))
        bullet.size = CGSize(width: 26, height: 26)
        bullet.position = position
        bullet.zPosition = 44
        parent?.addChild(bullet)
        let travel = CGVector(dx: norm.dx * min(length, 180), dy: norm.dy * min(length, 180))
        let move = SKAction.move(by: travel, duration: 0.22)
        bullet.run(.sequence([move, .fadeOut(withDuration: 0.1), .removeFromParent()]))
    }

    /// 宠物被敌人攻击
    func takeDamage(_ amount: Int) {
        guard !isDead else { return }
        hp = max(0, hp - amount)
        onStateChanged?()
        if hp <= 0 {
            isDead = true
            respawnTimer = 6
            alpha = 0.25
            removeAction(forKey: "petAnim")
        }
    }

    private func respawn(hero: Hero) {
        isDead = false
        hp = maxHP
        alpha = 1
        position = CGPoint(x: hero.position.x + followOffset.x,
                           y: hero.position.y + followOffset.y)
        let anim = SKAction.animate(with: frames, timePerFrame: 0.18)
        run(.repeatForever(anim), withKey: "petAnim")
        onStateChanged?()
    }

    func healFull() {
        hp = maxHP
        onStateChanged?()
    }

    func gainLevels(_ count: Int) {
        level += count
        hp = maxHP
        onStateChanged?()
    }
}
