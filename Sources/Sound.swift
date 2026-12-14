import Foundation
import AVFoundation

// MARK: - Tiny chiptune synthesizer

private enum Waveform { case square, triangle, sine, saw, noise }

private enum Synth {
    static let sampleRate = 44100.0

    static func midi(_ note: Int) -> Double {
        440.0 * pow(2.0, Double(note - 69) / 12.0)
    }

    /// Adds a tone (or sweep) to a mono sample buffer.
    static func add(_ samples: inout [Float], start: Double = 0, dur: Double, f0: Double, f1: Double? = nil,
                    wave: Waveform, gain: Double, attack: Double = 0.004, decay: Double = 0, release: Double = 0.02,
                    vibratoHz: Double = 0, vibratoDepth: Double = 0, lowpass: Double = 0.6, seed: UInt64 = 0x1234) {
        let sr = sampleRate
        let startIndex = max(0, Int(start * sr))
        let count = Int(dur * sr)
        guard count > 0, startIndex < samples.count else { return }
        var phase = 0.0
        var noiseState = seed &* 6364136223846793005 &+ 1442695040888963407
        var filtered = 0.0
        let twoPi = 2.0 * Double.pi
        let endFreq = f1 ?? f0
        for i in 0..<count {
            let idx = startIndex + i
            if idx >= samples.count { break }
            let t = Double(i) / sr
            let u = Double(i) / Double(max(1, count - 1))
            var f = f0 + (endFreq - f0) * u
            if vibratoDepth != 0 { f += sin(twoPi * vibratoHz * t) * vibratoDepth }
            phase += twoPi * f / sr
            var v: Double
            switch wave {
            case .square:
                v = sin(phase) >= 0 ? 1.0 : -1.0
            case .triangle:
                let p = (phase / twoPi).truncatingRemainder(dividingBy: 1.0)
                v = 4.0 * abs(p - 0.5) - 1.0
            case .sine:
                v = sin(phase)
            case .saw:
                let p = (phase / twoPi).truncatingRemainder(dividingBy: 1.0)
                v = 2.0 * p - 1.0
            case .noise:
                noiseState = noiseState &* 6364136223846793005 &+ 1442695040888963407
                let raw = Double((noiseState >> 33) & 0x7FFF_FFFF) / Double(0x7FFF_FFFF) * 2.0 - 1.0
                filtered += (raw - filtered) * lowpass
                v = filtered
            }
            var env = 1.0
            if attack > 0 { env *= min(1.0, t / attack) }
            if decay > 0 { env *= exp(-t * decay) }
            if release > 0 {
                let rem = dur - t
                if rem < release { env *= max(0, rem / release) }
            }
            samples[idx] += Float(v * env * gain)
        }
    }

    static func addNoise(_ samples: inout [Float], start: Double = 0, dur: Double, gain: Double, attack: Double = 0.003,
                         decay: Double = 18, release: Double = 0.015, lowpass: Double = 0.5, seed: UInt64 = 7) {
        add(&samples, start: start, dur: dur, f0: 0, wave: .noise, gain: gain, attack: attack, decay: decay,
            release: release, lowpass: lowpass, seed: seed)
    }

