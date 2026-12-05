import SpriteKit

/// 精灵资源仓库 —— 直接复用从 QQ降龙 APK 中提取的原始 PNG
/// 所有贴图都是 J2ME/GLLib 时代的序列帧，按前缀分组命名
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

    /// 加载一组序列帧，如 he0_0 ... he0_5
    func frames(prefix: String, count: Int, start: Int = 0) -> [SKTexture] {
        (start..<(start + count)).map { texture("\(prefix)_\($0)") }
    }

    /// 主角：he0_0 起的一组角色立绘
    func heroFrames() -> [SKTexture] {
        frames(prefix: "he0", count: 6)
    }

    /// 灵宠/坐骑：a0 系列小精灵
    func petFrames() -> [SKTexture] {
        frames(prefix: "a0", count: 8, start: 20)
    }

    /// 敌人：ht 系列怪物
    func enemyFrames() -> [SKTexture] {
        frames(prefix: "ht", count: 6)
    }

    /// 翅膀特效：wg 系列（原始编号不连续，用实际存在的编号）
    func wingFrames() -> [SKTexture] {
        ["wg_0", "wg_10", "wg_11", "wg_12", "wg_13", "wg_14", "wg_15", "wg_16"]
            .map { texture($0) }
    }

    /// 技能特效：pt 系列
    func skillFrames() -> [SKTexture] {
        frames(prefix: "pt", count: 8)
    }
}
