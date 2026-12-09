import Foundation
import Observation

/// 1回の練習の進み方(指の位置合わせ → 声の返事 → カウント → 演奏 → ごほうび)
@Observable @MainActor
final class PracticeSession {
    enum Phase: Equatable {
        case handSetup   // 指の位置合わせ(ドレミファソを順番に押す)
        case askReady    // 「じゅんび できた?」→ 声の返事を待つ
        case countIn     // ビートに合わせて 1・2・3・4
        case playing     // 演奏(まってくれるモード)
        case finished    // ごほうび
    }

    static let setupPitches = [60, 62, 64, 65, 67]
    /// 声とみなす音量(RMS)。部屋や端末に合わせて調整する
    static let voiceThreshold: Float = 0.03

    let song: Song

    private(set) var phase: Phase = .handSetup
    private(set) var setupStep = 0
    private(set) var index = 0
    /// 止まったときのヒントの段階。0:なし 1:音符が跳ねる 2:音名を言う 3:指を光らせる 4:音を聞かせる
    private(set) var hintLevel = 0
    /// 正解のたびに増える(キラキラ演出のきっかけ)
    private(set) var sparkleCount = 0
    /// 間違いのたびに増える(やさしく知らせる演出のきっかけ)
    private(set) var wrongCount = 0
    private(set) var message = ""
    private(set) var listening = false
    private(set) var micLevel: Float = 0
    private(set) var countNumber: Int?
    private(set) var stars = 0
    private(set) var acceptKeyToStart = false

    private let audio: AudioEngine
    private let voice: FairyVoice
    private let mic = MicMonitor()
    @ObservationIgnored private var flowTask: Task<Void, Never>?
    @ObservationIgnored private var hintTask: Task<Void, Never>?
    @ObservationIgnored private var noteStart = Date()
    @ObservationIgnored private var wrongInRow = 0
    @ObservationIgnored private var hintsUsed: [Int] = []
    @ObservationIgnored private var lastKeyTime = Date.distantPast

    init(song: Song, audio: AudioEngine, voice: FairyVoice) {
        self.song = song
        self.audio = audio
        self.voice = voice
    }

    // MARK: - 画面に出す情報

    /// 指の位置合わせのときに五線譜に出す音
    var setupNotes: [NoteEvent] {
        Self.setupPitches.map { NoteEvent(pitch: $0, duration: .quarter, finger: Pitch.rightHandFinger($0)) }
    }

    var currentNote: NoteEvent? {
        guard phase == .playing, song.right.indices.contains(index) else { return nil }
        return song.right[index]
    }

    /// 妖精がいる指(1〜5)
    var fairyFinger: Int? {
        switch phase {
        case .handSetup: return min(setupStep, 4) + 1
        case .askReady, .countIn: return 1
        case .playing: return currentNote?.finger
        case .finished: return nil
        }
    }

    /// 光らせる指(ヒント)
    var glowingFinger: Int? {
        switch phase {
        case .handSetup: return min(setupStep, 4) + 1
        case .playing: return hintLevel >= 3 || wrongInRow >= 2 ? currentNote?.finger : nil
        default: return nil
        }
    }

    // MARK: - 流れ

    func start() {
        stopTasks()
        phase = .handSetup
        setupStep = 0
        message = "ドに 1のゆびを おいてね"
        flowTask = Task {
            await voice.say("ドに いちの ゆびを おいてね。ゆびの たいそう、いくよ!")
        }
    }

    /// もういっかい(指の位置合わせは飛ばす)
    func restart() {
        stopTasks()
        index = 0
        hintLevel = 0
        hintsUsed = []
        wrongInRow = 0
        stars = 0
        goAskReady()
    }

    func stop() {
        stopTasks()
        mic.stop()
        audio.stopBeat()
        voice.stop()
    }

    private func stopTasks() {
        flowTask?.cancel()
        hintTask?.cancel()
        flowTask = nil
        hintTask = nil
    }

    // MARK: - 鍵盤が押された

    func handle(_ note: Int) {
        lastKeyTime = Date()
        switch phase {
        case .handSetup:
            if note == Self.setupPitches[setupStep] {
                sparkleCount += 1
                setupStep += 1
                if setupStep >= Self.setupPitches.count {
                    goAskReady()
                }
            } else {
                wrongCount += 1
            }
        case .askReady:
            if note == 60 {
                flowTask?.cancel()
                mic.stop()
                listening = false
                flowTask = Task { await begin() }
            }
        case .countIn, .finished:
            break
        case .playing:
            guard let target = currentNote else { return }
            if note == target.pitch {
                correct()
            } else {
                wrong()
            }
        }
    }

    // MARK: - 声の返事