    static func pcmBuffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<samples.count {
            channel[i] = max(-1.0, min(1.0, samples[i]))
        }
        return buffer
    }

    static func master(_ samples: inout [Float], drive: Double = 1.0, fadeIn: Double = 0.002, fadeOut: Double = 0.02) {
        for i in samples.indices {
            samples[i] = Float(tanh(Double(samples[i]) * drive))
        }
        let sr = sampleRate
        let inN = min(samples.count, Int(fadeIn * sr))
        if inN > 0 {
            for i in 0..<inN { samples[i] *= Float(Double(i) / Double(inN)) }
        }
        let outN = min(samples.count, Int(fadeOut * sr))
        if outN > 0 {
            for i in 0..<outN {
                let idx = samples.count - 1 - i
                samples[idx] *= Float(Double(i) / Double(outN))
            }
        }
    }

    static func makeSFX() -> [SoundEffect: [Float]] {
        var out: [SoundEffect: [Float]] = [:]
        func make(_ dur: Double, _ body: (inout [Float]) -> Void) -> [Float] {
            var s = [Float](repeating: 0, count: Int(dur * sampleRate))
            body(&s)
            master(&s, drive: 1.1)
            return s
        }

        out[.jump] = make(0.16) { s in
            add(&s, dur: 0.11, f0: 280, f1: 560, wave: .square, gain: 0.17, decay: 12, release: 0.02)
            add(&s, dur: 0.10, f0: 520, f1: 720, wave: .triangle, gain: 0.08, decay: 14, release: 0.02)
        }
        out[.attack] = make(0.20) { s in
            addNoise(&s, dur: 0.13, gain: 0.32, attack: 0.015, decay: 22, lowpass: 0.55, seed: 11)
            add(&s, dur: 0.10, f0: 780, f1: 300, wave: .square, gain: 0.09, decay: 20, release: 0.02)
        }
        out[.hit] = make(0.14) { s in
            addNoise(&s, dur: 0.07, gain: 0.38, attack: 0.001, decay: 45, lowpass: 0.82, seed: 12)
            add(&s, dur: 0.10, f0: 175, f1: 70, wave: .square, gain: 0.24, decay: 24, release: 0.02)
            add(&s, dur: 0.07, f0: 420, f1: 160, wave: .triangle, gain: 0.14, decay: 28, release: 0.02)
        }
        out[.hurt] = make(0.34) { s in
            add(&s, dur: 0.25, f0: 270, f1: 85, wave: .saw, gain: 0.22, decay: 7, release: 0.04)
            add(&s, dur: 0.12, f0: 520, f1: 180, wave: .square, gain: 0.10, decay: 14, release: 0.02)
            addNoise(&s, dur: 0.12, gain: 0.24, decay: 20, lowpass: 0.45, seed: 13)
        }
        out[.block] = make(0.28) { s in
            add(&s, dur: 0.16, f0: 1046, wave: .triangle, gain: 0.20, attack: 0.001, decay: 22, release: 0.05)
            add(&s, dur: 0.12, f0: 1568, wave: .square, gain: 0.10, attack: 0.001, decay: 30, release: 0.04)
            add(&s, dur: 0.10, f0: 784, wave: .sine, gain: 0.14, attack: 0.001, decay: 26, release: 0.04)
            addNoise(&s, dur: 0.045, gain: 0.28, attack: 0.001, decay: 60, lowpass: 0.9, seed: 14)
        }
        out[.guardBreak] = make(0.45) { s in
            add(&s, dur: 0.34, f0: 660, f1: 105, wave: .saw, gain: 0.26, decay: 7, release: 0.05)
            add(&s, dur: 0.22, f0: 330, f1: 70, wave: .square, gain: 0.12, decay: 10, release: 0.04)
            addNoise(&s, dur: 0.28, gain: 0.28, decay: 13, lowpass: 0.5, seed: 15)
        }
        out[.dodge] = make(0.20) { s in
            addNoise(&s, dur: 0.17, gain: 0.26, attack: 0.035, decay: 16, lowpass: 0.22, seed: 16)
            add(&s, dur: 0.15, f0: 260, f1: 130, wave: .sine, gain: 0.08, decay: 12, release: 0.03)
        }
        out[.pickup] = make(0.95) { s in
            let notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]
            for (i, f) in notes.enumerated() {
                let t = Double(i) * 0.085
                let g = i == notes.count - 1 ? 0.20 : 0.15
                add(&s, start: t, dur: 0.45, f0: f, wave: .triangle, gain: g, attack: 0.004, decay: 7, release: 0.1)
                add(&s, start: t, dur: 0.25, f0: f * 2, wave: .square, gain: 0.035, attack: 0.003, decay: 12, release: 0.06)
            }
            add(&s, start: 0.42, dur: 0.9, f0: 1046.5, wave: .sine, gain: 0.10, attack: 0.05, decay: 3, release: 0.4)
            add(&s, start: 0.42, dur: 0.9, f0: 1568.0, wave: .sine, gain: 0.06, attack: 0.05, decay: 3, release: 0.4)
            add(&s, start: 0.42, dur: 0.9, f0: 784.0, wave: .triangle, gain: 0.07, attack: 0.03, decay: 3, release: 0.4)
        }
        out[.shatter] = make(0.55) { s in
            addNoise(&s, dur: 0.34, gain: 0.36, attack: 0.002, decay: 11, lowpass: 0.68, seed: 17)
            add(&s, dur: 0.22, f0: 130, f1: 45, wave: .square, gain: 0.24, decay: 13, release: 0.04)
            addNoise(&s, start: 0.06, dur: 0.04, gain: 0.24, decay: 40, lowpass: 0.95, seed: 18)
            addNoise(&s, start: 0.14, dur: 0.04, gain: 0.20, decay: 40, lowpass: 0.9, seed: 19)
            addNoise(&s, start: 0.23, dur: 0.05, gain: 0.17, decay: 36, lowpass: 0.85, seed: 20)
        }
        out[.reflect] = make(0.30) { s in
            add(&s, dur: 0.18, f0: 1318.5, wave: .triangle, gain: 0.20, attack: 0.001, decay: 22, release: 0.06)
            add(&s, dur: 0.12, f0: 1760, wave: .square, gain: 0.10, attack: 0.001, decay: 30, release: 0.04)
            add(&s, dur: 0.10, f0: 700, f1: 1700, wave: .sine, gain: 0.10, decay: 10, release: 0.02)
        }
        out[.bossRoar] = make(1.25) { s in
            add(&s, dur: 1.05, f0: 135, f1: 55, wave: .saw, gain: 0.25, attack: 0.05, decay: 2.6, release: 0.25, vibratoHz: 12, vibratoDepth: 8)
            add(&s, dur: 0.95, f0: 96, f1: 48, wave: .square, gain: 0.13, attack: 0.04, decay: 3, release: 0.2, vibratoHz: 7, vibratoDepth: 4)
            addNoise(&s, dur: 0.8, gain: 0.20, attack: 0.06, decay: 4, lowpass: 0.14, seed: 21)
        }
        out[.bossSlam] = make(0.55) { s in
            add(&s, dur: 0.42, f0: 115, f1: 36, wave: .sine, gain: 0.46, attack: 0.002, decay: 9, release: 0.08)
            add(&s, dur: 0.3, f0: 72, f1: 40, wave: .square, gain: 0.18, attack: 0.002, decay: 13, release: 0.05)
            addNoise(&s, dur: 0.3, gain: 0.34, attack: 0.001, decay: 15, lowpass: 0.24, seed: 22)
        }
        out[.bossCast] = make(0.28) { s in
            add(&s, dur: 0.22, f0: 150, f1: 270, wave: .saw, gain: 0.15, attack: 0.02, decay: 7, release: 0.04)
            addNoise(&s, dur: 0.14, gain: 0.16, attack: 0.02, decay: 16, lowpass: 0.3, seed: 23)
        }
        out[.bossHit] = make(0.24) { s in
            addNoise(&s, dur: 0.09, gain: 0.38, attack: 0.001, decay: 32, lowpass: 0.74, seed: 24)
            add(&s, dur: 0.14, f0: 150, f1: 60, wave: .square, gain: 0.26, decay: 20, release: 0.03)
            add(&s, dur: 0.10, f0: 430, f1: 200, wave: .triangle, gain: 0.12, decay: 24, release: 0.03)
        }
        out[.bossDeath] = make(1.9) { s in
            let notes: [Double] = [329.6, 261.6, 196.0, 146.8, 110.0, 82.4, 55.0]
            for (i, f) in notes.enumerated() {
                let t = Double(i) * 0.15
                add(&s, start: t, dur: 0.5, f0: f, wave: .saw, gain: 0.17, attack: 0.005, decay: 5, release: 0.12)
                add(&s, start: t, dur: 0.4, f0: f * 0.5, wave: .square, gain: 0.08, attack: 0.005, decay: 7, release: 0.1)
            }
            addNoise(&s, start: 0.95, dur: 0.8, gain: 0.26, attack: 0.01, decay: 5, lowpass: 0.18, seed: 25)
            add(&s, start: 1.12, dur: 0.55, f0: 80, f1: 30, wave: .sine, gain: 0.36, decay: 6, release: 0.12)
        }
        out[.death] = make(0.85) { s in
            add(&s, dur: 0.68, f0: 310, f1: 64, wave: .square, gain: 0.20, decay: 4.6, release: 0.08)
            add(&s, dur: 0.62, f0: 155, f1: 40, wave: .saw, gain: 0.15, decay: 5, release: 0.08)
            addNoise(&s, dur: 0.35, gain: 0.18, decay: 10, lowpass: 0.28, seed: 26)
        }
        out[.rest] = make(1.0) { s in
            let notes: [Double] = [392.0, 523.25, 659.25, 783.99, 1046.5]
            for (i, f) in notes.enumerated() {
                let t = Double(i) * 0.10
                add(&s, start: t, dur: 0.6, f0: f, wave: .sine, gain: 0.12, attack: 0.02, decay: 5, release: 0.2)
                add(&s, start: t, dur: 0.5, f0: f, wave: .triangle, gain: 0.07, attack: 0.02, decay: 6, release: 0.15)
            }
            add(&s, start: 0.28, dur: 0.8, f0: 523.25, wave: .sine, gain: 0.07, attack: 0.1, decay: 2.5, release: 0.35)
        }
        out[.ward] = make(0.26) { s in
            add(&s, dur: 0.22, f0: 150, wave: .square, gain: 0.18, decay: 10, release: 0.04, vibratoHz: 26, vibratoDepth: 22)
            addNoise(&s, dur: 0.12, gain: 0.14, decay: 20, lowpass: 0.4, seed: 27)
        }
        out[.deny] = make(0.24) { s in
            add(&s, start: 0, dur: 0.09, f0: 196, wave: .square, gain: 0.16, decay: 9, release: 0.02)
            add(&s, start: 0.11, dur: 0.10, f0: 147, wave: .square, gain: 0.16, decay: 9, release: 0.02)
        }
        out[.denySoft] = make(0.16) { s in
            add(&s, dur: 0.11, f0: 240, f1: 185, wave: .square, gain: 0.12, decay: 14, release: 0.03)
        }
        out[.select] = make(0.24) { s in
            add(&s, start: 0, dur: 0.07, f0: 660, wave: .square, gain: 0.14, decay: 10, release: 0.02)
            add(&s, start: 0.075, dur: 0.12, f0: 990, wave: .square, gain: 0.14, decay: 10, release: 0.04)
            add(&s, start: 0.075, dur: 0.12, f0: 1320, wave: .triangle, gain: 0.09, decay: 12, release: 0.04)
        }
        out[.step] = make(0.09) { s in
            addNoise(&s, dur: 0.055, gain: 0.10, attack: 0.002, decay: 40, lowpass: 0.22, seed: 28)
        }
        out[.mote] = make(0.5) { s in
            let notes: [Double] = [1046.5, 1318.5, 1568.0, 2093.0]
            for (i, f) in notes.enumerated() {
                add(&s, start: Double(i) * 0.055, dur: 0.25, f0: f, wave: .triangle, gain: 0.13, attack: 0.002, decay: 12, release: 0.08)
                add(&s, start: Double(i) * 0.055, dur: 0.18, f0: f * 2, wave: .sine, gain: 0.04, attack: 0.002, decay: 16, release: 0.05)
            }
        }
        return out
    }

    /// A slow, looping dungeon lullaby: four bars of pad, bass and plucked arpeggio.
    static func makeMusic() -> [Float] {
        let sr = sampleRate
        let bpm = 76.0
        let beat = 60.0 / bpm
        let bar = beat * 4.0
        let bars = 4
        let total = bar * Double(bars)
        var s = [Float](repeating: 0, count: Int(total * sr))

        // D minor colour: Dm - Bb - F - C
        let chords: [(bass: Int, pad: [Int], pattern: [Int])] = [
            (38, [50, 53, 57], [0, 1, 2, 3, 2, 1, 2, 1]),   // Dm
            (34, [46, 50, 53], [0, 1, 2, 3, 2, 1, 2, 1]),   // Bb
            (41, [53, 57, 60], [0, 1, 2, 3, 2, 1, 2, 1]),   // F
            (36, [48, 52, 55], [0, 1, 2, 3, 2, 1, 2, 1]),   // C
        ]
        for (i, chord) in chords.enumerated() {
            let barStart = Double(i) * bar
            // Pad.
            for note in chord.pad {
                let f = midi(note)
                add(&s, start: barStart, dur: bar - 0.1, f0: f, wave: .triangle, gain: 0.050, attack: 0.55, decay: 0.05, release: 0.65, vibratoHz: 0.27, vibratoDepth: 0.8)
                add(&s, start: barStart, dur: bar - 0.1, f0: f * 1.004, wave: .sine, gain: 0.040, attack: 0.8, decay: 0.02, release: 0.6)
            }
            // Bass.
            for half in 0..<2 {
                let t = barStart + Double(half) * beat * 2.0
                let f = midi(chord.bass)
                add(&s, start: t, dur: beat * 2.0 - 0.05, f0: f, wave: .sine, gain: 0.15, attack: 0.04, decay: 0.9, release: 0.25)
                add(&s, start: t, dur: beat * 1.8, f0: f, wave: .triangle, gain: 0.055, attack: 0.03, decay: 1.6, release: 0.22)
            }
            // Plucked arpeggio in eighth notes.
            let tones = chord.pad.map { $0 + 12 }
            for step in 0..<8 {
                let idx = chord.pattern[step]
                let note = idx == 3 ? tones[0] + 12 : tones[idx]
                let f = midi(note)
                let t = barStart + Double(step) * beat * 0.5
                let accent = step % 4 == 0 ? 1.0 : 0.72
                let isLast = i == bars - 1 && step == 7
                add(&s, start: t, dur: isLast ? beat * 0.55 : beat * 1.25, f0: f, wave: .triangle,
                    gain: 0.105 * accent, attack: 0.006, decay: isLast ? 7.0 : 4.6, release: 0.16)
                add(&s, start: t, dur: beat * 0.6, f0: f * 2, wave: .sine, gain: 0.028 * accent, attack: 0.004, decay: 8.5, release: 0.1)
            }
            // Glassy bell notes.
            add(&s, start: barStart, dur: 1.7, f0: midi(chord.pad[2] + 24), wave: .sine, gain: 0.034, attack: 0.01, decay: 2.2, release: 0.4)
            add(&s, start: barStart + beat * 2.5, dur: 1.3, f0: midi(chord.pad[0] + 24), wave: .sine, gain: 0.024, attack: 0.01, decay: 2.6, release: 0.35)
        }
        // Soft fades so the loop restarts without a click.
        master(&s, drive: 1.05, fadeIn: 0.04, fadeOut: 0.12)
        return s
    }
}

