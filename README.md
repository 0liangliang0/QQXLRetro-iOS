# QQ降龙 · 单机怀旧版 v3（iOS / SpriteKit）

一个**功能完整的离线单机 RPG**。纯离线、无网络请求、无签名配置，下载后自签即可运行。

> ⚠️ 仅供个人学习研究。美术资源来自腾讯《QQ降龙》(2019 年停运)，请勿分发或上架。
> 说明：原作任务与商城文本原本存于服务器，本地版本按仙侠题材**离线重建**了等价玩法。

---

## v3 新增功能

| 系统 | 说明 |
|---|---|
| 🐾 **宠物战斗** | 宠物跟随主角、自动索敌、自动释放弹幕攻击、可被击伤、6 秒复活；击杀分经验；4 种宠物可切换出战 |
| ⚔️ **PK 擂台** | 与三职业 AI 高手对战，独立血条、40 秒超时判负，胜利得金币+经验，统计胜负场次 |
| 🗺️ **8 张地图** | 聊斋幽境 / 仙山之巅 / 修罗战场 / 花果灵山 / 东海龙宫 / 火焰魔域 / 幽冥地府 / 凌霄天宫，各有推荐等级 |
| 👤 **NPC 人物** | 每张地图有 2~3 个 NPC（任务使者 / 商城商人 / 铁匠 / 擂台主持），点击对话并打开对应功能 |
| 📜 **任务系统** | 7 个任务（击杀/精英/BOSS/等级/PK），实时进度追踪，达标后领奖（金币/经验/装备/宠物） |
| 🛒 **商城系统** | 9 种商品（回血丹/回蓝丹/宠物/武器/坐骑），用击杀获得的金币购买 |
| 💰 **金币经济** | 击杀怪物掉落金币，任务奖励，商城消费，形成完整闭环 |
| 🧪 **药水快捷栏** | 一键使用回血丹/回蓝丹，缺药时自动打开商城 |
| 💾 **存档升级** | v3 存档：金币、宠物、任务进度、PK 战绩、坐骑、最后地图全部持久化 |

### 沿用 v2 功能
三职业（蜀山/玄心/梵天）、等级成长、双技能、装备系统、三档怪物(普通/精英/BOSS)、宠物、音效、暂停菜单。

## 操作说明

- **移动**：左下虚拟摇杆拖动
- **技1 / 技2**：右下蓝色/红色按钮
- **药**：右下绿色按钮（回血/回蓝）
- **任 / 宠 / 图**：右上功能按钮（任务 / 宠物 / 地图）
- **II**：暂停菜单（职业切换、音效、进入商城）
- **NPC**：走到地图上方 NPC 处点击，对话并接任务/购物/PK

## 项目结构

```
QQXLRetro/
├── QQXLRetro.xcodeproj/project.pbxproj
└── QQXLRetro/
    ├── AppDelegate.swift / GameViewController.swift
    ├── GameScene.swift       # 主场景（1151行）：循环/刷怪/碰撞/技能/宠物/任务/商城/PK/NPC/菜单
    ├── Hero.swift            # 主角：三职业/等级/装备/双技能
    ├── Enemy.swift           # 敌人：三档难度/追逐AI/血条
    ├── Pet.swift             # 战斗宠物：跟随/自动攻击/复活/升级
    ├── VirtualJoystick.swift # 虚拟摇杆
    ├── SpriteStore.swift     # 精灵加载器
    ├── GameData.swift        # 职业/装备/宠物/NPC/任务/商城/地图/PK 数据模型 + 存档
    ├── SoundManager.swift    # 合成音效
    ├── Info.plist / Assets.xcassets/
    └── Resources/            # 133 张精灵图（从原APK提取）
```

## 在 Mac + Xcode 运行

1. 拷贝整个 `QQXLRetro` 文件夹到 Mac
2. 双击 `QQXLRetro.xcodeproj` 打开
3. 选 iPhone 模拟器（如 iPhone 15）
4. TARGETS → Signing & Capabilities → 勾选 `Automatically manage signing`，Team 选你的 Apple ID（免费即可）
5. `⌘+R` 编译运行

## 技术映射（原作 → 本工程）

| 原作（Android/GLLib） | iOS/SpriteKit |
|---|---|
| SurfaceView + 16ms 帧循环 | `SKScene.update(_:)` |
| CGame 状态机 + UI 表单 | `GameScene` + 面板节点 |
| `keyPressed` 方向键 | `VirtualJoystick` |
| `ASprite` 序列帧 | `SKAction.animate` |
| SQLite `RecordStore` 存档 | `UserDefaults` + JSON (Codable) |
| 服务器任务/商城协议 | 本地图鉴数据 + 金币经济（离线重建） |
| 网络账号/支付 | 全部移除（纯离线） |

## 常见问题

- **编译报签名错误**：按上面步骤 4 配置，或用免费 Apple ID。
- **看不到精灵图**：确认 `Resources/` 的 PNG 在 Build Phases → Copy Bundle Resources 中（pbxproj 已配置）。
- **旧存档不继承**：v3 使用新的存档键 `qqxl_save_v3`，从全新角色开始。
