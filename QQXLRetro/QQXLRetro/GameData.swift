import Foundation
import UIKit

// ============================================================
// QQ降龙 单机版 v3 数据层
// 职业 / 装备 / 宠物 / NPC / 任务 / 商城 / 地图 / PK / 存档
// 说明：原作任务与商城文本原存于服务器，本地版本按仙侠题材离线重建
// ============================================================

/// 职业定义
enum Profession: String, Codable, CaseIterable {
    case shushan = "蜀山"
    case xuanxin = "玄心"
    case fantian = "梵天"

    var icon: String {
        switch self {
        case .shushan: return "he0_24"
        case .xuanxin: return "he0_20"
        case .fantian: return "he0_10"
        }
    }
    var frames: [String] {
        switch self {
        case .shushan: return ["he0_24", "he0_25", "he1_24", "he1_25"]
        case .xuanxin: return ["he0_20", "he0_5", "he1_20", "he1_5"]
        case .fantian: return ["he0_10", "he0_1", "he1_10", "he1_1"]
        }
    }
    var pkFrames: [String] {
        switch self {
        case .shushan: return ["he1_24", "he1_25", "he0_24", "he0_25"]
        case .xuanxin: return ["he1_20", "he1_5", "he0_20", "he0_5"]
        case .fantian: return ["he1_10", "he1_1", "he0_10", "he0_1"]
        }
    }
    var baseAttack: Int {
        switch self {
        case .shushan: return 14
        case .xuanxin: return 18
        case .fantian: return 16
        }
    }
    var baseHP: Int {
        switch self {
        case .shushan: return 140
        case .xuanxin: return 100
        case .fantian: return 120
        }
    }
    var skill1Name: String {
        switch self {
        case .shushan: return "剑气斩"
        case .xuanxin: return "寒冰咒"
        case .fantian: return "烈焰击"
        }
    }
    var skill2Name: String {
        switch self {
        case .shushan: return "万剑归宗"
        case .xuanxin: return "暴风雪"
        case .fantian: return "天火焚城"
        }
    }
    var desc: String {
        switch self {
        case .shushan: return "高血量 · 均衡"
        case .xuanxin: return "高攻击 · 群攻"
        case .fantian: return "攻守兼备"
        }
    }
}

/// 装备（武器/防具/饰品）
struct Equipment: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let attackBonus: Int
    let defBonus: Int
    let price: Int

    init(id: String, name: String, icon: String, attackBonus: Int, defBonus: Int = 0, price: Int = 0) {
        self.id = id; self.name = name; self.icon = icon
        self.attackBonus = attackBonus; self.defBonus = defBonus; self.price = price
    }
}

/// 宠物定义
struct PetDef: Codable, Identifiable {
    let id: String
    let name: String
    let frames: [String]
    let baseAttack: Int
    let baseHP: Int
    let desc: String
    let price: Int          // 0 = 初始赠送

    var icon: String { frames.first ?? "a0_0" }
}

/// NPC 定义（地图上的任务发布人 / 商人 / 铁匠）
enum NPCType: String, Codable {
    case questGiver = "任务使者"
    case merchant = "商城商人"
    case blacksmith = "铁匠铺"
    case arena = "PK擂台"
}

struct NPCDef: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let type: NPCType
    let greeting: String
}

/// 任务定义
struct QuestDef: Codable, Identifiable {
    let id: String
    let name: String
    let desc: String
    let targetType: QuestTarget
    let targetCount: Int
    let rewardGold: Int
    let rewardExp: Int
    let rewardItem: String?     // 可奖励宠物/装备 id

    enum QuestTarget: String, Codable {
        case killNormal = "击杀普通怪物"
        case killElite = "击杀精英怪物"
        case killBoss = "击败BOSS"
        case reachLevel = "达到等级"
        case winPK = "赢得PK"
    }
}

/// 商城商品
struct ShopItem: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let price: Int
    let kind: ShopKind
    let amount: Int
    let desc: String

    enum ShopKind: String, Codable {
        case potionHP = "回血丹"
        case potionMP = "回蓝丹"
        case pet = "宠物"
        case equipment = "装备"
        case mount = "坐骑"
    }
}

/// 场景定义（背景色 RGB 0~1）
enum MapScene: String, CaseIterable, Codable {
    case liai = "聊斋幽境"
    case xianshan = "仙山之巅"
    case zhanchang = "修罗战场"
    case huaguo = "花果灵山"
    case donghai = "东海龙宫"
    case huoshan = "火焰魔域"
    case youming = "幽冥地府"
    case tianting = "凌霄天宫"

