import Foundation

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

    /// 技能名与消耗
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

/// 装备（武器）
struct Equipment: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let attackBonus: Int
}

/// 存档数据
struct GameSave: Codable {
    var profession: Profession = .shushan
    var level: Int = 1
    var exp: Int = 0
    var kills: Int = 0
    var equippedWeapon: String = "wn_0"
    var ownedWeapons: [String] = ["wn_0"]
    var soundEnabled: Bool = true
    var highestLevel: Int = 1

    /// 升级所需经验
    func expToNext() -> Int { level * 100 }

    /// 当前最大生命（随等级成长）
    func maxHP() -> Int { profession.baseHP + (level - 1) * 20 }
    func maxMP() -> Int { 60 + (level - 1) * 10 }
    func attack() -> Int { profession.baseAttack + (level - 1) * 4 }
}

/// 存档管理器
final class SaveManager {
    static let shared = SaveManager()
    private let key = "qqxl_save_v2"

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

    func reset() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// 武器库
let weaponLibrary: [Equipment] = [
    Equipment(id: "wn_0",  name: "青铜剑",   icon: "wn_0",  attackBonus: 0),
    Equipment(id: "wn_7",  name: "玄铁剑",   icon: "wn_7",  attackBonus: 5),
    Equipment(id: "wn_12", name: "寒霜刃",   icon: "wn_12", attackBonus: 10),
    Equipment(id: "wn_20", name: "流光剑",   icon: "wn_20", attackBonus: 16),
    Equipment(id: "wn_30", name: "龙鳞枪",   icon: "wn_30", attackBonus: 24),
    Equipment(id: "wn_38", name: "降龙神兵", icon: "wn_38", attackBonus: 35),
]

/// 场景定义（背景色 RGB 0~1）
enum MapScene: String, CaseIterable {
    case liai = "聊斋幽境"
    case xianshan = "仙山之巅"
    case zhanchang = "修罗战场"

    /// 背景色 (r, g, b)
    var sky: (CGFloat, CGFloat, CGFloat) {
        switch self {
        case .liai: return (0.08, 0.14, 0.16)      // 幽绿
        case .xianshan: return (0.10, 0.16, 0.28)  // 蓝色仙山
        case .zhanchang: return (0.22, 0.08, 0.08) // 血色战场
        }
    }

    var decoration: String {
        switch self {
        case .liai: return "pt_0"
        case .xianshan: return "wg_10"
        case .zhanchang: return "pt_5"
        }
    }
}
