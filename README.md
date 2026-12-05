# QQ降龙 · 单机怀旧版（iOS / SpriteKit）

这是一个**纯离线、可运行**的 iOS 游戏工程，用 SpriteKit 复刻了《QQ降龙》的核心操作体验：虚拟摇杆移动、技能释放、怪物追逐、击败计数。**不含任何网络请求**，可在 Mac + Xcode 上直接打开运行。

> ⚠️ 本工程仅用于个人学习研究。所用美术资源来自腾讯版权游戏《QQ降龙》(2019 年已停运)，请勿分发或上架。

---

## 项目结构

```
QQXLRetro/
├── QQXLRetro.xcodeproj/
│   └── project.pbxproj          # Xcode 工程配置
└── QQXLRetro/
    ├── AppDelegate.swift        # 应用入口
    ├── GameViewController.swift # 视图控制器，承载 SKView
    ├── GameScene.swift          # 主场景：游戏循环、刷怪、碰撞、HUD、输入
    ├── Hero.swift               # 主角：行走动画、技能、受伤、法力
    ├── Enemy.swift              # 敌人：追逐 AI、受击
    ├── VirtualJoystick.swift    # 虚拟摇杆
    ├── SpriteStore.swift        # 精灵资源加载器（复用 APK 提取的 PNG）
    ├── Info.plist
    ├── Assets.xcassets/
    └── Resources/               # 37 张精灵图（主角/敌人/翅膀/技能特效）
```

## 玩法说明

- **移动**：按住屏幕左下角虚拟摇杆，拖动控制方向
- **攻击**：点击右下角红色「斩」按钮，对 160 点内最近的敌人造成伤害（消耗 15 MP，带 0.55 秒冷却）
- **法力**：每秒自动回复 4 点 MP
- **怪物**：屏幕边缘持续刷新，追逐主角并造成伤害
- **HUD**：左上角显示 HP/MP，右上角显示击败数

## 如何在 Mac + Xcode 运行

### 前提
- macOS + Xcode 14 或更高版本
- 一台 iPhone 模拟器或真机

### 步骤

1. **把整个 `QQXLRetro` 文件夹拷贝到 Mac 上**

2. **打开工程**
   ```
   双击 QQXLRetro.xcodeproj
   ```
   或终端执行：`open QQXLRetro.xcodeproj`

3. **选择目标设备**
   在 Xcode 顶部工具栏的设备下拉框中，选择任意 iPhone 模拟器（如 iPhone 15）。

4. **设置签名**
   进入 `TARGETS → QQXLRetro → Signing & Capabilities`：
   - 勾选 `Automatically manage signing`
   - Team 选择你的 Apple ID（个人免费账号即可，需先在 Xcode → Settings → Accounts 登录 Apple ID）

5. **运行**
   按 `⌘ + R`（或点左上角 ▶ 按钮）编译并启动。

### Bundle ID
若签名冲突，可修改 `TARGETS → QQXLRetro → General → Bundle Identifier` 为你自己的唯一标识，例如 `com.yourname.qqxl.retro`。

---

## 与原作的技术对应关系

| 原作（Android / GLLib） | 本工程（iOS / SpriteKit） |
|---|---|
| `SurfaceView` + 16ms 帧循环 | `SKScene.update(_:)` 逐帧驱动 |
| `CGame` 状态机 | `GameScene` + 各实体类 |
| `keyPressed` 方向键 | `VirtualJoystick` 虚拟摇杆 |
| `ASprite` 序列帧动画 | `SKAction.animate(with:)` |
| `he0_*` 角色精灵 | `Hero` 主角贴图 |
| `ht_*` 怪物精灵 | `Enemy` 敌人贴图 |
| `wg_*` / `pt_*` 特效 | 技能与死亡特效 |
| `Canvas.draw*` HUD | `SKShapeNode` / `SKLabelNode` |

## 为什么是「单机版」

原作是强联网 MMO，服务器已于 2019 年停运，登录、战斗、社交全部依赖腾讯服务器（用的是 JCE/WUP 私有协议）。因此完整移植并不可行。本版本**剥离了所有网络依赖**，只复用了美术资源和核心操作手感，作为离线怀旧演示。

---

## 常见问题

**Q：编译报错 "Signing requires a team"？**
A：按上面步骤 4 配置签名，或用免费 Apple ID。

**Q：模拟器里看不到精灵图？**
A：确认 `Resources/` 里的 PNG 都在工程的 `Build Phases → Copy Bundle Resources` 中（本工程 pbxproj 已自动配置）。

**Q：想换成横屏？**
A：在 `GameViewController.swift` 的 `supportedInterfaceOrientations` 改为 `.landscape`，并在 `Info.plist` 的 `UISupportedInterfaceOrientations` 添加横屏项，同时调整 `GameScene` 的设计尺寸常量。

**Q：能否加音效、更多关卡、存档？**
A：可以。SpriteKit 有 `SKAudioNode` 可做音效；关卡可用多个 `SKScene`；存档可用 `UserDefaults`。这些是在本骨架基础上的自然扩展。