    /// 背景色 (r, g, b)
    var sky: (CGFloat, CGFloat, CGFloat) {
        switch self {
        case .liai:     return (0.08, 0.14, 0.16)  // 幽绿
        case .xianshan: return (0.10, 0.16, 0.28)  // 蓝色仙山
        case .zhanchang:return (0.22, 0.08, 0.08)  // 血色战场
        case .huaguo:   return (0.12, 0.22, 0.10)  // 翠绿山林
        case .donghai:  return (0.06, 0.18, 0.26)  // 深海蓝
        case .huoshan:  return (0.28, 0.12, 0.04)  // 岩浆橙
        case .youming:  return (0.10, 0.08, 0.16)  // 幽紫
        case .tianting: return (0.20, 0.22, 0.32)  // 天庭银蓝
        }
    }
    var decoration: String {
        switch self {
        case .liai:     return "pt_0"
        case .xianshan: return "wg_10"
        case .zhanchang:return "pt_5"
        case .huaguo:   return "bd_5"
        case .donghai:  return "bd_9"
        case .huoshan:  return "pt_4"
        case .youming:  return "bd_14"
        case .tianting: return "bd_15"
        }
    }
    var recommendLevel: Int {
        switch self {
        case .liai: return 1
        case .xianshan: return 5
        case .huaguo: return 10
        case .donghai: return 15
        case .zhanchang: return 20
        case .huoshan: return 25
        case .youming: return 30
        case .tianting: return 35
        }
    }
    /// 该地图的NPC
    var npcs: [String] {
        switch self {
        case .liai:     return ["npc_quest", "npc_merchant"]
        case .xianshan: return ["npc_blacksmith", "npc_quest2"]
        case .zhanchang:return ["npc_arena", "npc_merchant2"]
        case .huaguo:   return ["npc_quest3", "npc_merchant"]
        case .donghai:  return ["npc_blacksmith", "npc_quest2"]
        case .huoshan:  return ["npc_arena", "npc_merchant2"]
        case .youming:  return ["npc_quest3", "npc_arena"]
        case .tianting: return ["npc_quest", "npc_blacksmith", "npc_arena"]
        }
    }
}

// ============================================================
// 图鉴数据
// ============================================================

let weaponLibrary: [Equipment] = [
    Equipment(id: "wn_0",  name: "青铜剑",   icon: "wn_0",  attackBonus: 0,  price: 0),
    Equipment(id: "wn_7",  name: "玄铁剑",   icon: "wn_7",  attackBonus: 5,  price: 300),
    Equipment(id: "wn_12", name: "寒霜刃",   icon: "wn_12", attackBonus: 10, price: 700),
    Equipment(id: "wn_20", name: "流光剑",   icon: "wn_20", attackBonus: 16, price: 1400),
    Equipment(id: "wn_30", name: "龙鳞枪",   icon: "wn_30", attackBonus: 24, price: 2600),
    Equipment(id: "wn_38", name: "降龙神兵", icon: "wn_38", attackBonus: 35, price: 5000),
]

let petLibrary: [PetDef] = [
    PetDef(id: "pet_fox",   name: "火尾灵狐", frames: ["a0_0","a0_1","a0_2","a0_3"], baseAttack: 8,  baseHP: 60,  desc: "初始仙宠 · 均衡", price: 0),
    PetDef(id: "pet_bird",  name: "青羽仙鹤", frames: ["a0_62","a0_63","a0_68","a0_69"], baseAttack: 12, baseHP: 50, desc: "高攻击 · 敏捷", price: 800),
    PetDef(id: "pet_tiger", name: "白虎灵兽", frames: ["he0_21","he1_21","he0_27","he1_23"], baseAttack: 18, baseHP: 100, desc: "高血量 · 强攻", price: 2200),
    PetDef(id: "pet_dragon",name: "冰晶龙宠", frames: ["he0_120","he1_27","he0_28","he1_29"], baseAttack: 25, baseHP: 120, desc: "传说神宠 · 极强", price: 4800),
]

let npcLibrary: [NPCDef] = [
    NPCDef(id: "npc_quest",   name: "任务使者·青岚", icon: "he0_4",  type: .questGiver,  greeting: "少侠，江湖有新的历练等你完成！"),
    NPCDef(id: "npc_quest2",  name: "任务使者·云鹤", icon: "he1_4",  type: .questGiver,  greeting: "前方的路途凶险，接取任务再出发吧。"),
    NPCDef(id: "npc_quest3",  name: "任务使者·灵狐", icon: "he1_16", type: .questGiver,  greeting: "听说宠物们最近不安分，快去看看吧！"),
    NPCDef(id: "npc_merchant",name: "商城商人·阿宝", icon: "he1_19", type: .merchant,    greeting: "来看看有什么好宝贝，童叟无欺！"),
    NPCDef(id: "npc_merchant2",name:"商城商人·金童", icon: "he1_23", type: .merchant,    greeting: "限量仙丹，走过路过不要错过！"),
    NPCDef(id: "npc_blacksmith",name:"铁匠·铸天",   icon: "he0_7",  type: .blacksmith,  greeting: "好剑需好料，我这里有各路神兵。"),
    NPCDef(id: "npc_arena",   name: "擂台主持·战狂", icon: "he0_8",  type: .arena,       greeting: "想切磋武艺？来PK擂台一较高下！"),
]

