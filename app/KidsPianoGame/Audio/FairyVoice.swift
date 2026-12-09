import AVFoundation

/// 妖精のセリフ(仮)。本番の声を録音するまでは、端末の読み上げ機能で話す
@MainActor
final class FairyVoice: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// 話し終わるまで待つ
    func say(_ text: String) async {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        utterance.pitchMultiplier = 1.5
        utterance.rate = 0.47
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            continuation = c
            synthesizer.speak(utterance)
        }
    }

    /// 待たずに話させる
    func sayAndForget(_ text: String) {
        Task { await say(text) }
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        finish()
    }

    private func finish() {
        continuation?.resume()
        continuation = nil
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.finish() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.finish() }
    }
}
