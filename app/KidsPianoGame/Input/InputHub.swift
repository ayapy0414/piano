import Foundation
import Observation

/// 入力の窓口。MIDIでも、テスト用の画面の鍵盤でも、同じ「この音が押された」として渡す
@Observable @MainActor
final class InputHub {
    private(set) var pressed: Set<Int> = []
    private(set) var lastNoteOnTime: Date = .distantPast
    private(set) var midiSourceCount = 0

    /// 今の画面が受け取る。画面が出たときに設定し、消えるときに nil に戻す
    @ObservationIgnored var onNoteOn: ((Int) -> Void)?

    @ObservationIgnored private var midi: MIDIInput?
    private let audio: AudioEngine

    init(audio: AudioEngine) {
        self.audio = audio
        midi = MIDIInput { [weak self] isOn, note in
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.handle(isOn: isOn, note: note)
                }
            }
        }
        refreshMIDI()
    }

    func refreshMIDI() {
        midiSourceCount = MIDIInput.sourceCount
    }

    private func handle(isOn: Bool, note: Int) {
        if isOn {
            pressed.insert(note)
            lastNoteOnTime = Date()
            onNoteOn?(note)
        } else {
            pressed.remove(note)
        }
    }

    /// テスト用の画面の鍵盤。電子ピアノがないときの確認用(音はアプリから鳴らす)
    func screenKey(_ note: Int) {
        audio.playNote(note, seconds: 0.4)
        handle(isOn: true, note: note)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            MainActor.assumeIsolated {
                self?.handle(isOn: false, note: note)
            }
        }
    }
}
