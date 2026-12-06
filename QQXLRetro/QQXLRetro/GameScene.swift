import SpriteKit
import UIKit

/// 游戏主场景 v4 —— 画质增强版 —— 完整离线单机 RPG
/// 三职业 / 等级 / 装备 / 八地图 / BOSS / 宠物战斗 / NPC / 任务 / 商城 / PK / 存档 / 音效
final class GameScene: SKScene {

    // MARK: - 状态
    private var save: GameSave!
    private var hero: Hero!
    private var joystick: VirtualJoystick!
    private var enemies: [Enemy] = []
    private var battlePet: Pet?
    private var npcNodes: [SKSpriteNode] = []
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private var bossTimer: TimeInterval = 0
    private var mpRegenTimer: TimeInterval = 0
    private var currentScene: MapScene = .liai
    private var gamePaused = false
    private var bossAlive = false

    // PK 状态
    private var pkOpponent: Enemy?
    private var pkActive = false
    private var pkTimer: TimeInterval = 0        // 对手攻击间隔
    private var pkElapsed: TimeInterval = 0      // PK 总时长（超时判负）

    // 技能冷却
    private var skill1CD: TimeInterval = 0
    private var skill2CD: TimeInterval = 0

    // 当前打开的面板：nil / pause / map / quest / shop / pet / npc / pk
    private var activePanel: String?

    // MARK: - UI
    private var hpBar: SKShapeNode!
    private var mpBar: SKShapeNode!
    private var expBar: SKShapeNode!
    private var infoLabel: SKLabelNode!
    private var sceneLabel: SKLabelNode!
    private var goldLabel: SKLabelNode!
    private var skill1Btn: SKShapeNode!
    private var skill2Btn: SKShapeNode!
    private var skill1CDLabel: SKLabelNode!
    private var skill2CDLabel: SKLabelNode!
    private var pauseBtn: SKShapeNode!
    private var mapBtn: SKShapeNode!
    private var questBtn: SKShapeNode!
    private var petBtn: SKShapeNode!
    private var potionBtn: SKShapeNode!
    private var toastLabel: SKLabelNode!
    private var petHPLabel: SKLabelNode!
    private var bossHPBar: SKShapeNode?
    private var bossHPBg: SKShapeNode?
    private var pkHPBar: SKShapeNode?

    private let W: CGFloat = 750
    private let H: CGFloat = 1334

    override func didMove(to view: SKView) {
        save = SaveManager.shared.load()
        SoundManager.shared.setEnabled(save.soundEnabled)
        if let last = MapScene(rawValue: save.lastScene) { currentScene = last }
        backgroundColor = SKColor(red: 0.08, green: 0.12, blue: 0.16, alpha: 1)
        buildMapBackground()
        buildHero()
        buildBattlePet()
        buildJoystick()
        buildHUD()
        buildSkillButtons()
        buildControlButtons()
        buildNPCs()
        spawnEnemy()
        spawnEnemy()
        spawnEnemy()
        showToast("欢迎回来，\(save.profession.rawValue) Lv.\(save.level)")
        checkQuestProgress(type: .reachLevel, amount: save.level)
    }

    // MARK: - 场景构建

