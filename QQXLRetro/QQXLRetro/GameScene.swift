import SpriteKit

/// 游戏主场景 —— 完整离线单机 RPG
/// 三职业 / 等级成长 / 装备 / 双技能 / 三地图 / BOSS / 存档 / 音效
final class GameScene: SKScene {

    // MARK: - 状态
    private var save: GameSave!
    private var hero: Hero!
    private var joystick: VirtualJoystick!
    private var enemies: [Enemy] = []
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private var bossTimer: TimeInterval = 0
    private var mpRegenTimer: TimeInterval = 0
    private var currentScene: MapScene = .liai
    private var isPaused = false
    private var bossAlive = false

    // 技能冷却
    private var skill1CD: TimeInterval = 0
    private var skill2CD: TimeInterval = 0

    // MARK: - UI
    private var hpBar: SKShapeNode!
    private var mpBar: SKShapeNode!
    private var expBar: SKShapeNode!
    private var infoLabel: SKLabelNode!
    private var sceneLabel: SKLabelNode!
    private var skill1Btn: SKShapeNode!
    private var skill2Btn: SKShapeNode!
    private var skill1CDLabel: SKLabelNode!
    private var skill2CDLabel: SKLabelNode!
    private var pauseBtn: SKShapeNode!
    private var mapBtn: SKShapeNode!
    private var toastLabel: SKLabelNode!
    private var bossHPBar: SKShapeNode?
    private var bossHPBg: SKShapeNode?

    private let W: CGFloat = 750
    private let H: CGFloat = 1334

    override func didMove(to view: SKView) {
        save = SaveManager.shared.load()
        SoundManager.shared.setEnabled(save.soundEnabled)
        backgroundColor = SKColor(red: 0.08, green: 0.12, blue: 0.16)
        buildMapBackground()
        buildHero()
        buildJoystick()
        buildHUD()
        buildSkillButtons()
        buildControlButtons()
        spawnEnemy()
        spawnEnemy()
        spawnEnemy()
        showToast("欢迎回来，\(save.profession.rawValue) Lv.\(save.level)")
    }

    // MARK: - 场景构建

    private func buildMapBackground() {
        childNode(withName: "bgLayer")?.removeFromParent()
        let bgLayer = SKNode()
        bgLayer.name = "bgLayer"
        bgLayer.zPosition = -10
        addChild(bgLayer)

        let sky = currentScene.sky
        let bg = SKSpriteNode(color: SKColor(red: sky.0, green: sky.1, blue: sky.2), size: size)
        bg.position = CGPoint(x: W/2, y: H/2)
        bgLayer.addChild(bg)

        let decoName = currentScene.decoration
        for _ in 0..<30 {
            let node = SKSpriteNode(texture: SpriteStore.shared.texture(decoName))
            node.size = CGSize(width: 50, height: 26)
            node.alpha = 0.10
            node.position = CGPoint(x: CGFloat.random(in: 30...(W-30)),
                                    y: CGFloat.random(in: 160...(H-280)))
            bgLayer.addChild(node)
        }

        if currentScene == .xianshan {
            for _ in 0..<6 {
                let cloud = SKSpriteNode(texture: SpriteStore.shared.texture("bd_1"))
                cloud.size = CGSize(width: 120, height: 60)
                cloud.alpha = 0.25
                cloud.position = CGPoint(x: CGFloat.random(in: 60...(W-60)),
                                         y: CGFloat.random(in: 400...(H-200)))
                bgLayer.addChild(cloud)
            }
        }
    }

    private func buildHero() {
        if hero != nil { hero.removeFromParent() }
        hero = Hero(save: save)
        hero.position = CGPoint(x: W/2, y: H/2)

        // 宠物跟随
        let pet = SKSpriteNode(texture: SpriteStore.shared.petFrames().first)
        pet.size = CGSize(width: 45, height: 45)
        pet.position = CGPoint(x: -90, y: -30)
        pet.name = "pet"
        hero.addChild(pet)
        let petAnim = SKAction.animate(with: SpriteStore.shared.petFrames(), timePerFrame: 0.2)
        pet.run(.repeatForever(petAnim))

        addChild(hero)

        hero.onStatsChanged = { [weak self] in self?.updateHUD() }
        hero.onExpGained = { [weak self] exp, leveled in
            self?.showToast(leveled ? "升级！Lv.\(self?.save.level ?? 1)" : "+\(exp) 经验")
            if leveled { SoundManager.shared.playLevelUp(); self?.saveProgress() }
        }
        hero.onDefeated = { [weak self] in
            self?.hero.revive()
            self?.showToast("你被击败了，已复活")
            SoundManager.shared.playHurt()
        }
    }

