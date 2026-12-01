import AVFoundation

/// Synthesised, asset-free gentle sounds: a soft bell chime and optional brown-noise ambience.
final class Sounds {
    static let shared = Sounds()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var noiseNode: AVAudioSourceNode?
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
    private var brown: Float = 0
    private var noiseGain: Float = 0          // current (smoothed) volume
    private var noiseTarget: Float = 0        // where the volume is fading to

    private init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        let node = AVAudioSourceNode { [unowned self] _, _, frameCount, abl -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(abl)
            for frame in 0..<Int(frameCount) {
                // Brown noise: integrated white noise, leaky to stay centred.
                let white = Float.random(in: -1...1)
                brown = (brown + 0.02 * white) / 1.02
                noiseGain += (noiseTarget - noiseGain) * 0.00005 // slow fade
                let sample = brown * 3.5 * noiseGain
                for buffer in buffers {
                    buffer.mData!.assumingMemoryBound(to: Float.self)[frame] = sample
                }
            }
            return noErr
        }
        noiseNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.9
    }

    private func ensureRunning() {
        if !engine.isRunning { try? engine.start() }
    }

    /// A soft, bowl-like chime. `rising` plays an ascending pair (break → focus), otherwise descending.
    func chime(rising: Bool = false) {
        ensureRunning()
        let notes: [Float] = rising ? [392, 523.25] : [523.25, 392] // G4/C5
        let sr = Float(format.sampleRate)
        let length = Int(sr * 4.2)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length)) else { return }
        buffer.frameLength = AVAudioFrameCount(length)
        let l = buffer.floatChannelData![0], r = buffer.floatChannelData![1]

        for i in 0..<length {
            let t = Float(i) / sr
            var s: Float = 0
            for (n, f) in notes.enumerated() {
                let start = Float(n) * 0.55
                guard t >= start else { continue }
                let lt = t - start
                let attack = min(1, lt / 0.012)
                let env = attack * exp(-lt * 1.6)
                // fundamental + soft inharmonic partials for a bowl-ish tone
                s += env * (sin(2 * .pi * f * lt)
                            + 0.35 * sin(2 * .pi * f * 2.76 * lt) * exp(-lt * 2.5)
                            + 0.15 * sin(2 * .pi * f * 5.4 * lt) * exp(-lt * 4))
            }
            s *= 0.16
            l[i] = s; r[i] = s
        }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    func setAmbience(_ on: Bool) {
        if on { ensureRunning() }
        noiseTarget = on ? 0.35 : 0
    }
}
