import AVFoundation
import SpriteKit

/// 简易音效管理器 —— 用 AVAudioEngine 合成复古音效，无需外部音频文件
final class SoundManager {
    static let shared = SoundManager()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var enabled = true

    init() {
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }

    func setEnabled(_ value: Bool) { enabled = value }

    /// 生成一段音调并播放
    private func tone(freq: Double, duration: Double, volume: Float = 0.25, type: String = "sine") {
        guard enabled else { return }
        let sampleRate = 44100.0
        let count = Int(sampleRate * duration)
        var samples = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let envelope = Float(1.0 - Double(i) / Double(count))  // 渐弱
            switch type {
            case "square":
                samples[i] = (sin(2 * .pi * freq * t) >= 0 ? 1 : -1) * envelope * volume
            case "noise":
                samples[i] = Float.random(in: -1...1) * envelope * volume
            default:
                samples[i] = Float(sin(2 * .pi * freq * t)) * envelope * volume
            }
        }
        let buffer = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!,
                                      frameCapacity: AVAudioFrameCount(count))!
        buffer.frameLength = AVAudioFrameCount(count)
        if let channel = buffer.floatChannelData { for i in 0..<count { channel[0][i] = samples[i] } }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying { try? player.play() }
    }

    func playSkill() { tone(freq: 660, duration: 0.25, volume: 0.2, type: "square") }
    func playHit() { tone(freq: 180, duration: 0.12, volume: 0.3, type: "noise") }
    func playKill() { tone(freq: 880, duration: 0.3, volume: 0.25) }
    func playLevelUp() {
        tone(freq: 523, duration: 0.15, volume: 0.25)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.tone(freq: 659, duration: 0.15, volume: 0.25) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) { self.tone(freq: 784, duration: 0.25, volume: 0.25) }
    }
    func playHurt() { tone(freq: 120, duration: 0.2, volume: 0.3, type: "square") }
    func playClick() { tone(freq: 440, duration: 0.08, volume: 0.15) }
    func playCoin() {
        tone(freq: 1046, duration: 0.1, volume: 0.2)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.tone(freq: 1318, duration: 0.18, volume: 0.2) }
    }
    func playQuest() {
        tone(freq: 659, duration: 0.12, volume: 0.22)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { self.tone(freq: 880, duration: 0.12, volume: 0.22) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { self.tone(freq: 1174, duration: 0.25, volume: 0.22) }
    }
    func playPet() { tone(freq: 784, duration: 0.18, volume: 0.2, type: "square") }
}
