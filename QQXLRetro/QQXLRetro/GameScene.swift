import SpriteKit

/// 游戏主场景 —— 复刻《QQ降龙》核心玩法：虚拟摇杆移动 + 技能释放 + 怪物追逐
/// 纯离线单机，无任何网络依赖
final class GameScene: SKScene {

    private var hero: Hero!
    private var joystick: VirtualJoystick!
    private var enemies: [Enemy] = []
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private var mpRegenTimer: TimeInterval = 0

    // HUD
    private var hpBar: SKShapeNode!
    private var mpBar: SKShapeNode!
    private var hpLabel: SKLabelNode!
    private var killLabel: SKLabelNode!
    private var skillButton: SKShapeNode!
    private var skillCooldown: TimeInterval = 0

    private var kills = 0
    private let designWidth: CGFloat = 750
    private let designHeight: CGFloat = 1334

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.09, green: 0.12, blue: 0.16)
        buildMapBackground()
        buildHero()
        buildJoystick()
        buildHUD()
        buildSkillButton()
        spawnEnemy()
        spawnEnemy()
    }

    // MARK: - 场景构建

    /// 用 wg 翅膀特效与 pt 特效拼一个简易的仙侠地图背景
    private func buildMapBackground() {
        let bg = SKSpriteNode(color: SKColor(red: 0.10, green: 0.16, blue: 0.14), size: size)
        bg.position = CGPoint(x: designWidth / 2, y: designHeight / 2)
        bg.zPosition = -10
        addChild(bg)

        // 地面纹理装饰：用精灵图平铺营造地图感
        let deco = SpriteStore.shared.frames(prefix: "pt", count: 8)
        for i in 0..<24 {
            let node = SKSpriteNode(texture: deco[i % deco.count])
            node.size = CGSize(width: 60, height: 30)
            node.alpha = 0.12
            node.position = CGPoint(
                x: CGFloat.random(in: 40...(designWidth - 40)),
                y: CGFloat.random(in: 150...(designHeight - 260))
            )
            node.zPosition = -5
            addChild(node)
        }

        let title = SKLabelNode(text: "QQ降龙 · 单机怀旧版")
        title.fontName = "PingFangSC-Bold"
        title.fontSize = 22
        title.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.4)
        title.position = CGPoint(x: designWidth / 2, y: designHeight - 60)
        title.zPosition = 50
        addChild(title)

        let tip = SKLabelNode(text: "拖动左下摇杆移动 · 点击右下技能攻击")
        tip.fontName = "PingFangSC-Regular"
        tip.fontSize = 15
        tip.fontColor = .lightGray
        tip.position = CGPoint(x: designWidth / 2, y: designHeight - 92)
        tip.zPosition = 50
        addChild(tip)
    }

    private func buildHero() {
        hero = Hero()
        hero.position = CGPoint(x: designWidth / 2, y: designHeight / 2)
        addChild(hero)
    }

    private func buildJoystick() {
        joystick = VirtualJoystick()
        joystick.position = CGPoint(x: 130, y: 160)
        addChild(joystick)
    }

    private func buildHUD() {
        // 血条 / 蓝条背景
        let barBg = SKShapeNode(rectOf: CGSize(width: 260, height: 18), cornerRadius: 9)
        barBg.fillColor = SKColor(white: 0, alpha: 0.5)
        barBg.strokeColor = .clear
        barBg.position = CGPoint(x: 150, y: designHeight - 130)
        barBg.zPosition = 60
        addChild(barBg)

        hpBar = SKShapeNode(rectOf: CGSize(width: 250, height: 12), cornerRadius: 6)
        hpBar.fillColor = .red
        hpBar.strokeColor = .clear
        hpBar.position = CGPoint(x: 150, y: designHeight - 130)
        hpBar.zPosition = 61
        addChild(hpBar)

        mpBar = SKShapeNode(rectOf: CGSize(width: 250, height: 12), cornerRadius: 6)
        mpBar.fillColor = SKColor(red: 0.3, green: 0.6, blue: 1)
        mpBar.strokeColor = .clear
        mpBar.position = CGPoint(x: 150, y: designHeight - 156)
        mpBar.zPosition = 61
        addChild(mpBar)

        hpLabel = SKLabelNode(text: "HP 100/100")
        hpLabel.fontName = "PingFangSC-Regular"
        hpLabel.fontSize = 14
        hpLabel.fontColor = .white
        hpLabel.position = CGPoint(x: 150, y: designHeight - 178)
        hpLabel.zPosition = 62
        addChild(hpLabel)

        killLabel = SKLabelNode(text: "击败: 0")
        killLabel.fontName = "PingFangSC-Bold"
        killLabel.fontSize = 16
        killLabel.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4)
        killLabel.position = CGPoint(x: designWidth - 100, y: designHeight - 140)
        killLabel.zPosition = 62
        addChild(killLabel)

        hero.onHPChanged = { [weak self] hp in self?.updateHUD() }
        hero.onMPChanged = { [weak self] mp in self?.updateHUD() }
        updateHUD()
    }

    private func buildSkillButton() {
        skillButton = SKShapeNode(circleOfRadius: 52)
        skillButton.fillColor = SKColor(red: 0.85, green: 0.35, blue: 0.2, alpha: 0.85)
        skillButton.strokeColor = .white
        skillButton.lineWidth = 3
        skillButton.position = CGPoint(x: designWidth - 110, y: 170)
        skillButton.zPosition = 100
        skillButton.name = "skill"
        addChild(skillButton)

        let label = SKLabelNode(text: "斩")
        label.fontName = "PingFangSC-Bold"
        label.fontSize = 30
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.position = .zero
        skillButton.addChild(label)
    }

    private func updateHUD() {
        let hpRatio = CGFloat(hero.hp) / CGFloat(hero.maxHP)
        let mpRatio = CGFloat(hero.mp) / CGFloat(hero.maxMP)
        hpBar.xScale = max(0.01, hpRatio)
        hpBar.position.x = 150 - (250 * (1 - hpRatio)) / 2
        mpBar.xScale = max(0.01, mpRatio)
        mpBar.position.x = 150 - (250 * (1 - mpRatio)) / 2
        hpLabel.text = "HP \(hero.hp)/\(hero.maxHP)    MP \(hero.mp)/\(hero.maxMP)"
    }

    // MARK: - 游戏循环（对应原作 16ms 帧循环）

    override func update(_ currentTime: TimeInterval) {
        if lastUpdate == 0 { lastUpdate = currentTime }
        let dt = min(currentTime - lastUpdate, 0.05)
        lastUpdate = currentTime

        hero.move(by: joystick.velocity, dt: dt)

        for enemy in enemies { enemy.chase(hero, dt: dt) }
        checkCollisions()

        spawnTimer += dt
        if spawnTimer > 4 && enemies.count < 8 {
            spawnTimer = 0
            spawnEnemy()
        }

        if skillCooldown > 0 { skillCooldown -= dt }

        // 法力自动回复（每秒 4 点）
        mpRegenTimer += dt
        if mpRegenTimer >= 0.25 {
            mpRegenTimer = 0
            hero.restoreMP(1)
        }
    }

    private func spawnEnemy() {
        let edge = Int.random(in: 0...3)
        let pos: CGPoint
        switch edge {
        case 0: pos = CGPoint(x: CGFloat.random(in: 50...(designWidth-50)), y: designHeight - 120)
        case 1: pos = CGPoint(x: 50, y: CGFloat.random(in: 200...(designHeight-200)))
        case 2: pos = CGPoint(x: designWidth - 50, y: CGFloat.random(in: 200...(designHeight-200)))
        default: pos = CGPoint(x: CGFloat.random(in: 50...(designWidth-50)), y: 180)
        }
        let enemy = Enemy(position: pos)
        addChild(enemy)
        enemies.append(enemy)
    }

    private func checkCollisions() {
        for enemy in enemies {
            let dx = hero.position.x - enemy.position.x
            let dy = hero.position.y - enemy.position.y
            if hypot(dx, dy) < 55 {
                hero.takeDamage(1)
            }
        }
    }

    // MARK: - 触摸输入

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let loc = touch.location(in: self)
            if skillButton.contains(loc) {
                castSkillAtNearestEnemy()
            } else {
                joystick.touchesBegan([touch], in: self)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.touchesMoved(touches, in: self)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.touchesEnded(touches)
    }

    private func castSkillAtNearestEnemy() {
        guard skillCooldown <= 0 else { return }
        skillCooldown = 0.55

        // 找最近的敌人作为目标
        var target = CGPoint(x: hero.position.x, y: hero.position.y + 100)
        var nearest: Enemy?
        var minDist: CGFloat = .greatestFiniteMagnitude
        for enemy in enemies {
            let d = hypot(hero.position.x - enemy.position.x, hero.position.y - enemy.position.y)
            if d < minDist { minDist = d; nearest = enemy }
        }
        if let e = nearest { target = e.position }

        // 播放技能特效（纯视觉）
        hero.castSkill(at: target)

        // 命中判定：只打 160 点范围内的敌人
        guard let victim = nearest, minDist < 160 else { return }
        if victim.hit() {
            kills += 1
            killLabel.text = "击败: \(kills)"
            // 死亡特效
            spawnDeathEffect(at: victim.position)
            victim.removeFromParent()
            enemies.removeAll { $0 === victim }
        }
    }

    private func spawnDeathEffect(at point: CGPoint) {
        let frames = SpriteStore.shared.wingFrames()
        let fx = SKSpriteNode(texture: frames.first)
        fx.position = point
        fx.size = CGSize(width: 100, height: 100)
        fx.zPosition = 45
        addChild(fx)
        let anim = SKAction.animate(with: frames, timePerFrame: 0.05)
        fx.run(.sequence([anim, .fadeOut(withDuration: 0.2), .removeFromParent()]))
    }
}
