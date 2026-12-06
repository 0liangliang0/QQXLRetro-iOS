import SpriteKit

/// 主角 —— 三职业、等级成长、装备加成、双技能
final class Hero: SKSpriteNode {

    var save: GameSave
    var hp: Int
    var mp: Int

    var onStatsChanged: (() -> Void)?
    var onExpGained: ((Int, Bool) -> Void)?   // (获得经验, 是否升级)
    var onDefeated: (() -> Void)?

    private var walkFrames: [SKTexture] = []
    private var isAttacking = false
    private var facingRight = true
    private var invincible = false

    var maxHP: Int { save.maxHP() }
    var maxMP: Int { save.maxMP() }
    var attackPower: Int {
        let weapon = weaponLibrary.first { $0.id == save.equippedWeapon }
        return save.attack() + (weapon?.attackBonus ?? 0)
    }

    init(save: GameSave) {
        self.save = save
        self.hp = save.maxHP()
        self.mp = save.maxMP()

        let frames = SpriteStore.shared.frames(save.profession.frames)
        let first = frames.first ?? SKTexture(imageNamed: "he0_24")
        super.init(texture: first, color: .clear, size: CGSize(width: 150, height: 104))
        self.walkFrames = frames
        zPosition = 20

        let walk = SKAction.animate(with: frames, timePerFrame: 0.15)
        run(.repeatForever(walk), withKey: "walk")
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// 切换职业（重置属性）
    func changeProfession(_ newProf: Profession) {
        save.profession = newProf
        let frames = SpriteStore.shared.frames(newProf.frames)
        self.walkFrames = frames
        texture = frames.first
        let walk = SKAction.animate(with: frames, timePerFrame: 0.15)
        removeAction(forKey: "walk")
        run(.repeatForever(walk), withKey: "walk")
        hp = maxHP
        mp = maxMP
        onStatsChanged?()
    }

    func move(by velocity: CGVector, dt: TimeInterval, minY: CGFloat, maxY: CGFloat, width: CGFloat) {
        let speed: CGFloat = 280
        position.x += velocity.dx * speed * CGFloat(dt)
        position.y += velocity.dy * speed * CGFloat(dt)

        let halfW = size.width / 2
        let halfH = size.height / 2
        position.x = max(halfW, min(position.x, width - halfW))
        position.y = max(minY + halfH, min(position.y, maxY - halfH))

        if velocity.dx > 0.1 { facingRight = true }
        else if velocity.dx < -0.1 { facingRight = false }
        xScale = facingRight ? 1 : -1
    }

    /// 释放技能；kind 0=单体 1=群攻；返回是否成功
    func castSkill(kind: Int, at target: CGPoint) -> Bool {
        let cost = kind == 0 ? 12 : 25
        guard !isAttacking, mp >= cost else { return false }
        isAttacking = true
        mp -= cost
        onStatsChanged?()

        let frames = SpriteStore.shared.skillFrames(kind: kind)
        let effect = SKSpriteNode(texture: frames.first)
        effect.position = CGPoint(x: target.x - position.x, y: target.y - position.y)
        let sizeF: CGFloat = kind == 0 ? 90 : 160
        effect.size = CGSize(width: sizeF, height: sizeF)
        effect.zPosition = 40
        if !facingRight { effect.xScale = -1 }
        addChild(effect)

        let anim = SKAction.animate(with: frames, timePerFrame: 0.06)
        effect.run(.sequence([anim, .fadeOut(withDuration: 0.15), .removeFromParent()]))

        let wait = SKAction.wait(forDuration: kind == 0 ? 0.35 : 0.6)
        run(.sequence([wait, SKAction.run { [weak self] in self?.isAttacking = false }]))
        return true
    }

    func takeDamage(_ amount: Int) {
        guard !invincible else { return }
        hp = max(0, hp - amount)
        onStatsChanged?()
        invincible = true
        let blink = SKAction.sequence([
            .colorize(with: .red, colorBlendFactor: 0.8, duration: 0.1),
            .colorize(withColorBlendFactor: 0.0, duration: 0.1)
        ])
        run(blink)
        run(.wait(forDuration: 0.3)) { [weak self] in self?.invincible = false }
        if hp <= 0 { onDefeated?() }
    }

    func heal(_ amount: Int) {
        hp = min(maxHP, hp + amount)
        onStatsChanged?()
    }

    func restoreMP(_ amount: Int) {
        mp = min(maxMP, mp + amount)
        onStatsChanged?()
    }

    /// 获得经验，返回是否升级
    func gainExp(_ amount: Int) -> Bool {
        save.exp += amount
        var leveled = false
        while save.exp >= save.expToNext() {
            save.exp -= save.expToNext()
            save.level += 1
            leveled = true
        }
        if leveled {
            hp = maxHP
            mp = maxMP
        }
        onExpGained?(amount, leveled)
        onStatsChanged?()
        return leveled
    }

    func revive() {
        hp = maxHP
        mp = maxMP
    }
}
