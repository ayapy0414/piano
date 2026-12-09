import AVFoundation

/// マイクの音量だけを見る係。録音も保存もしない
final class MicMonitor {
    private let engine = AVAudioEngine()
    private var running = false

    /// 音量(RMS)を受け取りながら聞き始める。マイクが使えなければ false
    func start(onLevel: @escaping @Sendable (Float) -> Void) -> Bool {
        guard !running else { return true }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { return false }
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.makeTap(onLevel))
        do {
            try engine.start()
            running = true
            return true
        } catch {
            input.removeTap(onBus: 0)
            return false
        }
    }

    func stop() {
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        running = false
    }

    nonisolated private static func makeTap(_ onLevel: @escaping @Sendable (Float) -> Void) -> AVAudioNodeTapBlock {
        return { buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let n = Int(buffer.frameLength)
            guard n > 0 else { return }
            var sum: Float = 0
            for i in 0..<n { sum += channel[i] * channel[i] }
            onLevel(sqrtf(sum / Float(n)))
        }
    }

    /// マイクの許可をもらう(初回だけ確認の画面が出る)
    static func requestPermission() async -> Bool {
        await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            AVAudioApplication.requestRecordPermission { granted in
                c.resume(returning: granted)
            }
        }
    }
}