// MARK: - Sound engine

final class SoundEngine {
    static let shared = SoundEngine()

    private let engine = AVAudioEngine()
    private let musicPlayer = AVAudioPlayerNode()
    private var sfxPlayers: [AVAudioPlayerNode] = []
    private var sfxBuffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var musicBuffer: AVAudioPCMBuffer?
    private var nextPlayer = 0
    private var available = false
    private var muted = false
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    private let musicVolume: Float = 0.52
    private let sfxVolume: Float = 0.62

    private init() {
        setup()
    }

    private func setup() {
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        musicPlayer.volume = musicVolume

        // A small round-robin pool lets sound effects overlap.
        for _ in 0..<8 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            p.volume = sfxVolume
            sfxPlayers.append(p)
        }

        let sfx = Synth.makeSFX()
        for (effect, samples) in sfx {
            if let buffer = Synth.pcmBuffer(samples, format: format) {
                sfxBuffers[effect] = buffer
            }
        }
        if let buffer = Synth.pcmBuffer(Synth.makeMusic(), format: format) {
            musicBuffer = buffer
        }

        engine.mainMixerNode.outputVolume = muted ? 0 : 1.0
        engine.prepare()
        do {
            try engine.start()
            available = true
            if let mb = musicBuffer {
                musicPlayer.scheduleBuffer(mb, at: nil, options: [.loops], completionHandler: nil)
                musicPlayer.play()
            }
        } catch {
            available = false
            NSLog("Aegis of Ash: audio unavailable (\(error.localizedDescription))")
        }
    }

    func play(_ effect: SoundEffect) {
        guard available, !muted, engine.isRunning, let buffer = sfxBuffers[effect] else { return }
        guard !sfxPlayers.isEmpty else { return }
        let player = sfxPlayers[nextPlayer]
        nextPlayer = (nextPlayer + 1) % sfxPlayers.count
        if player.isPlaying { player.stop() }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    func toggleMute() {
        muted.toggle()
        engine.mainMixerNode.outputVolume = muted ? 0 : 1.0
    }
}