    private func buildJoystick() {
        if joystick != nil { joystick.removeFromParent() }
        joystick = VirtualJoystick()
        joystick.position = CGPoint(x: 130, y: 160)
        addChild(joystick)
    }

    private func buildHUD() {
        let header = SKSpriteNode(color: SKColor(white: 0, alpha: 0.45), size: CGSize(width: W, height: 110))
        header.position = CGPoint(x: W/2, y: H - 55)
        header.zPosition = 55
        addChild(header)

        // 血条
        hpBar = SKShapeNode(rectOf: CGSize(width: 240, height: 16), cornerRadius: 8)
        hpBar.fillColor = .red; hpBar.strokeColor = .clear
        hpBar.position = CGPoint(x: 130, y: H - 40)
        hpBar.zPosition = 60
        addChild(hpBar)
        mpBar = SKShapeNode(rectOf: CGSize(width: 240, height: 12), cornerRadius: 6)
        mpBar.fillColor = SKColor(red: 0.3, green: 0.6, blue: 1); mpBar.strokeColor = .clear
        mpBar.position = CGPoint(x: 130, y: H - 62)
        mpBar.zPosition = 60
        addChild(mpBar)
        expBar = SKShapeNode(rectOf: CGSize(width: 240, height: 8), cornerRadius: 4)
        expBar.fillColor = SKColor(red: 1, green: 0.85, blue: 0.3); expBar.strokeColor = .clear
        expBar.position = CGPoint(x: 130, y: H - 80)
        expBar.zPosition = 60
        addChild(expBar)

        infoLabel = SKLabelNode(text: "")
        infoLabel.fontName = "PingFangSC-Regular"
        infoLabel.fontSize = 13
        infoLabel.fontColor = .white
        infoLabel.position = CGPoint(x: 130, y: H - 102)
        infoLabel.zPosition = 62
        addChild(infoLabel)

        sceneLabel = SKLabelNode(text: currentScene.rawValue)
        sceneLabel.fontName = "PingFangSC-Bold"
        sceneLabel.fontSize = 20
        sceneLabel.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4)
        sceneLabel.position = CGPoint(x: W - 30, y: H - 45)
        sceneLabel.horizontalAlignmentMode = .right
        sceneLabel.zPosition = 62
        addChild(sceneLabel)

        let killsLabel = SKLabelNode(text: "击败: 0")
        killsLabel.fontName = "PingFangSC-Bold"
        killsLabel.fontSize = 15
        killsLabel.fontColor = .white
        killsLabel.name = "killsLabel"
        killsLabel.position = CGPoint(x: W - 30, y: H - 75)
        killsLabel.horizontalAlignmentMode = .right
        killsLabel.zPosition = 62
        addChild(killsLabel)

        toastLabel = SKLabelNode(text: "")
        toastLabel.fontName = "PingFangSC-Bold"
        toastLabel.fontSize = 18
        toastLabel.fontColor = SKColor(red: 1, green: 0.9, blue: 0.5)
        toastLabel.position = CGPoint(x: W/2, y: H - 160)
        toastLabel.zPosition = 70
        toastLabel.alpha = 0
        addChild(toastLabel)