    private func goAskReady() {
        stopTasks()
        phase = .askReady
        acceptKeyToStart = false
        flowTask = Task { await askFlow() }
    }

    private func askFlow() async {
        await voice.say("じゅんび OK!")
        let permitted = await MicMonitor.requestPermission()
        for attempt in 0..<2 {
            guard !Task.isCancelled, phase == .askReady else { return }
            message = attempt == 0 ? "じゅんび できた?\n「はーい!」って いってね" : "もういっかい\n「はーい!」って いってね"
            await voice.say(attempt == 0 ? "じゅんび できた? はーいって いってね" : "もういっかい、はーいって いってね")
            guard !Task.isCancelled, phase == .askReady else { return }
            if permitted, await listenForVoice(seconds: 5) {
                await begin()
                return
            }
        }
        guard !Task.isCancelled, phase == .askReady else { return }
        acceptKeyToStart = true
        message = "ドを おしても はじまるよ"
        await voice.say("ドを おしても はじまるよ")
    }

    /// 声らしい大きさの音が 0.3 秒続いたら返事とみなす
    private func listenForVoice(seconds: Double) async -> Bool {
        let started = mic.start { [weak self] level in
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.micLevel = level
                }
            }
        }
        guard started else { return false }
        listening = true
        defer {
            mic.stop()
            listening = false
            micLevel = 0
        }
        var loudSince: Date?
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            try? await Task.sleep(for: .milliseconds(50))
            if Task.isCancelled || phase != .askReady { return false }
            let pianoRecently = Date().timeIntervalSince(lastKeyTime) < 1
            if micLevel > Self.voiceThreshold && !pianoRecently {
                if loudSince == nil { loudSince = Date() }
                if let since = loudSince, Date().timeIntervalSince(since) >= 0.3 {
                    return true
                }
            } else {
                loudSince = nil
            }
        }
        return false
    }

    // MARK: - カウントと演奏

    private func begin() async {
        acceptKeyToStart = false
        message = "いくよ〜!"
        await voice.say("いくよ〜!")
        guard !Task.isCancelled else { return }

        phase = .countIn
        message = ""
        audio.startBeat(bpm: song.tempo)
        for beat in 0..<4 {
            await waitUntilBeat(Double(beat))
            if Task.isCancelled { return }
            countNumber = beat + 1
        }
        await waitUntilBeat(4)
        if Task.isCancelled { return }
        countNumber = nil

        phase = .playing
        index = 0
        resetNoteTimer()
        startHintLoop()
    }

    private func waitUntilBeat(_ target: Double) async {
        while !Task.isCancelled, (audio.beatPosition() ?? -1) < target {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func resetNoteTimer() {
        noteStart = Date()
        hintLevel = 0
        wrongInRow = 0
    }

    private func startHintLoop() {
        hintTask?.cancel()
        hintTask = Task {
            while !Task.isCancelled, phase == .playing {
                try? await Task.sleep(for: .milliseconds(150))
                updateHints()
            }
        }
    }

    /// 止まっている時間に応じて、ヒントを1段ずつ足す
    private func updateHints() {
        guard phase == .playing else { return }
        let t = Date().timeIntervalSince(noteStart)
        let target = t >= 8 ? 4 : t >= 6 ? 3 : t >= 4 ? 2 : t >= 2 ? 1 : 0
        if target > hintLevel { raiseHint(to: target) }
    }

    private func raiseHint(to level: Int) {
        guard let note = currentNote else { return }
        let from = hintLevel
        hintLevel = level
        if from < 2 && level >= 2 {
            voice.sayAndForget("\(Pitch.name(note.pitch)) だよ〜")
        }
        if from < 3 && level >= 3, let finger = note.finger {
            voice.sayAndForget("\(finger)の ゆび!")
        }
        if from < 4 && level >= 4 {
            audio.playNote(note.pitch, seconds: 0.8)
        }
    }

    private func correct() {
        hintsUsed.append(hintLevel)
        sparkleCount += 1
        index += 1
        if index >= song.right.count {
            finish()
        } else {
            resetNoteTimer()
        }
    }

    private func wrong() {
        wrongCount += 1
        wrongInRow += 1
        if wrongInRow >= 2 && hintLevel < 3 {
            raiseHint(to: 3)
        }
    }

    private func finish() {
        hintTask?.cancel()
        phase = .finished
        audio.stopBeat()
        let bigHints = hintsUsed.filter { $0 >= 3 }.count
        stars = hintsUsed.allSatisfy { $0 == 0 } ? 3 : (bigHints <= 1 ? 2 : 1)
        message = "じょうず〜!"
        voice.sayAndForget("じょうずに ひけたね!")
    }
}