    private func buildMapBackground() {
        childNode(withName: "bgLayer")?.removeFromParent()
        let bgLayer = SKNode()
        bgLayer.name = "bgLayer"
        bgLayer.zPosition = -10
        addChild(bgLayer)

        let sky = currentScene.sky
        let clamp: (CGFloat) -> CGFloat = { max(0, min(1, $0)) }

        // 1) 渐变天空（深顶 → 中段 → 亮底）
        let topColor = SKColor(red: clamp(sky.0 * 0.4), green: clamp(sky.1 * 0.42), blue: clamp(sky.2 * 0.55), alpha: 1)
        let midColor = SKColor(red: clamp(sky.0 * 1.15), green: clamp(sky.1 * 1.15), blue: clamp(sky.2 * 1.25), alpha: 1)
        let bottomColor = SKColor(red: clamp(sky.0 * 1.9 + 0.06), green: clamp(sky.1 * 1.7 + 0.05), blue: clamp(sky.2 * 1.5 + 0.1), alpha: 1)
        let skyNode = SKSpriteNode(texture: verticalGradient(top: topColor, middle: midColor, bottom: bottomColor))
        skyNode.size = size
        skyNode.position = CGPoint(x: W/2, y: H/2)
        skyNode.zPosition = -1
        bgLayer.addChild(skyNode)

        // 2) 日/月光晕 + 光核
        let orbY = H - 300
        let orbX = W - 170
        let halo = SKShapeNode(circleOfRadius: 80)
        halo.fillColor = SKColor(red: 1, green: 0.95, blue: 0.78, alpha: 0.16)
        halo.strokeColor = SKColor(red: 1, green: 0.95, blue: 0.82, alpha: 0.35)
        halo.lineWidth = 3
        halo.position = CGPoint(x: orbX, y: orbY); halo.zPosition = 0
        bgLayer.addChild(halo)
        let orb = SKShapeNode(circleOfRadius: 48)
        orb.fillColor = SKColor(red: 1, green: 0.97, blue: 0.88, alpha: 0.5)
        orb.strokeColor = .clear
        orb.position = CGPoint(x: orbX, y: orbY); orb.zPosition = 0
        bgLayer.addChild(orb)

        // 3) 飘动的云层
        for _ in 0..<6 {
            let cw = CGFloat.random(in: 150...300)
            let ch = CGFloat.random(in: 24...46)
            let cloud = SKShapeNode(rectOf: CGSize(width: cw, height: ch), cornerRadius: ch/2)
            cloud.fillColor = SKColor(white: 1, alpha: CGFloat.random(in: 0.05...0.13))
            cloud.strokeColor = .clear
            cloud.position = CGPoint(x: CGFloat.random(in: 0...W), y: CGFloat.random(in: 540...(H-240)))
            cloud.zPosition = 1
            bgLayer.addChild(cloud)
            let dx = CGFloat.random(in: 40...90)
            let dur = TimeInterval.random(in: 18...36)
            cloud.run(.repeatForever(.sequence([
                .moveBy(x: dx, y: 0, duration: dur),
                .moveBy(x: -dx, y: 0, duration: dur)
            ])))
        }

        // 4) 远近两层山峦剪影
        let farMountain = makeMountain(
            color: SKColor(red: clamp(sky.0 * 0.5), green: clamp(sky.1 * 0.5), blue: clamp(sky.2 * 0.6), alpha: 0.9),
            width: W, height: 300, seed: 3)
        farMountain.position = CGPoint(x: 0, y: 205); farMountain.zPosition = 2
        bgLayer.addChild(farMountain)
        let nearMountain = makeMountain(
            color: SKColor(red: clamp(sky.0 * 0.3), green: clamp(sky.1 * 0.32), blue: clamp(sky.2 * 0.38), alpha: 1),
            width: W, height: 215, seed: 7)
        nearMountain.position = CGPoint(x: 0, y: 145); nearMountain.zPosition = 3
        bgLayer.addChild(nearMountain)

        // 5) 地面 + 地平线光带
        let ground = SKSpriteNode(
            color: SKColor(red: clamp(sky.0 * 0.26), green: clamp(sky.1 * 0.3), blue: clamp(sky.2 * 0.3), alpha: 1),
            size: CGSize(width: W, height: 210))
        ground.position = CGPoint(x: W/2, y: 105); ground.zPosition = 4
        bgLayer.addChild(ground)
        let horizon = SKSpriteNode(
            color: SKColor(red: clamp(sky.0 * 2 + 0.2), green: clamp(sky.1 * 2 + 0.2), blue: clamp(sky.2 * 2 + 0.2), alpha: 0.5),
            size: CGSize(width: W, height: 4))
        horizon.position = CGPoint(x: W/2, y: 210); horizon.zPosition = 5
        bgLayer.addChild(horizon)

        // 6) 场景装饰碎片（提高透明度与尺寸，分层散布）
        for _ in 0..<46 {
            let node = SKSpriteNode(texture: SpriteStore.shared.texture(currentScene.decoration))
            let s = CGFloat.random(in: 28...78)
            node.size = CGSize(width: s, height: s * 0.6)
            node.alpha = CGFloat.random(in: 0.16...0.38)
            node.position = CGPoint(x: CGFloat.random(in: 20...(W-20)),
                                    y: CGFloat.random(in: 235...(H-300)))
            node.zPosition = 6
            bgLayer.addChild(node)
        }

        // 7) 萤火 / 星光闪烁点
        for _ in 0..<18 {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.5...3.5))
            dot.fillColor = SKColor(red: 1, green: 0.95, blue: 0.72, alpha: 0.9)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: CGFloat.random(in: 20...(W-20)),
                                   y: CGFloat.random(in: 220...(H-220)))
            dot.zPosition = 7
            dot.alpha = 0.1
            bgLayer.addChild(dot)
            dot.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.85, duration: TimeInterval.random(in: 0.6...1.6)),
                .fadeAlpha(to: 0.1, duration: TimeInterval.random(in: 0.6...1.6))
            ])))
        }
    }

    /// 生成三段竖直渐变纹理
    private func verticalGradient(top: SKColor, middle: SKColor, bottom: SKColor) -> SKTexture {
        let s = CGSize(width: 8, height: 512)
        let renderer = UIGraphicsImageRenderer(size: s)
        let img = renderer.image { ctx in
            let colors = [top.cgColor, middle.cgColor, bottom.cgColor] as CFArray
            let locs: [CGFloat] = [0, 0.55, 1]
            let space = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(colorsSpace: space, colors: colors, locations: locs) {
                ctx.cgContext.drawLinearGradient(g, start: CGPoint(x: 0, y: 0),
                                                 end: CGPoint(x: 0, y: s.height), options: [])
            }
        }
        return SKTexture(image: img)
    }

    /// 生成连绵山峰剪影路径
    private func makeMountain(color: SKColor, width: CGFloat, height: CGFloat, seed: Int) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 0))
        let peaks = 7
        let step = width / CGFloat(peaks)
        for i in 0...peaks {
            let x = step * CGFloat(i)
            let h = height * (0.45 + 0.55 * CGFloat((seed * 7 + i * 13) % 11) / 11.0)
            path.addLine(to: CGPoint(x: x, y: h))
        }
        path.addLine(to: CGPoint(x: width, y: 0))
        path.closeSubpath()
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        return node
    }

    private func buildHero() {
        if hero != nil { hero.removeFromParent() }
        hero = Hero(save: save)
        hero.position = CGPoint(x: W/2, y: H/2)
        addChild(hero)

        hero.onStatsChanged = { [weak self] in self?.updateHUD() }
        hero.onExpGained = { [weak self] exp, leveled in
            self?.showToast(leveled ? "升级！Lv.\(self?.save.level ?? 1)" : "+\(exp) 经验")
            if leveled {
                SoundManager.shared.playLevelUp()
                self?.saveProgress()
                self?.checkQuestProgress(type: .reachLevel, amount: self?.save.level ?? 1)
            }
        }
        hero.onDefeated = { [weak self] in
            self?.hero.revive()
            self?.showToast("你被击败了，已复活")
            SoundManager.shared.playHurt()
        }
    }

    private func buildBattlePet() {
        battlePet?.removeFromParent()
        battlePet = nil
        guard let def = petLibrary.first(where: { $0.id == save.activePet }) else { return }
        let lv = save.petLevels[def.id] ?? 1
        let pet = Pet(def: def, level: lv)
        pet.position = CGPoint(x: hero.position.x - 90, y: hero.position.y - 30)
        addChild(pet)
        pet.onAttack = { [weak self] enemy, damage in
            guard let self = self else { return }
            if enemy.hit(damage: damage) { self.handleEnemyKilled(enemy, byPet: true) }
        }
        pet.onStateChanged = { [weak self] in self?.updateHUD() }
        battlePet = pet
    }

    private func buildJoystick() {
        if joystick != nil { joystick.removeFromParent() }
        joystick = VirtualJoystick()
        joystick.position = CGPoint(x: 130, y: 160)
        addChild(joystick)
    }

    private func buildNPCs() {
        for n in npcNodes { n.removeFromParent() }
        npcNodes.removeAll()
        let positions: [CGPoint] = [
            CGPoint(x: 180, y: H - 320),
            CGPoint(x: W - 180, y: H - 320),
            CGPoint(x: W/2, y: H - 420),
        ]
        for (i, npcId) in currentScene.npcs.enumerated() {
            guard let def = npcLibrary.first(where: { $0.id == npcId }), i < positions.count else { continue }
            let node = SKSpriteNode(texture: SpriteStore.shared.texture(def.icon))
            node.size = CGSize(width: 88, height: 88)
            node.position = positions[i]
            node.zPosition = 12
            node.name = "npc_\(def.id)"
            addChild(node)

            // NPC 头顶标识
            let badge = SKLabelNode(text: def.type.rawValue)
            badge.fontName = "PingFangSC-Bold"
            badge.fontSize = 13
            badge.fontColor = SKColor(red: 1, green: 0.9, blue: 0.5, alpha: 1)
            badge.position = CGPoint(x: 0, y: 56)
            badge.zPosition = 1
            node.addChild(badge)
            npcNodes.append(node)
        }
    }

    private func buildHUD() {
        childNode(withName: "hudLayer")?.removeFromParent()
        let header = SKSpriteNode(color: SKColor(white: 0, alpha: 0.45), size: CGSize(width: W, height: 120))
        header.position = CGPoint(x: W/2, y: H - 60)
        header.zPosition = 55
        header.name = "hudLayer"
        addChild(header)

        hpBar = SKShapeNode(rectOf: CGSize(width: 240, height: 16), cornerRadius: 8)
        hpBar.fillColor = .red; hpBar.strokeColor = .clear
        hpBar.position = CGPoint(x: 130, y: H - 42); hpBar.zPosition = 60
        addChild(hpBar)
        mpBar = SKShapeNode(rectOf: CGSize(width: 240, height: 12), cornerRadius: 6)
        mpBar.fillColor = SKColor(red: 0.3, green: 0.6, blue: 1, alpha: 1); mpBar.strokeColor = .clear
        mpBar.position = CGPoint(x: 130, y: H - 64); mpBar.zPosition = 60
        addChild(mpBar)
        expBar = SKShapeNode(rectOf: CGSize(width: 240, height: 8), cornerRadius: 4)
        expBar.fillColor = SKColor(red: 1, green: 0.85, blue: 0.3, alpha: 1); expBar.strokeColor = .clear
        expBar.position = CGPoint(x: 130, y: H - 82); expBar.zPosition = 60
        addChild(expBar)

        infoLabel = SKLabelNode(text: "")
        infoLabel.fontName = "PingFangSC-Regular"; infoLabel.fontSize = 13
        infoLabel.fontColor = .white
        infoLabel.position = CGPoint(x: 130, y: H - 106); infoLabel.zPosition = 62
        addChild(infoLabel)

        sceneLabel = SKLabelNode(text: currentScene.rawValue)
        sceneLabel.fontName = "PingFangSC-Bold"; sceneLabel.fontSize = 18
        sceneLabel.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        sceneLabel.position = CGPoint(x: W - 30, y: H - 42)
        sceneLabel.horizontalAlignmentMode = .right; sceneLabel.zPosition = 62
        addChild(sceneLabel)

        goldLabel = SKLabelNode(text: "💰 0")
        goldLabel.fontName = "PingFangSC-Bold"; goldLabel.fontSize = 16
        goldLabel.fontColor = SKColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
        goldLabel.position = CGPoint(x: W - 30, y: H - 68)
        goldLabel.horizontalAlignmentMode = .right; goldLabel.zPosition = 62
        addChild(goldLabel)

        let killsLabel = SKLabelNode(text: "击败: 0")
        killsLabel.fontName = "PingFangSC-Bold"; killsLabel.fontSize = 14
        killsLabel.fontColor = .white; killsLabel.name = "killsLabel"
        killsLabel.position = CGPoint(x: W - 30, y: H - 92)
        killsLabel.horizontalAlignmentMode = .right; killsLabel.zPosition = 62
        addChild(killsLabel)

        // 宠物状态
        petHPLabel = SKLabelNode(text: "")
        petHPLabel.fontName = "PingFangSC-Regular"; petHPLabel.fontSize = 12
        petHPLabel.fontColor = SKColor(red: 0.6, green: 1, blue: 0.7, alpha: 1)
        petHPLabel.position = CGPoint(x: 130, y: 250); petHPLabel.zPosition = 62
        addChild(petHPLabel)

        toastLabel = SKLabelNode(text: "")
        toastLabel.fontName = "PingFangSC-Bold"; toastLabel.fontSize = 18
        toastLabel.fontColor = SKColor(red: 1, green: 0.9, blue: 0.5, alpha: 1)
        toastLabel.position = CGPoint(x: W/2, y: H - 170); toastLabel.zPosition = 70
        toastLabel.alpha = 0
        addChild(toastLabel)

        updateHUD()
    }

    private func buildSkillButtons() {
        let s1Name = save.profession.skill1Name
        let s2Name = save.profession.skill2Name
        skill1Btn = makeRoundButton(radius: 48, color: SKColor(red: 0.2, green: 0.55, blue: 0.9, alpha: 0.9),
                                    text: s1Name, position: CGPoint(x: W - 220, y: 140), name: "skill1")
        skill2Btn = makeRoundButton(radius: 48, color: SKColor(red: 0.85, green: 0.4, blue: 0.2, alpha: 0.9),
                                    text: s2Name, position: CGPoint(x: W - 100, y: 260), name: "skill2")
        skill1CDLabel = SKLabelNode(text: "")
        skill1CDLabel.fontSize = 14; skill1CDLabel.fontColor = .white
        skill1CDLabel.position = CGPoint(x: 0, y: -56); skill1Btn.addChild(skill1CDLabel)
        skill2CDLabel = SKLabelNode(text: "")
        skill2CDLabel.fontSize = 14; skill2CDLabel.fontColor = .white
        skill2CDLabel.position = CGPoint(x: 0, y: -56); skill2Btn.addChild(skill2CDLabel)
    }

    private func buildControlButtons() {
        pauseBtn = makeRoundButton(radius: 26, color: SKColor(white: 0.2, alpha: 0.8),
                                   text: "II", position: CGPoint(x: W - 46, y: H - 150), name: "pause")
        mapBtn = makeRoundButton(radius: 26, color: SKColor(white: 0.2, alpha: 0.8),
                                 text: "图", position: CGPoint(x: W - 110, y: H - 150), name: "map")
        questBtn = makeRoundButton(radius: 26, color: SKColor(red: 0.35, green: 0.6, blue: 0.3, alpha: 0.9),
                                   text: "任", position: CGPoint(x: W - 174, y: H - 150), name: "quest")
        petBtn = makeRoundButton(radius: 26, color: SKColor(red: 0.6, green: 0.35, blue: 0.7, alpha: 0.9),
                                 text: "宠", position: CGPoint(x: W - 238, y: H - 150), name: "pet")
        potionBtn = makeRoundButton(radius: 30, color: SKColor(red: 0.2, green: 0.7, blue: 0.5, alpha: 0.9),
                                    text: "药", position: CGPoint(x: W - 105, y: 360), name: "potion")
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
        // 字号随文字长度自适应，保证 4 字技能名也能放进圆内
        let charCount = CGFloat(text.count)
        label.fontSize = min(radius > 40 ? 20 : 15, (radius * 1.7) / max(1, charCount))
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
        infoLabel.text = "\(save.profession.rawValue) Lv.\(save.level)  HP \(hero.hp)/\(hero.maxHP)  MP \(hero.mp)/\(hero.maxMP)  攻 \(hero.attackPower)"
        goldLabel.text = "金币 \(save.gold)"
        if let k = childNode(withName: "killsLabel") as? SKLabelNode { k.text = "击败: \(save.kills)" }
        sceneLabel.text = currentScene.rawValue + " (推荐Lv.\(currentScene.recommendLevel))"
        if let pet = battlePet {
            let petName = pet.def.name
            petHPLabel.text = "🐾 \(petName) Lv.\(pet.level)  HP \(pet.hp)/\(pet.maxHP)"
        } else {
            petHPLabel.text = "🐾 未出战宠物"
        }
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
        if gamePaused { return }

        hero.move(by: joystick.velocity, dt: dt, minY: 120, maxY: H - 130, width: W)

        for enemy in enemies {
            if enemy === pkOpponent { continue }   // PK 对手由 updatePK 单独驱动
            enemy.chase(hero, dt: dt)
        }
        battlePet?.update(dt: dt, hero: hero, enemies: enemies)
        checkCollisions()
        updateBossBar()
        updatePK(dt: dt)

        spawnTimer += dt
        if spawnTimer > 3.5 && enemies.count < 12 && !pkActive {
            spawnTimer = 0
            spawnEnemy()
        }

        bossTimer += dt
        if bossTimer > 45 && !bossAlive && !pkActive {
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
        let level = max(save.level, currentScene.recommendLevel)
        let enemy = Enemy(tier: tier, position: pos, level: level)
        addChild(enemy)
        enemies.append(enemy)
    }

    private func spawnBoss() {
        let pos = randomEdgePosition()
        let level = max(save.level, currentScene.recommendLevel)
        let boss = Enemy(tier: .boss, position: pos, level: level)
        addChild(boss)
        enemies.append(boss)
        bossAlive = true
        showToast("⚠ \(currentScene.rawValue) 出现 BOSS！")

        bossHPBg = SKShapeNode(rectOf: CGSize(width: 400, height: 14), cornerRadius: 7)
        bossHPBg!.fillColor = .black; bossHPBg!.strokeColor = .red
        bossHPBg!.position = CGPoint(x: W/2, y: H - 200); bossHPBg!.zPosition = 65
        addChild(bossHPBg!)
        bossHPBar = SKShapeNode(rectOf: CGSize(width: 390, height: 10), cornerRadius: 5)
        bossHPBar!.fillColor = .red; bossHPBar!.strokeColor = .clear
        bossHPBar!.position = CGPoint(x: W/2, y: H - 200); bossHPBar!.zPosition = 66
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
                // 宠物挡刀：宠物在附近时分担伤害
                if let pet = battlePet, hypot(pet.position.x - enemy.position.x, pet.position.y - enemy.position.y) < 70 {
                    pet.takeDamage(enemy.tier.damage / 2)
                }
                SoundManager.shared.playHurt()
            }
        }
    }

    // MARK: - 击杀统一处理

    /// 敌人被击杀的统一处理（玩家技能 / 宠物 / PK）
    private func handleEnemyKilled(_ enemy: Enemy, byPet: Bool) {
        // 从列表移除
        if let idx = enemies.firstIndex(where: { $0 === enemy }) {
            enemies.remove(at: idx)
        }
        enemy.removeFromParent()

        // PK 对手单独处理
        if pkActive && enemy === pkOpponent {
            handlePKWin()
            return
        }

        save.kills += 1
        let goldGain = enemy.tier == .boss ? 120 : (enemy.tier == .elite ? 35 : 12)
        save.gold += goldGain
        SoundManager.shared.playKill()
        spawnDamageText("+\(goldGain) 金", at: CGPoint(x: enemy.position.x, y: enemy.position.y + 30),
                        color: SKColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), size: 16)
        spawnDeathEffect(at: enemy.position)

        if enemy.tier == .boss { bossAlive = false; clearBossBar() }

        // 经验（宠物击杀给少量）
        let expGain = byPet ? enemy.tier.exp / 2 : enemy.tier.exp
        let leveled = hero.gainExp(expGain)
        if leveled { saveProgress() }

        // 宠物也获得经验
        if let pet = battlePet { pet.gainLevels(expGain >= 100 ? 1 : 0) }

        // 任务进度
        switch enemy.tier {
        case .normal: checkQuestProgress(type: .killNormal, amount: 1)
        case .elite:  checkQuestProgress(type: .killElite, amount: 1)
        case .boss:   checkQuestProgress(type: .killBoss, amount: 1)
        }
        updateHUD()
    }

    // MARK: - 技能释放

    private func castSkill(kind: Int) {
        if kind == 1 && skill1CD > 0 { return }
        if kind == 2 && skill2CD > 0 { return }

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

        var toRemove: [Enemy] = []
        for enemy in enemies {
            let d = hypot(hero.position.x - enemy.position.x, hero.position.y - enemy.position.y)
            guard d < range else { continue }
            spawnDamageText("-\(damage)", at: CGPoint(x: enemy.position.x, y: enemy.position.y + 50),
                            color: kind == 2 ? SKColor(red: 1, green: 0.55, blue: 0.25, alpha: 1) : SKColor(red: 1, green: 1, blue: 0.85, alpha: 1), size: 20)
            if enemy.hit(damage: damage) { toRemove.append(enemy) }
        }
        for e in toRemove { handleEnemyKilled(e, byPet: false) }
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

    /// 飘字：伤害 / 金币 / 提示，向上飘并淡出
    private func spawnDamageText(_ text: String, at point: CGPoint, color: SKColor, size: CGFloat) {
        let label = SKLabelNode(text: text)
        label.fontName = "PingFangSC-Bold"
        label.fontSize = size
        label.fontColor = color
        label.position = point
        label.zPosition = 80
        // 描边增强可读性
        label.strokeColor = SKColor(white: 0, alpha: 0.85)
        label.lineWidth = 3
        addChild(label)
        let rise = SKAction.moveBy(x: CGFloat.random(in: -12...12), y: 55, duration: 0.8)
        let fade = SKAction.fadeAlpha(to: 0, duration: 0.8)
        label.run(.group([rise, fade]))
        label.run(.sequence([.wait(forDuration: 0.85), .removeFromParent()]))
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

            // 面板打开时，处理面板点击
            if activePanel != nil {
                let hitName = resolvePanelHit(node.name ?? "", at: loc, in: node)
                handlePanelClick(hitName)
                continue
            }

            // NPC 点击
            let npcName = resolveNPCHit(node)
            if npcName.hasPrefix("npc_") {
                openNPC(id: String(npcName.dropFirst(4)))
                continue
            }

            let hit = resolveGameButtonHit(node)
            switch hit {
            case "skill1": castSkill(kind: 1); continue
            case "skill2": castSkill(kind: 2); continue
            case "pause": openPanel("pause"); continue
            case "map": openPanel("map"); continue
            case "quest": openPanel("quest"); continue
            case "pet": openPanel("pet"); continue
            case "potion": usePotion(); continue
            default: break
            }

            joystick.touchesBegan([touch], in: self)
        }
    }

    /// 向上遍历父节点找到业务按钮 name
    private func resolveGameButtonHit(_ node: SKNode) -> String {
        let names = ["skill1", "skill2", "pause", "map", "quest", "pet", "potion"]
        var current: SKNode? = node
        while let n = current {
            if let name = n.name, names.contains(name) { return name }
            current = n.parent
        }
        return ""
    }

    private func resolveNPCHit(_ node: SKNode) -> String {
        var current: SKNode? = node
        while let n = current {
            if let name = n.name, npcNodes.contains(where: { $0.name == name }) { return name }
            current = n.parent
        }
        // 兜底：按位置
        for npc in npcNodes {
            if npc.contains(convert(locationOf(node), to: npc)) { return npc.name ?? "" }
        }
        return ""
    }

    private func locationOf(_ node: SKNode) -> CGPoint {
        if let s = node as? SKSpriteNode { return s.position }
        return node.position
    }

    /// 面板点击识别：向上找 name，再按位置兜底
    private func resolvePanelHit(_ name: String, at loc: CGPoint, in node: SKNode) -> String {
        let valid = { (n: String) -> Bool in
            n == "resume" || n == "sound" || n == "close" ||
            n.hasPrefix("prof_") || n.hasPrefix("weapon_") || n.hasPrefix("map_") ||
            n.hasPrefix("petsel_") || n.hasPrefix("quest_") || n.hasPrefix("shop_") ||
            n.hasPrefix("npcact_") || n.hasPrefix("pk_") || n == "potionHP" || n == "potionMP" ||
            n.hasPrefix("open_")
        }
        if valid(name) { return name }
        var current: SKNode? = node
        while let n = current {
            if let pname = n.name, valid(pname) { return pname }
            current = n.parent
        }
        if let layer = childNode(withName: "panelLayer") {
            for child in layer.children {
                guard let cname = child.name, valid(cname) else { continue }
                if child.contains(convert(loc, to: child)) { return cname }
            }
        }
        return name
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if activePanel == nil { joystick.touchesMoved(touches, in: self) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.touchesEnded(touches)
    }

    // MARK: - 面板通用

    private func openPanel(_ panel: String) {
        activePanel = panel
        gamePaused = true
        SoundManager.shared.playClick()
        refreshPanel()
    }

    private func closePanel() {
        activePanel = nil
        gamePaused = false
        removePanel()
        SoundManager.shared.playClick()
    }

    private func removePanel() {
        childNode(withName: "panelLayer")?.removeFromParent()
    }

    private func refreshPanel() {
        guard let panel = activePanel else { return }
        removePanel()
        switch panel {
        case "pause":   buildPausePanel()
        case "map":     buildMapPanel()
        case "quest":   buildQuestPanel()
        case "shop":    buildShopPanel()
        case "pet":     buildPetPanel()
        case "npc":     buildNPCPanel()
        case "pk":      buildPKPanel()
        default: break
        }
    }

    /// 创建面板背景层，返回层节点（面板内容 y 从顶部往下排）
    private func panelLayer() -> SKNode {
        let layer = SKNode()
        layer.name = "panelLayer"
        layer.zPosition = 200
        addChild(layer)
        let bg = SKSpriteNode(color: SKColor(white: 0, alpha: 0.85), size: size)
        bg.position = CGPoint(x: W/2, y: H/2)
        layer.addChild(bg)
        return layer
    }

    private func panelTitle(_ text: String, layer: SKNode) {
        let title = SKLabelNode(text: text)
        title.fontName = "PingFangSC-Bold"; title.fontSize = 28
        title.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        title.position = CGPoint(x: W/2, y: H - 120)
        layer.addChild(title)
    }

    private func menuButton(text: String, sub: String, position: CGPoint, name: String, width: CGFloat = 380) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: 56), cornerRadius: 10)
        btn.fillColor = SKColor(red: 0.2, green: 0.25, blue: 0.35, alpha: 0.95)
        btn.strokeColor = SKColor(red: 0.5, green: 0.65, blue: 0.9, alpha: 1)
        btn.lineWidth = 2
        btn.position = position
        btn.name = name
        let label = SKLabelNode(text: text)
        label.fontName = "PingFangSC-Bold"; label.fontSize = 17; label.fontColor = .white
        label.verticalAlignmentMode = .center
        if !sub.isEmpty { label.position = CGPoint(x: 0, y: 9) }
        btn.addChild(label)
        if !sub.isEmpty {
            let s = SKLabelNode(text: sub)
            s.fontName = "PingFangSC-Regular"; s.fontSize = 12; s.fontColor = .lightGray
            s.position = CGPoint(x: 0, y: -13)
            btn.addChild(s)
        }
        return btn
    }

    /// 面板底部关闭按钮
    private func addCloseButton(_ layer: SKNode) {
        layer.addChild(menuButton(text: "返回游戏", sub: "", position: CGPoint(x: W/2, y: 130), name: "resume", width: 300))
    }

    // MARK: - 暂停面板

    private func buildPausePanel() {
        let layer = panelLayer()
        panelTitle("游戏菜单", layer: layer)

        // 主功能入口
        layer.addChild(menuButton(text: "🗺 世界地图", sub: "切换场景", position: CGPoint(x: W/2, y: H - 220), name: "open_map"))
        layer.addChild(menuButton(text: "📜 任务列表", sub: "接取与领奖", position: CGPoint(x: W/2, y: H - 290), name: "open_quest"))
        layer.addChild(menuButton(text: "🐾 宠物管理", sub: "出战与升级", position: CGPoint(x: W/2, y: H - 360), name: "open_pet"))
        layer.addChild(menuButton(text: "🛒 商城", sub: "购买道具", position: CGPoint(x: W/2, y: H - 430), name: "open_shop"))

        // 职业切换
        let profLabel = SKLabelNode(text: "职业：\(save.profession.rawValue)")
        profLabel.fontSize = 15; profLabel.fontColor = .lightGray
        profLabel.position = CGPoint(x: W/2, y: H - 500)
        layer.addChild(profLabel)
        for (i, prof) in Profession.allCases.enumerated() {
            let btn = menuButton(text: prof.rawValue, sub: prof.desc,
                                 position: CGPoint(x: W/2 - 130 + CGFloat(i)*130, y: H - 560),
                                 name: "prof_\(prof.rawValue)", width: 120)
            layer.addChild(btn)
        }

        // 武器装备栏（可穿戴已拥有的武器）
        let equipLabel = SKLabelNode(text: "— 武器装备（点击穿戴）—")
        equipLabel.fontName = "PingFangSC-Regular"; equipLabel.fontSize = 14
        equipLabel.fontColor = SKColor(red: 0.75, green: 0.8, blue: 0.9, alpha: 1)
        equipLabel.position = CGPoint(x: W/2, y: H - 615)
        layer.addChild(equipLabel)
        let owned = weaponLibrary.filter { save.ownedWeapons.contains($0.id) }
        for (i, w) in owned.enumerated() {
            let equipped = save.equippedWeapon == w.id
            let cols = 3
            let col = i % cols
            let row = i / cols
            let bx = W/2 - 140 + CGFloat(col)*140
            let by = H - 660 - CGFloat(row)*70
            let btn = menuButton(text: (equipped ? "✔" : "") + w.name, sub: "攻+\(w.attackBonus)",
                                 position: CGPoint(x: bx, y: by), name: "weapon_\(w.id)", width: 130)
            btn.fillColor = equipped
                ? SKColor(red: 0.15, green: 0.5, blue: 0.25, alpha: 0.95)
                : SKColor(red: 0.2, green: 0.25, blue: 0.35, alpha: 0.95)
            layer.addChild(btn)
        }

        // 音效
        layer.addChild(menuButton(text: save.soundEnabled ? "音效: 开" : "音效: 关", sub: "",
                                  position: CGPoint(x: W/2, y: H - 880), name: "sound", width: 300))
        addCloseButton(layer)
    }

    // MARK: - 地图面板

    private func buildMapPanel() {
        let layer = panelLayer()
        panelTitle("世界地图", layer: layer)
        for (i, map) in MapScene.allCases.enumerated() {
            let col = i % 2
            let row = i / 2
            let x = W/2 - 190 + CGFloat(col)*380
            let y = H - 220 - CGFloat(row)*120
            let locked = save.level < map.recommendLevel
            let label = locked ? "🔒 \(map.rawValue)" : map.rawValue
            let btn = menuButton(text: label, sub: "推荐 Lv.\(map.recommendLevel)",
                                 position: CGPoint(x: x, y: y), name: "map_\(map.rawValue)", width: 350)
            btn.alpha = locked ? 0.45 : 1
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    private func switchScene(_ map: MapScene) {
        guard save.level >= map.recommendLevel else {
            showToast("需要 Lv.\(map.recommendLevel) 才能进入"); return
        }
        currentScene = map
        save.lastScene = map.rawValue
        saveProgress()
        buildMapBackground()
        buildNPCs()
        for e in enemies { e.removeFromParent() }
        enemies.removeAll()
        bossAlive = false
        clearBossBar()
        pkActive = false
        pkOpponent = nil
        pkHPBar?.removeFromParent()
        spawnEnemy(); spawnEnemy()
        closePanel()
        showToast("进入 \(map.rawValue)")
    }

    // MARK: - 任务面板

    private func buildQuestPanel() {
        let layer = panelLayer()
        panelTitle("任务列表", layer: layer)
        for (i, q) in questLibrary.enumerated() {
            let done = save.completedQuests.contains(q.id)
            let progress = save.questProgress[q.id] ?? 0
            let claimedReward = done ? "✓ 已完成" : "\(progress)/\(q.targetCount)"
            let btn = menuButton(text: q.name, sub: "\(q.desc) · \(claimedReward)",
                                 position: CGPoint(x: W/2, y: H - 210 - CGFloat(i)*115),
                                 name: "quest_\(q.id)", width: 560)
            btn.alpha = done ? 0.5 : 1
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    /// 点击任务：未完成且进度达标则领奖，否则提示
    private func handleQuestClick(_ id: String) {
        guard let q = questLibrary.first(where: { $0.id == id }) else { return }
        if save.completedQuests.contains(id) {
            showToast("该任务已完成"); return
        }
        let progress = save.questProgress[id] ?? 0
        guard progress >= q.targetCount else {
            showToast("进度 \(progress)/\(q.targetCount)，继续加油"); return
        }
        // 领奖
        save.completedQuests.append(id)
        save.gold += q.rewardGold
        SoundManager.shared.playQuest()
        if q.rewardExp > 0 { hero.gainExp(q.rewardExp) }
        if let item = q.rewardItem {
            if petLibrary.contains(where: { $0.id == item }) {
                if !save.ownedPets.contains(item) { save.ownedPets.append(item) }
            } else if weaponLibrary.contains(where: { $0.id == item }) {
                if !save.ownedWeapons.contains(item) { save.ownedWeapons.append(item) }
            }
        }
        saveProgress()
        updateHUD()
        showToast("完成【\(q.name)】+\(q.rewardGold)金币")
        refreshPanel()
    }

    /// 更新任务进度（击杀/等级/PK）
    private func checkQuestProgress(type: QuestDef.QuestTarget, amount: Int) {
        for q in questLibrary where q.targetType == type && !save.completedQuests.contains(q.id) {
            let current = save.questProgress[q.id] ?? 0
            let newValue = type == .reachLevel ? max(current, amount) : current + amount
            save.questProgress[q.id] = min(newValue, q.targetCount)
            if newValue >= q.targetCount && type == .reachLevel {
                // 等级类任务自动可领，不自动完成，等待玩家领奖
            }
        }
        saveProgress()
    }

    // MARK: - 商城面板

    private func buildShopPanel() {
        let layer = panelLayer()
        panelTitle("商城 · 金币 \(save.gold)", layer: layer)
        for (i, item) in shopLibrary.enumerated() {
            let col = i % 2
            let row = i / 2
            let x = W/2 - 190 + CGFloat(col)*380
            let y = H - 220 - CGFloat(row)*110
            let affordable = save.gold >= item.price
            let btn = menuButton(text: "\(item.name) · \(item.price)金", sub: item.desc,
                                 position: CGPoint(x: x, y: y), name: "shop_\(item.id)", width: 350)
            btn.alpha = affordable ? 1 : 0.5
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    private func handleShopBuy(_ id: String) {
        guard let item = shopLibrary.first(where: { $0.id == id }) else { return }
        guard save.gold >= item.price else { showToast("金币不足"); return }
        save.gold -= item.price
        switch item.kind {
        case .potionHP: save.potionsHP += item.amount
        case .potionMP: save.potionsMP += item.amount
        case .pet:
            if let petId = petLibrary.first(where: { $0.name == item.name })?.id {
                if !save.ownedPets.contains(petId) {
                    save.ownedPets.append(petId)
                    save.petLevels[petId] = 1
                }
            }
        case .equipment:
            if let w = weaponLibrary.first(where: { $0.name == item.name }) {
                if !save.ownedWeapons.contains(w.id) { save.ownedWeapons.append(w.id) }
            }
        case .mount:
            if !save.ownedMounts.contains(item.id) { save.ownedMounts.append(item.id) }
        }
        SoundManager.shared.playCoin()
        saveProgress()
        updateHUD()
        showToast("购买成功：\(item.name)")
        refreshPanel()
    }

    // MARK: - 宠物面板

    private func buildPetPanel() {
        let layer = panelLayer()
        panelTitle("宠物管理", layer: layer)
        for (i, def) in petLibrary.enumerated() {
            let owned = save.ownedPets.contains(def.id)
            let active = save.activePet == def.id
            let lv = save.petLevels[def.id] ?? 1
            let label = active ? "⭐ \(def.name) Lv.\(lv)" : (owned ? def.name : "🔒 未拥有")
            let btn = menuButton(text: label, sub: owned ? "攻\(def.baseAttack) 血\(def.baseHP) · \(def.desc)" : "商城/任务获取",
                                 position: CGPoint(x: W/2, y: H - 220 - CGFloat(i)*130),
                                 name: "petsel_\(def.id)", width: 560)
            btn.alpha = owned ? 1 : 0.4
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    private func handlePetSelect(_ id: String) {
        guard save.ownedPets.contains(id) else { showToast("尚未拥有该宠物"); return }
        save.activePet = id
        if save.petLevels[id] == nil { save.petLevels[id] = 1 }
        saveProgress()
        buildBattlePet()
        SoundManager.shared.playPet()
        showToast("\(petLibrary.first { $0.id == id }?.name ?? "宠物") 已出战")
        refreshPanel()
    }

    // MARK: - NPC 对话面板

    private var currentNPCId: String = ""

    private func openNPC(id: String) {
        guard let def = npcLibrary.first(where: { $0.id == id }) else { return }
        currentNPCId = id
        SoundManager.shared.playClick()
        switch def.type {
        case .questGiver:
            activePanel = "npc"; gamePaused = true; refreshPanel()
        case .merchant:
            openPanel("shop")
        case .blacksmith:
            openPanel("shop")
        case .arena:
            openPanel("pk")
        }
    }

    private func buildNPCPanel() {
        let layer = panelLayer()
        guard let def = npcLibrary.first(where: { $0.id == currentNPCId }) else { return }
        panelTitle(def.name, layer: layer)

        let dialog = SKLabelNode(text: def.greeting)
        dialog.fontName = "PingFangSC-Regular"; dialog.fontSize = 16
        dialog.fontColor = SKColor(red: 0.9, green: 0.9, blue: 0.8, alpha: 1)
        dialog.position = CGPoint(x: W/2, y: H - 220)
        layer.addChild(dialog)

        // 可接任务列表
        let available = questLibrary.filter { !save.completedQuests.contains($0.id) }
        for (i, q) in available.prefix(5).enumerated() {
            let progress = save.questProgress[q.id] ?? 0
            let btn = menuButton(text: q.name, sub: "\(q.desc) · \(progress)/\(q.targetCount)",
                                 position: CGPoint(x: W/2, y: H - 300 - CGFloat(i)*110),
                                 name: "quest_\(q.id)", width: 560)
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    // MARK: - PK 擂台

    private func buildPKPanel() {
        let layer = panelLayer()
        panelTitle("PK 擂台", layer: layer)
        let stats = SKLabelNode(text: "胜 \(save.pkWins) · 负 \(save.pkLosses)")
        stats.fontName = "PingFangSC-Regular"; stats.fontSize = 16
        stats.fontColor = .lightGray
        stats.position = CGPoint(x: W/2, y: H - 210)
        layer.addChild(stats)

        let reward = SKLabelNode(text: "击败对手可获得金币与经验")
        reward.fontName = "PingFangSC-Regular"; reward.fontSize = 14
        reward.fontColor = SKColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        reward.position = CGPoint(x: W/2, y: H - 250)
        layer.addChild(reward)

        for (i, prof) in Profession.allCases.enumerated() {
            let btn = menuButton(text: "挑战 \(prof.rawValue) 高手", sub: prof.desc,
                                 position: CGPoint(x: W/2, y: H - 340 - CGFloat(i)*120),
                                 name: "pk_\(prof.rawValue)", width: 500)
            layer.addChild(btn)
        }
        addCloseButton(layer)
    }

    private func startPK(opponent: Profession) {
        // 清理现有敌人
        for e in enemies { e.removeFromParent() }
        enemies.removeAll()
        bossAlive = false; clearBossBar()

        pkActive = true
        pkTimer = 0
        pkElapsed = 0
        let level = save.level
        let foe = Enemy(tier: .elite, position: CGPoint(x: W - 150, y: H/2), level: level)
        // 用对手职业的帧替换外观
        let foeFrames = SpriteStore.shared.frames(opponent.pkFrames)
        if let tex = foeFrames.first {
            foe.texture = tex
            foe.removeAction(forKey: "walk")
            foe.run(.repeatForever(SKAction.animate(with: foeFrames, timePerFrame: 0.18)), withKey: "walk")
        }
        foe.name = "pkOpponent"
        addChild(foe)
        pkOpponent = foe
        enemies.append(foe)

        // PK 血条
        pkHPBar?.removeFromParent()
        pkHPBar = SKShapeNode(rectOf: CGSize(width: 300, height: 12), cornerRadius: 6)
        pkHPBar!.fillColor = SKColor(red: 0.9, green: 0.3, blue: 0.3, alpha: 1)
        pkHPBar!.strokeColor = .white
        pkHPBar!.position = CGPoint(x: W/2, y: H - 210)
        pkHPBar!.zPosition = 66
        addChild(pkHPBar!)

        closePanel()
        showToast("PK 开始！对战 \(opponent.rawValue) 高手")
    }

    private func updatePK(dt: TimeInterval) {
        guard pkActive, let foe = pkOpponent else { return }
        // 血条
        let ratio = max(0, CGFloat(foe.hp) / CGFloat(foe.maxHp))
        pkHPBar?.xScale = ratio
        pkHPBar?.position.x = W/2 - 300*(1-ratio)/2

        if foe.hp <= 0 { handlePKWin(); return }

        // 对手 AI：追逐并攻击主角
        let dx = hero.position.x - foe.position.x
        let dy = hero.position.y - foe.position.y
        let dist = hypot(dx, dy)
        if dist > 1 {
            foe.position.x += dx/dist * 80 * CGFloat(dt)
            foe.position.y += dy/dist * 80 * CGFloat(dt)
        }
        pkTimer += dt
        pkElapsed += dt
        if dist < 60 && pkTimer > 1.0 {
            pkTimer = 0
            hero.takeDamage(10 + save.level / 2)
            SoundManager.shared.playHurt()
        }

        // 40 秒超时判负
        if pkElapsed > 40 {
            handlePKLose()
        }
    }

    private func handlePKWin() {
        guard pkActive else { return }
        pkActive = false
        save.pkWins += 1
        let reward = 200 + save.level * 20
        save.gold += reward
        SoundManager.shared.playQuest()
        hero.gainExp(150)
        checkQuestProgress(type: .winPK, amount: 1)
        pkOpponent?.removeFromParent()
        pkOpponent = nil
        pkHPBar?.removeFromParent()
        saveProgress()
        updateHUD()
        showToast("PK 胜利！+\(reward) 金币")
        for _ in 0..<2 { spawnEnemy() }
    }

    private func handlePKLose() {
        guard pkActive else { return }
        pkActive = false
        save.pkLosses += 1
        hero.takeDamage(hero.hp)
        pkOpponent?.removeFromParent()
        pkOpponent = nil
        pkHPBar?.removeFromParent()
        saveProgress()
        showToast("PK 失败，再接再厉")
        for _ in 0..<2 { spawnEnemy() }
    }

    // MARK: - 药水使用

    private func usePotion() {
        // 优先用回血丹
        if hero.hp < hero.maxHP && save.potionsHP > 0 {
            save.potionsHP -= 1
            hero.heal(hero.maxHP)
            SoundManager.shared.playCoin()
            showToast("使用回血丹，HP 全满")
        } else if hero.mp < hero.maxMP && save.potionsMP > 0 {
            save.potionsMP -= 1
            hero.restoreMP(hero.maxMP)
            SoundManager.shared.playCoin()
            showToast("使用回蓝丹，MP 全满")
        } else {
            // 打开商城买药
            openPanel("shop")
            return
        }
        saveProgress()
        updateHUD()
    }

    // MARK: - 面板点击分发

    private func handlePanelClick(_ name: String) {
        if name.isEmpty { return }
        SoundManager.shared.playClick()

        // 通用返回
        if name == "resume" || name == "close" { closePanel(); return }
        if name == "sound" {
            save.soundEnabled.toggle()
            SoundManager.shared.setEnabled(save.soundEnabled)
            saveProgress()
            refreshPanel()
            return
        }

        // 面板间跳转
        if name == "open_map" { openPanel("map"); return }
        if name == "open_quest" { openPanel("quest"); return }
        if name == "open_pet" { openPanel("pet"); return }
        if name == "open_shop" { openPanel("shop"); return }

        // 职业
        if name.hasPrefix("prof_") {
            let raw = String(name.dropFirst(5))
            if let prof = Profession(rawValue: raw) {
                hero.changeProfession(prof)
                if let l1 = skill1Btn.children.first(where: { $0 is SKLabelNode }) as? SKLabelNode { l1.text = prof.skill1Name }
                if let l2 = skill2Btn.children.first(where: { $0 is SKLabelNode }) as? SKLabelNode { l2.text = prof.skill2Name }
                saveProgress()
                showToast("已切换职业：\(prof.rawValue)")
                refreshPanel()
            }
            return
        }
        // 武器穿戴
        if name.hasPrefix("weapon_") {
            let wid = String(name.dropFirst(7))
            if save.ownedWeapons.contains(wid) {
                save.equippedWeapon = wid
                saveProgress()
                updateHUD()
                SoundManager.shared.playCoin()
                let wname = weaponLibrary.first { $0.id == wid }?.name ?? "武器"
                showToast("已装备：\(wname)")
                refreshPanel()
            }
            return
        }
        // 地图
        if name.hasPrefix("map_") {
            let raw = String(name.dropFirst(4))
            if let map = MapScene(rawValue: raw) { switchScene(map) }
            return
        }
        // 任务
        if name.hasPrefix("quest_") {
            handleQuestClick(String(name.dropFirst(6)))
            return
        }
        // 商城
        if name.hasPrefix("shop_") {
            handleShopBuy(String(name.dropFirst(5)))
            return
        }
        // 宠物
        if name.hasPrefix("petsel_") {
            handlePetSelect(String(name.dropFirst(7)))
            return
        }
        // PK
        if name.hasPrefix("pk_") {
            let raw = String(name.dropFirst(3))
            if let prof = Profession(rawValue: raw) { startPK(opponent: prof) }
            return
        }
    }

    private func saveProgress() {
        save.highestLevel = max(save.highestLevel, save.level)
        SaveManager.shared.save(save)
    }
}
