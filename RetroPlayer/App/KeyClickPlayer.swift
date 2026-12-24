import AVFoundation
import Foundation

/// Makes a tiny mechanical click, with a voice to match each kind of control.
@MainActor
final class KeyClickPlayer {
    static let shared = KeyClickPlayer()

    private var pools: [PlayerModel.KeyClickVoice: [AVAudioPlayer]] = [:]
    private var next: [PlayerModel.KeyClickVoice: Int] = [:]

    /// Prepares the click players and an ambient session, which mixes with the music.
    func prepare() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.ambient)
            try session.setActive(true)
        } catch {} // Never activate the default kind, which would stop the music.

        if pools.isEmpty {
            for voice in PlayerModel.KeyClickVoice.allCases {
                let data = Self.makeClick(voice)
                var players: [AVAudioPlayer] = []
                for _ in 0..<4 {
                    if let player = try? AVAudioPlayer(data: data) { players.append(player) }
                }
                pools[voice] = players
            }
        }
        for players in pools.values {
            for player in players { player.prepareToPlay() }
        }
    }

    func play(_ voice: PlayerModel.KeyClickVoice, volume: Float) {
        guard volume > 0 else { return }
        if pools.isEmpty { prepare() }
        guard let players = pools[voice], !players.isEmpty else { return }

        let index = (next[voice] ?? 0) % players.count
        next[voice] = (index + 1) % players.count
        let player = players[index]
        if player.isPlaying { player.stop() }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    /// Builds a short PCM click, shaped to suit one kind of control.
    private static func makeClick(_ voice: PlayerModel.KeyClickVoice) -> Data {
        let sampleRate = 44_100
        let duration: Double
        let attack: Double
        let decay: Double
        let partials: [(frequency: Double, gain: Double)]
        let noiseGain: Double
        let gain: Double
        switch voice {
        case .detent: // A bright, quick tick for a wheel.
            duration = 0.014; attack = 0.0002; decay = 330
            partials = [(frequency: 3300, gain: 0.6), (frequency: 5600, gain: 0.35)]
            noiseGain = 0.4; gain = 0.8
        case .tap: // A rounder, softer tap for pads and glass.
            duration = 0.028; attack = 0.0012; decay = 140
            partials = [(frequency: 920, gain: 0.65), (frequency: 1480, gain: 0.28)]
            noiseGain = 0.16; gain = 0.8
        case .clack: // A deeper, heavier clack for keys and joysticks.
            duration = 0.032; attack = 0.0004; decay = 95
            partials = [(frequency: 380, gain: 0.65), (frequency: 760, gain: 0.35), (frequency: 1480, gain: 0.18)]
            noiseGain = 0.45; gain = 1.0
        }
        let count = Int(Double(sampleRate) * duration)
        var samples: [Int16] = []
        samples.reserveCapacity(count)
        var seed: UInt32 = 0x9E3779B9

        for index in 0..<count {
            seed = seed &* 1664525 &+ 1013904223
            let noise = Double(seed >> 8) / Double(1 << 24) * 2 - 1
            let time = Double(index) / Double(sampleRate)
            let envelope = min(time / attack, 1) * exp(-time * decay)
            var body = noise * noiseGain
            for partial in partials {
                body += sin(2 * .pi * partial.frequency * time) * partial.gain
            }
            let sample = max(-1, min(1, body * envelope * gain))
            samples.append(Int16(sample * Double(Int16.max)))
        }

        let dataSize = UInt32(samples.count * MemoryLayout<Int16>.size)
        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        append(UInt32(36) + dataSize, to: &data)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        append(UInt32(16), to: &data)
        append(UInt16(1), to: &data)
        append(UInt16(1), to: &data)
        append(UInt32(sampleRate), to: &data)
        append(UInt32(sampleRate * 2), to: &data)
        append(UInt16(2), to: &data)
        append(UInt16(16), to: &data)
        data.append(contentsOf: Array("data".utf8))
        append(dataSize, to: &data)
        for sample in samples { append(sample, to: &data) }
        return data
    }

    private static func append<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var little = value.littleEndian
        data.append(contentsOf: withUnsafeBytes(of: &little) { Array($0) })
    }
}