        updateHUD()
    }

    private func buildSkillButtons() {
        skill1Btn = makeRoundButton(radius: 46, color: SKColor(red: 0.2, green: 0.55, blue: 0.9, alpha: 0.9),
                                    text: "技1", position: CGPoint(x: W - 200, y: 150), name: "skill1")
        skill2Btn = makeRoundButton(radius: 46, color: SKColor(red: 0.85, green: 0.4, blue: 0.2, alpha: 0.9),
                                    text: "技2", position: CGPoint(x: W - 90, y: 270), name: "skill2")
        skill1CDLabel = SKLabelNode(text: "")
        skill1CDLabel.fontSize = 14; skill1CDLabel.fontColor = .white
        skill1CDLabel.position = CGPoint(x: 0, y: -60); skill1Btn.addChild(skill1CDLabel)
        skill2CDLabel = SKLabelNode(text: "")
        skill2CDLabel.fontSize = 14; skill2CDLabel.fontColor = .white
        skill2CDLabel.position = CGPoint(x: 0, y: -60); skill2Btn.addChild(skill2CDLabel)
    }

    private func buildControlButtons() {
        pauseBtn = makeRoundButton(radius: 28, color: SKColor(white: 0.2, alpha: 0.8),
                                   text: "II", position: CGPoint(x: W - 50, y: H - 140), name: "pause")
        mapBtn = makeRoundButton(radius: 28, color: SKColor(white: 0.2, alpha: 0.8),
                                 text: "图", position: CGPoint(x: W - 120, y: H - 140), name: "map")
    }

    private func makeRoundButton(radius: CGFloat, color: SKColor, text: String, position: CGPoint, name: String) -> SKShapeNode {
        let btn = SKShapeNode(circleOfRadius: radius)
        btn.fillColor = color
        btn.strokeColor = .white
        btn.lineWidth = 2
        btn.position = position
        btn.name = name
        btn.zPosition = 100
        let label = SKLabelNode(text: text)
        label.fontName = "PingFangSC-Bold"
        label.fontSize = radius > 40 ? 20 : 16
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        addChild(btn)
        btn.addChild(label)
        return btn
    }

    private func updateHUD() {
        guard hero != nil else { return }
        let hpR = CGFloat(hero.hp)/CGFloat(hero.maxHP)
        let mpR = CGFloat(hero.mp)/CGFloat(hero.maxMP)
        let expR = CGFloat(save.exp)/CGFloat(save.expToNext())
        hpBar.xScale = max(0.01, hpR); hpBar.position.x = 130 - 240*(1-hpR)/2
        mpBar.xScale = max(0.01, mpR); mpBar.position.x = 130 - 240*(1-mpR)/2
        expBar.xScale = max(0.01, expR); expBar.position.x = 130 - 240*(1-expR)/2
        infoLabel.text = "\(save.profession.rawValue) Lv.\(save.level)  HP \(hero.hp)/\(hero.maxHP)  MP \(hero.mp)/\(hero.maxMP)"
        let weapon = weaponLibrary.first { $0.id == save.equippedWeapon }
        infoLabel.text! += "  攻 \(hero.attackPower)" + (weapon != nil ? " [\(weapon!.name)]" : "")
        if let k = childNode(withName: "killsLabel") as? SKLabelNode { k.text = "击败: \(save.kills)" }
        sceneLabel.text = currentScene.rawValue
    }

    private func showToast(_ text: String) {
        toastLabel.text = text
        toastLabel.removeAllActions()
        toastLabel.alpha = 1
        toastLabel.run(.sequence([.wait(forDuration: 1.8), .fadeOut(withDuration: 0.4)]))
    }

    // MARK: - 游戏循环

    override func update(_ currentTime: TimeInterval) {
        if lastUpdate == 0 { lastUpdate = currentTime }
        let dt = min(currentTime - lastUpdate, 0.05)
        lastUpdate = currentTime
        if isPaused { return }

        hero.move(by: joystick.velocity, dt: dt, minY: 120, maxY: H - 130, width: W)

        for enemy in enemies { enemy.chase(hero, dt: dt) }
        checkCollisions()
        updateBossBar()

        spawnTimer += dt
        if spawnTimer > 3.5 && enemies.count < 12 {
            spawnTimer = 0
            spawnEnemy()
        }

        bossTimer += dt
        if bossTimer > 45 && !bossAlive {
            bossTimer = 0
            spawnBoss()
        }

        mpRegenTimer += dt
        if mpRegenTimer >= 0.25 {
            mpRegenTimer = 0
            hero.restoreMP(3)
        }

        if skill1CD > 0 { skill1CD -= dt; skill1CDLabel.text = String(format: "%.1f", skill1CD) }
        else { skill1CDLabel.text = "" }
        if skill2CD > 0 { skill2CD -= dt; skill2CDLabel.text = String(format: "%.1f", skill2CD) }
        else { skill2CDLabel.text = "" }
    }

    private func spawnEnemy() {
        let pos = randomEdgePosition()
        let roll = CGFloat.random(in: 0...1)
        let tier: EnemyTier = roll > 0.85 ? .elite : .normal
        let enemy = Enemy(tier: tier, position: pos, level: save.level)
        addChild(enemy)
        enemies.append(enemy)
    }

    private func spawnBoss() {
        let pos = randomEdgePosition()
        let boss = Enemy(tier: .boss, position: pos, level: save.level)
        addChild(boss)
        enemies.append(boss)
        bossAlive = true
        showToast("⚠ \(currentScene.rawValue) 出现 BOSS！")

        bossHPBg = SKShapeNode(rectOf: CGSize(width: 400, height: 14), cornerRadius: 7)
        bossHPBg!.fillColor = .black; bossHPBg!.strokeColor = .red
        bossHPBg!.position = CGPoint(x: W/2, y: H - 190)
        bossHPBg!.zPosition = 65
        addChild(bossHPBg!)
        bossHPBar = SKShapeNode(rectOf: CGSize(width: 390, height: 10), cornerRadius: 5)
        bossHPBar!.fillColor = .red; bossHPBar!.strokeColor = .clear
        bossHPBar!.position = CGPoint(x: W/2, y: H - 190)
        bossHPBar!.zPosition = 66
        addChild(bossHPBar!)
    }

    private func randomEdgePosition() -> CGPoint {
        switch Int.random(in: 0...3) {
        case 0: return CGPoint(x: CGFloat.random(in: 50...(W-50)), y: H - 130)
        case 1: return CGPoint(x: 50, y: CGFloat.random(in: 200...(H-200)))
        case 2: return CGPoint(x: W - 50, y: CGFloat.random(in: 200...(H-200)))
        default: return CGPoint(x: CGFloat.random(in: 50...(W-50)), y: 180)
        }
    }

    private func checkCollisions() {
        for enemy in enemies {
            let dx = hero.position.x - enemy.position.x
            let dy = hero.position.y - enemy.position.y
            if hypot(dx, dy) < 52 * enemy.tier.scale {
                hero.takeDamage(enemy.tier.damage)
                SoundManager.shared.playHurt()
            }
        }
    }

    // MARK: - 技能释放

    private func castSkill(kind: Int) {
        if kind == 1 && skill1CD > 0 { return }
        if kind == 2 && skill2CD > 0 { return }

        // 找目标
        var target = CGPoint(x: hero.position.x, y: hero.position.y + 100)
        var minDist: CGFloat = .greatestFiniteMagnitude
        for enemy in enemies {
            let d = hypot(hero.position.x - enemy.position.x, hero.position.y - enemy.position.y)
            if d < minDist { minDist = d; target = enemy.position }
        }

        guard hero.castSkill(kind: kind == 1 ? 0 : 1, at: target) else {
            showToast("法力不足"); return
        }
        SoundManager.shared.playSkill()
        if kind == 1 { skill1CD = 1.2 } else { skill2CD = 3.0 }

        let range: CGFloat = kind == 1 ? 170 : 260
        let damage = hero.attackPower + (kind == 1 ? 0 : 10)

        // 命中判定
        var toRemove: [Enemy] = []
        for enemy in enemies {
            let d = hypot(hero.position.x - enemy.position.x, hero.position.y - enemy.position.y)
            guard d < range else { continue }
            if enemy.hit(damage: damage) {
                toRemove.append(enemy)
                save.kills += 1
                let leveled = hero.gainExp(enemy.tier.exp)
                if enemy.tier == .boss { bossAlive = false; clearBossBar() }
                SoundManager.shared.playKill()
                spawnDeathEffect(at: enemy.position)
                if leveled { saveProgress() }
            }
        }
        for e in toRemove { e.removeFromParent(); enemies.removeAll { $0 === e } }
        updateHUD()
    }

    private func clearBossBar() {
        bossHPBar?.removeFromParent(); bossHPBg?.removeFromParent()
        bossHPBar = nil; bossHPBg = nil
    }

    private func updateBossBar() {
        guard let boss = enemies.first(where: { $0.tier == .boss }), let bar = bossHPBar else { return }
        let ratio = CGFloat(boss.hp)/CGFloat(boss.maxHp)
        bar.xScale = max(0.01, ratio)
        bar.position.x = W/2 - 390*(1-ratio)/2
    }

    private func spawnDeathEffect(at point: CGPoint) {
        let fx = SKSpriteNode(texture: SpriteStore.shared.wingFrames().first)
        fx.position = point
        fx.size = CGSize(width: 90, height: 90)
        fx.zPosition = 45
        addChild(fx)
        fx.run(.sequence([.animate(with: SpriteStore.shared.wingFrames(), timePerFrame: 0.05),
                          .fadeOut(withDuration: 0.2), .removeFromParent()]))
    }

    // MARK: - 触摸输入

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let loc = touch.location(in: self)
            let node = atPoint(loc)

            // 暂停菜单中的按钮（zPosition 200，位于最上层）
            if childNode(withName: "menuLayer") != nil {
                let hitName = resolveMenuHit(node.name ?? "", at: loc, in: node)
                handleMenuClick(hitName)
                continue
            }

            // 游戏按钮：向上查找父节点的业务 name（点到 label 也能触发）
            let hit = resolveGameButtonHit(node)
            switch hit {
            case "skill1": castSkill(kind: 1); continue
            case "skill2": castSkill(kind: 2); continue
            case "pause": togglePause(); continue
            case "map": showMapMenu(); continue
            default: break
            }

            joystick.touchesBegan([touch], in: self)
        }
    }

    /// 向上遍历父节点找到按钮的业务 name
    private func resolveGameButtonHit(_ node: SKNode) -> String {
        var current: SKNode? = node
        while let n = current {
            if let name = n.name, ["skill1", "skill2", "pause", "map"].contains(name) {
                return name
            }
            current = n.parent
        }
        return ""
    }

    /// 点击菜单按钮的子节点（label）时，向上找到带业务 name 的父节点
    private func resolveMenuHit(_ name: String, at loc: CGPoint, in node: SKNode) -> String {
        if name.hasPrefix("prof_") || name.hasPrefix("weapon_") || name.hasPrefix("map_") ||
           name == "resume" || name == "sound" {
            return name
        }
        // 点在 label 上：检查父节点
        if let parent = node.parent, let pname = parent.name {
            if pname.hasPrefix("prof_") || pname.hasPrefix("weapon_") || pname.hasPrefix("map_") ||
               pname == "resume" || pname == "sound" {
                return pname
            }
        }
        // 兜底：按位置查找最近的菜单按钮
        if let layer = childNode(withName: "menuLayer") {
            for child in layer.children {
                guard let cname = child.name,
                      cname.hasPrefix("prof_") || cname.hasPrefix("weapon_") ||
                      cname.hasPrefix("map_") || cname == "resume" || cname == "sound" else { continue }
                if child.contains(convert(loc, to: child)) { return cname }
            }
        }
        return name
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.touchesMoved(touches, in: self)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.touchesEnded(touches)
    }

    // MARK: - 暂停 / 菜单

    private func togglePause() {
        isPaused.toggle()
        SoundManager.shared.playClick()
        if isPaused { showPauseMenu() } else { removeMenu() }
    }

    private func removeMenu() {
        childNode(withName: "menuLayer")?.removeFromParent()
    }

    private func showPauseMenu() {
        removeMenu()
        let layer = SKNode(); layer.name = "menuLayer"; layer.zPosition = 200
        addChild(layer)
        let bg = SKSpriteNode(color: SKColor(white: 0, alpha: 0.75), size: size)
        bg.position = CGPoint(x: W/2, y: H/2)
        layer.addChild(bg)

        let title = SKLabelNode(text: "游戏暂停")
        title.fontName = "PingFangSC-Bold"; title.fontSize = 30
        title.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4)
        title.position = CGPoint(x: W/2, y: H/2 + 220)
        layer.addChild(title)

        // 职业切换
        let profLabel = SKLabelNode(text: "选择职业（当前：\(save.profession.rawValue)）")
        profLabel.fontSize = 16; profLabel.fontColor = .lightGray
        profLabel.position = CGPoint(x: W/2, y: H/2 + 150)
        layer.addChild(profLabel)

        for (i, prof) in Profession.allCases.enumerated() {
            let btn = menuButton(text: prof.rawValue, sub: prof.desc,
                                 position: CGPoint(x: W/2, y: H/2 + 90 - CGFloat(i)*70), name: "prof_\(prof.rawValue)")
            layer.addChild(btn)
        }

        // 装备切换
        let eqLabel = SKLabelNode(text: "武器装备")
        eqLabel.fontSize = 16; eqLabel.fontColor = .lightGray
        eqLabel.position = CGPoint(x: W/2, y: H/2 - 160)
        layer.addChild(eqLabel)
        for (i, weapon) in weaponLibrary.enumerated() {
            let owned = save.ownedWeapons.contains(weapon.id)
            let equipped = save.equippedWeapon == weapon.id
            let label = equipped ? "\(weapon.name) ✓" : (owned ? weapon.name : "??? +\(weapon.attackBonus)")
            let btn = menuButton(text: label, sub: "+\(weapon.attackBonus) 攻击",
                                 position: CGPoint(x: W/2 - 170 + CGFloat(i%3)*170, y: H/2 - 210 - CGFloat(i/3)*60),
                                 name: "weapon_\(weapon.id)")
            btn.alpha = owned ? 1 : 0.4
            layer.addChild(btn)
        }

        let soundTxt = save.soundEnabled ? "音效: 开" : "音效: 关"
        layer.addChild(menuButton(text: soundTxt, sub: "", position: CGPoint(x: W/2, y: H/2 - 350), name: "sound"))
        layer.addChild(menuButton(text: "继续游戏", sub: "", position: CGPoint(x: W/2, y: H/2 - 420), name: "resume"))
    }

    private func showMapMenu() {
        isPaused = true
        removeMenu()
        let layer = SKNode(); layer.name = "menuLayer"; layer.zPosition = 200
        addChild(layer)
        let bg = SKSpriteNode(color: SKColor(white: 0, alpha: 0.75), size: size)
        bg.position = CGPoint(x: W/2, y: H/2)
        layer.addChild(bg)

        let title = SKLabelNode(text: "选择地图")
        title.fontName = "PingFangSC-Bold"; title.fontSize = 28
        title.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4)
        title.position = CGPoint(x: W/2, y: H/2 + 180)
        layer.addChild(title)

        for (i, map) in MapScene.allCases.enumerated() {
            let btn = menuButton(text: map.rawValue, sub: "",
                                 position: CGPoint(x: W/2, y: H/2 + 60 - CGFloat(i)*90), name: "map_\(map.rawValue)")
            layer.addChild(btn)
        }
        layer.addChild(menuButton(text: "返回", sub: "", position: CGPoint(x: W/2, y: H/2 - 250), name: "resume"))
    }

    private func menuButton(text: String, sub: String, position: CGPoint, name: String) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: 300, height: 52), cornerRadius: 10)
        btn.fillColor = SKColor(red: 0.2, green: 0.25, blue: 0.35, alpha: 0.95)
        btn.strokeColor = SKColor(red: 0.5, green: 0.65, blue: 0.9)
        btn.lineWidth = 2
        btn.position = position
        btn.name = name
        let label = SKLabelNode(text: text)
        label.fontName = "PingFangSC-Bold"; label.fontSize = 18; label.fontColor = .white
        label.verticalAlignmentMode = .center
        if !sub.isEmpty { label.position = CGPoint(x: 0, y: 8) }
        btn.addChild(label)
        if !sub.isEmpty {
            let s = SKLabelNode(text: sub)
            s.fontName = "PingFangSC-Regular"; s.fontSize = 12; s.fontColor = .lightGray
            s.position = CGPoint(x: 0, y: -12)
            btn.addChild(s)
        }
        return btn
    }

    /// 菜单点击处理（在 touchesBegan 里被调用）
    private func handleMenuClick(_ name: String) {
        SoundManager.shared.playClick()
        if name == "resume" {
            isPaused = false
            removeMenu()
            return
        }
        if name == "sound" {
            save.soundEnabled.toggle()
            SoundManager.shared.setEnabled(save.soundEnabled)
            saveProgress()
            showPauseMenu()
            return
        }
        if name.hasPrefix("prof_") {
            let raw = String(name.dropFirst(5))
            if let prof = Profession(rawValue: raw) {
                hero.changeProfession(prof)
                saveProgress()
                showPauseMenu()
            }
            return
        }
        if name.hasPrefix("weapon_") {
            let id = String(name.dropFirst(7))
            if save.ownedWeapons.contains(id) {
                save.equippedWeapon = id
                // 解锁下一级武器
                if let idx = weaponLibrary.firstIndex(where: { $0.id == id }), idx + 1 < weaponLibrary.count {
                    let next = weaponLibrary[idx+1].id
                    if !save.ownedWeapons.contains(next) { save.ownedWeapons.append(next) }
                }
                saveProgress()
                updateHUD()
                showPauseMenu()
            }
            return
        }
        if name.hasPrefix("map_") {
            let raw = String(name.dropFirst(4))
            if let map = MapScene(rawValue: raw) {
                currentScene = map
                buildMapBackground()
                removeMenu()
                isPaused = false
                for e in enemies { e.removeFromParent() }
                enemies.removeAll()
                bossAlive = false
                clearBossBar()
                spawnEnemy(); spawnEnemy()
                showToast("进入 \(map.rawValue)")
            }
            return
        }
    }

    private func saveProgress() {
        save.highestLevel = max(save.highestLevel, save.level)
        SaveManager.shared.save(save)
    }
}
