# QQ降龙 · 单机怀旧版 v2（iOS / SpriteKit）

一个**功能完整的离线单机 RPG**，用 SpriteKit 复刻《QQ降龙》的核心玩法。**纯离线、无网络请求、无签名配置**，下载后自己签名即可运行。

> ⚠️ 仅供个人学习研究。美术资源来自腾讯《QQ降龙》(2019 年停运)，请勿分发或上架。

---

## v2 新增功能

| 功能 | 说明 |
|---|---|
| **三职业系统** | 蜀山（高血量）、玄心（高攻击）、梵天（均衡），各有独特角色动画与技能名 |
| **等级成长** | 击杀获得经验，升级提升 HP/MP/攻击力，满血复活 |
| **双技能** | 单体技能（12 MP / 1.2秒CD）+ 群攻技能（25 MP / 3秒CD） |
| **装备系统** | 6 件武器，击杀装备当前武器可解锁下一件，攻击力递增 0→35 |
| **三张地图** | 聊斋幽境 / 仙山之巅 / 修罗战场，不同背景与装饰 |
| **三档怪物** | 普通 / 精英 / BOSS（45秒刷新一次，独立血条） |
| **存档系统** | UserDefaults 自动保存等级、经验、装备、职业、击败数、音效设置 |
| **音效系统** | AVAudioEngine 实时合成 8 种音效（技能/受击/击败/升级等），无需音频文件 |
| **宠物跟随** | 主角身边跟随一只仙宠动画 |
| **暂停菜单** | 切换职业、更换武器、音效开关、切换地图、继续游戏 |

## 操作说明

- **移动**：按住左下虚拟摇杆拖动
- **技能1**：右下蓝色按钮（单体攻击，范围 170）
- **技能2**：右下红色按钮（群攻，范围 260）
- **地图切换**：右上「图」按钮
- **暂停/菜单**：右上「II」按钮

## 项目结构

```
QQXLRetro/
├── QQXLRetro.xcodeproj/project.pbxproj
└── QQXLRetro/
    ├── AppDelegate.swift          # 入口
    ├── GameViewController.swift   # 视图容器
    ├── GameScene.swift            # 主场景（625行）：循环/刷怪/碰撞/技能/菜单
    ├── Hero.swift                 # 主角：三职业/等级/装备/双技能
    ├── Enemy.swift                # 敌人：三档难度/追逐AI
    ├── VirtualJoystick.swift      # 虚拟摇杆
    ├── SpriteStore.swift          # 精灵加载器
    ├── GameData.swift             # 职业/装备/存档/地图 数据模型
    ├── SoundManager.swift         # 合成音效
    ├── Info.plist
    ├── Assets.xcassets/
    └── Resources/                 # 98 张精灵图（从原APK提取）
```

## 在 Mac + Xcode 运行

1. 拷贝整个 `QQXLRetro` 文件夹到 Mac
2. 双击 `QQXLRetro.xcodeproj` 打开
3. 选 iPhone 模拟器（如 iPhone 15）
4. TARGETS → Signing & Capabilities → 勾选 `Automatically manage signing`，Team 选你的 Apple ID（免费即可）
5. `⌘+R` 编译运行

若 Bundle ID 冲突，改成你自己的唯一标识即可。

## 技术映射（原作 → 本工程）

| 原作（Android/GLLib） | iOS/SpriteKit |
|---|---|
| SurfaceView + 16ms 帧循环 | `SKScene.update(_:)` |
| CGame 状态机 + UI 表单 | `GameScene` + 菜单节点 |
| `keyPressed` 方向键 | `VirtualJoystick` |
| `ASprite` 序列帧 | `SKAction.animate` |
| SQLite `RecordStore` 存档 | `UserDefaults` + JSON |
| 网络协议 / 账号 | 全部移除（纯离线） |

## 常见问题

- **编译报签名错误**：按上面步骤 4 配置，或用免费 Apple ID。
- **看不到精灵图**：确认 `Resources/` 的 PNG 在 Build Phases → Copy Bundle Resources 中（pbxproj 已配置）。
- **想扩展**：可加更多地图、宠物战斗、PK 系统、存档云同步等，都基于现有骨架。
