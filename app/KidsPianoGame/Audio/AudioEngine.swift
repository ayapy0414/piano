import AVFoundation

/// 音を鳴らす係。ピアノの音(仮の音色)とビートを担当する
@MainActor
final class AudioEngine {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let drums = AVAudioPlayerNode()

    private var kick: AVAudioPCMBuffer?
    private var kickSoft: AVAudioPCMBuffer?
    private var clap: AVAudioPCMBuffer?

    private var timer: Timer?
    private var startSeconds: Double = 0
    private var secondsPerBeat: Double = 0.75
    private var nextBeatToSchedule = 0
    private(set) var isBeatRunning = false
    var beatsPerBar = 4

    init() {
        Self.configureSession()
        engine.attach(sampler)
        engine.attach(drums)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)

        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let format = AVAudioFormat(standardFormatWithSampleRate: rate > 0 ? rate : 44_100, channels: 1)!
        engine.connect(drums, to: engine.mainMixerNode, format: format)

        kick = Self.makeKick(format: format, gain: 0.9)
        kickSoft = Self.makeKick(format: format, gain: 0.5)
        clap = Self.makeClap(format: format, gain: 0.35)
        startEngine()
    }

    static func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default,
                                 options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers])
        try? session.setActive(true)
    }

    private func startEngine() {
        engine.prepare()
        do {
            try engine.start()
            drums.play()
        } catch {
            print("AudioEngine start failed: \(error)")
        }
    }

    // MARK: - ピアノの音(仮)

    /// 指定した音を鳴らす。SoundFont を読み込むまでは、サンプラーの標準の音色になる
    func playNote(_ pitch: Int, seconds: Double = 0.6) {
        if !engine.isRunning { startEngine() }
        let note = UInt8(clamping: pitch)
        sampler.startNote(note, withVelocity: 90, onChannel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            MainActor.assumeIsolated {
                self?.sampler.stopNote(note, onChannel: 0)
            }
        }
    }

    // MARK: - ビート

    func startBeat(bpm: Double) {
        stopBeat()
        if !engine.isRunning { startEngine() }
        secondsPerBeat = 60.0 / max(bpm, 30)
        startSeconds = Self.now() + 0.15
        nextBeatToSchedule = 0
        isBeatRunning = true
        scheduleAhead()
        timer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.scheduleAhead()
            }
        }
    }

    func stopBeat() {
        timer?.invalidate()
        timer = nil
        guard isBeatRunning else { return }
        isBeatRunning = false
        drums.stop()
        drums.play()
    }

    /// 今が何拍目か(0 = 最初の拍。小数つき)。ビートが止まっていれば nil
    func beatPosition() -> Double? {
        guard isBeatRunning else { return nil }
        return (Self.now() - startSeconds) / secondsPerBeat
    }

    private func scheduleAhead() {
        guard isBeatRunning else { return }
        let now = Self.now()
        while startSeconds + Double(nextBeatToSchedule) * secondsPerBeat < now + 0.3 {
            let t = startSeconds + Double(nextBeatToSchedule) * secondsPerBeat
            if t >= now - 0.01, let buffer = buffer(forBeat: nextBeatToSchedule) {
                let when = AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: t))
                drums.scheduleBuffer(buffer, at: when, options: [], completionHandler: nil)
            }
            nextBeatToSchedule += 1
        }
    }

    /// 1拍目=大きいドン、3拍目=小さいドン、2・4拍目=パン
    private func buffer(forBeat beat: Int) -> AVAudioPCMBuffer? {
        switch beat % beatsPerBar {
        case 0: return kick
        case 2: return kickSoft
        default: return clap
        }
    }

    private static func now() -> Double {
        AVAudioTime.seconds(forHostTime: mach_absolute_time())
    }

    // MARK: - ドラムの音をその場で作る

    private static func makeKick(format: AVAudioFormat, gain: Float) -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        let length = AVAudioFrameCount(sr * 0.25)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = length
        var phase = 0.0
        for i in 0..<Int(length) {
            let t = Double(i) / sr
            let freq = 50 + 110 * exp(-t * 30)
            phase += 2 * Double.pi * freq / sr
            data[i] = Float(sin(phase) * exp(-t * 14)) * gain
        }
        return buffer
    }

    private static func makeClap(format: AVAudioFormat, gain: Float) -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        let length = AVAudioFrameCount(sr * 0.15)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = length
        for i in 0..<Int(length) {
            let t = Double(i) / sr
            let noise = Double(Float.random(in: -1...1))
            let tone = sin(2 * Double.pi * 1_200 * t) * 0.3
            data[i] = Float((noise * 0.7 + tone) * exp(-t * 35)) * gain
        }
        return buffer
    }
}