let questLibrary: [QuestDef] = [
    QuestDef(id: "q_kill5",   name: "初入江湖",   desc: "击杀 5 只普通怪物",       targetType: .killNormal, targetCount: 5,  rewardGold: 120, rewardExp: 80,  rewardItem: nil),
    QuestDef(id: "q_kill15",  name: "除恶务尽",   desc: "击杀 15 只普通怪物",      targetType: .killNormal, targetCount: 15, rewardGold: 300, rewardExp: 200, rewardItem: nil),
    QuestDef(id: "q_elite3",  name: "精英猎手",   desc: "击败 3 只精英怪物",       targetType: .killElite,  targetCount: 3,  rewardGold: 350, rewardExp: 250, rewardItem: nil),
    QuestDef(id: "q_boss1",   name: "降魔先锋",   desc: "击败 1 只BOSS",           targetType: .killBoss,   targetCount: 1,  rewardGold: 500, rewardExp: 400, rewardItem: nil),
    QuestDef(id: "q_lv5",     name: "小有所成",   desc: "角色达到 5 级",           targetType: .reachLevel, targetCount: 5,  rewardGold: 200, rewardExp: 0,   rewardItem: "wn_7"),
    QuestDef(id: "q_lv10",    name: "声名鹊起",   desc: "角色达到 10 级",          targetType: .reachLevel, targetCount: 10, rewardGold: 600, rewardExp: 0,   rewardItem: "pet_bird"),
    QuestDef(id: "q_pk3",     name: "擂台霸主",   desc: "赢得 3 场PK",             targetType: .winPK,      targetCount: 3,  rewardGold: 800, rewardExp: 500, rewardItem: nil),
]

let shopLibrary: [ShopItem] = [
    ShopItem(id: "s_hp",   name: "回血丹",   icon: "by_0",  price: 60,   kind: .potionHP,    amount: 1, desc: "恢复全部生命"),
    ShopItem(id: "s_mp",   name: "回蓝丹",   icon: "by_5",  price: 60,   kind: .potionMP,    amount: 1, desc: "恢复全部法力"),
    ShopItem(id: "s_hp5",  name: "大还丹x5", icon: "by_10", price: 250,  kind: .potionHP,    amount: 5, desc: "恢复生命 x5"),
    ShopItem(id: "s_pet2", name: "青羽仙鹤", icon: "a0_62", price: 800,  kind: .pet,         amount: 1, desc: "高攻击仙宠"),
    ShopItem(id: "s_pet3", name: "白虎灵兽", icon: "he0_21",price: 2200, kind: .pet,         amount: 1, desc: "强力神兽"),
    ShopItem(id: "s_pet4", name: "冰晶龙宠", icon: "he0_120",price:4800,kind: .pet,         amount: 1, desc: "传说神宠"),
    ShopItem(id: "s_w7",   name: "玄铁剑",   icon: "wn_7",  price: 300,  kind: .equipment,   amount: 1, desc: "攻击+5"),
    ShopItem(id: "s_w20",  name: "流光剑",   icon: "wn_20", price: 1400, kind: .equipment,   amount: 1, desc: "攻击+16"),
    ShopItem(id: "s_mount",name: "祥云坐骑", icon: "bd_5",  price: 1000, kind: .mount,       amount: 1, desc: "炫酷坐骑装饰"),
]

// ============================================================
// 存档数据
// ============================================================

struct GameSave: Codable {
    var profession: Profession = .shushan
    var level: Int = 1
    var exp: Int = 0
    var kills: Int = 0
    var equippedWeapon: String = "wn_0"
    var ownedWeapons: [String] = ["wn_0"]
    var soundEnabled: Bool = true
    var highestLevel: Int = 1

    // v3 新增
    var gold: Int = 200
    var ownedPets: [String] = ["pet_fox"]
    var activePet: String = "pet_fox"
    var petLevels: [String: Int] = ["pet_fox": 1]
    var completedQuests: [String] = []
    var questProgress: [String: Int] = [:]     // taskId -> 当前进度
    var potionsHP: Int = 3
    var potionsMP: Int = 3
    var pkWins: Int = 0
    var pkLosses: Int = 0
    var ownedMounts: [String] = []
    var activeMount: String = ""
    var lastScene: String = MapScene.liai.rawValue

    func expToNext() -> Int { level * 100 }
    func maxHP() -> Int { profession.baseHP + (level - 1) * 20 }
    func maxMP() -> Int { 60 + (level - 1) * 10 }
    func attack() -> Int { profession.baseAttack + (level - 1) * 4 }
    func defense() -> Int { level / 3 }
}

/// 存档管理器
final class SaveManager {
    static let shared = SaveManager()
    private let key = "qqxl_save_v3"

    func load() -> GameSave {
        guard let data = UserDefaults.standard.data(forKey: key),
              let save = try? JSONDecoder().decode(GameSave.self, from: data) else {
            return GameSave()
        }
        return save
    }
    func save(_ state: GameSave) {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
    func reset() { UserDefaults.standard.removeObject(forKey: key) }
}
