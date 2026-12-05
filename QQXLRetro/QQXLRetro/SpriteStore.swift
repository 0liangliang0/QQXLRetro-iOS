import SpriteKit

/// 精灵资源仓库 —— 直接复用从 QQ降龙 APK 提取的原始 PNG
final class SpriteStore {

    static let shared = SpriteStore()
    private var cache: [String: SKTexture] = [:]

    /// 从主 bundle 加载纹理并缓存（文件名带 .png 扩展名）
    func texture(_ name: String) -> SKTexture {
        if let cached = cache[name] { return cached }
        let image = UIImage(named: name) ?? UIImage()
        let tex = SKTexture(image: image)
        tex.filteringMode = .nearest       // 复古像素风：最近邻采样
        cache[name] = tex
        return tex
    }

    /// 按文件名数组加载帧
    func frames(_ names: [String]) -> [SKTexture] {
        names.map { texture($0) }
    }

    /// 职业技能特效帧
    func skillFrames(kind: Int) -> [SKTexture] {
        switch kind {
        case 0: return ["pt_0", "pt_1", "pt_2", "pt_3"].map { texture($0) }
        case 1: return ["pt_4", "pt_5", "pt_6", "pt_7"].map { texture($0) }
        default: return ["wg_10", "wg_11", "wg_12", "wg_13"].map { texture($0) }
        }
    }

    /// 翅膀特效帧
    func wingFrames() -> [SKTexture] {
        ["wg_0", "wg_10", "wg_11", "wg_12", "wg_13", "wg_14", "wg_15", "wg_16"].map { texture($0) }
    }

    /// 怪物精灵（用 he 系列角色）
    func monsterFrames() -> [[SKTexture]] {
        [
            ["he0_0", "he0_2"],
            ["he0_3", "he0_6"],
            ["he0_9", "he0_16"],
            ["he0_18", "he0_19"],
            ["he0_23", "he0_26"],
        ].map { frames($0) }
    }

    /// BOSS 精灵
    func bossFrames() -> [SKTexture] {
        frames(["he0_29", "he0_28", "he1_29", "he1_28"])
    }

    /// 宠物/坐骑帧
    func petFrames() -> [SKTexture] {
        frames(["he0_11", "he0_12", "he0_22", "a0_62"])
    }

    /// 武器图标
    func weaponIcon(_ id: String) -> SKTexture { texture(id) }
}
