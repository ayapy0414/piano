import SwiftUI

/// 曲をおぼえる(親向けの打ち込み画面)。電子ピアノで弾くと、選んだ長さで音が入る
struct RecordView: View {
    @Binding var route: Route
    @Environment(SongStore.self) private var store
    @Environment(InputHub.self) private var hub
    @Environment(AppServices.self) private var services

    @State private var title = "あたらしい きょく"
    @State private var tempo = 80.0
    @State private var duration: NoteDuration = .quarter
    @State private var notes: [NoteEvent] = []
    @State private var isPlaying = false
    @State private var playTask: Task<Void, Never>?
    @State private var showKeyboard = false
    @State private var savedMessage = ""

    var body: some View {
        ZStack {
            Color(hex: 0xF4F1F8).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    settings
                    durationPicker

                    StaffView(notes: notes, currentIndex: nil)
                        .frame(height: 220)

                    Text(notes.isEmpty
                         ? "でんしピアノで おとを ひくと、えらんだ ながさで はいります"
                         : "\(notes.count)こ の おと")
                        .font(.kids(16))
                        .foregroundStyle(Color.ink.opacity(0.6))

                    editButtons

                    if showKeyboard {
                        TestKeyboard()
                            .frame(maxWidth: .infinity)
                    }

                    songList
                }
                .padding(24)
            }
        }
        .onAppear {
            hub.refreshMIDI()
            showKeyboard = hub.midiSourceCount == 0
            hub.onNoteOn = { note in add(note) }
        }
        .onDisappear {
            hub.onNoteOn = nil
            playTask?.cancel()
        }
    }

    // MARK: - 部品

    private var header: some View {
        HStack {
            RoundIconButton(systemName: "chevron.left") { route = .menu }
            Text("きょくを おぼえる(おうちのひと)")
                .font(.kids(26))
                .foregroundStyle(Color.ink)
            Spacer()
            Text(hub.midiSourceCount > 0 ? "MIDI つながっています" : "MIDI みつかりません")
                .font(.kids(14))
                .foregroundStyle(hub.midiSourceCount > 0 ? Color.green : Color.orange)
            RoundIconButton(systemName: "arrow.clockwise") { hub.refreshMIDI() }
            RoundIconButton(systemName: showKeyboard ? "pianokeys.inverse" : "pianokeys") {
                showKeyboard.toggle()
            }
        }
    }

    private var settings: some View {
        HStack(spacing: 20) {
            TextField("きょくの なまえ", text: $title)
                .font(.kids(22))
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            Stepper(value: $tempo, in: 40...160, step: 4) {
                Text("テンポ \(Int(tempo))")
                    .font(.kids(18))
                    .foregroundStyle(Color.ink)
            }
            .frame(maxWidth: 260)
        }
    }

    private var durationPicker: some View {
        HStack(spacing: 12) {
            Text("ながさ")
                .font(.kids(18))
                .foregroundStyle(Color.ink)
            ForEach(NoteDuration.allCases) { d in
                Button {
                    duration = d
                } label: {
                    Text(d.label)
                        .font(.kids(22))
                        .foregroundStyle(Color.ink)
                        .frame(width: 90, height: 56)
                        .background(RoundedRectangle(cornerRadius: 14)
                            .fill(duration == d ? Color.pastelYellow : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(duration == d ? Color.pastelPink : Color.ink.opacity(0.2), lineWidth: 3))
                }
                .buttonStyle(SquishyButtonStyle())
            }
            Button {
                notes.append(NoteEvent(pitch: -1, duration: duration, finger: nil))
            } label: {
                Text("やすみ")
                    .font(.kids(18))
                    .foregroundStyle(Color.ink.opacity(0.4))
                    .frame(width: 90, height: 56)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            }
            .disabled(true)   // 休符はステップ2で対応
        }
    }

    private var editButtons: some View {
        HStack(spacing: 14) {
            actionButton("1つ けす", systemName: "delete.left", color: .pastelLavender, disabled: notes.isEmpty) {
                _ = notes.popLast()
            }
            actionButton(isPlaying ? "とめる" : "ためしに きく", systemName: isPlaying ? "stop.fill" : "play.fill",
                         color: .pastelMint, disabled: notes.isEmpty) {
                isPlaying ? stopPreview() : playPreview()
            }
            actionButton("ぜんぶ けす", systemName: "trash", color: Color(hex: 0xFFD0D0), disabled: notes.isEmpty) {
                notes.removeAll()
            }
            Spacer()
            if !savedMessage.isEmpty {
                Text(savedMessage)
                    .font(.kids(16))
                    .foregroundStyle(Color.green)
            }
            actionButton("ほぞんする", systemName: "square.and.arrow.down", color: .pastelYellow,
                         disabled: notes.isEmpty || title.trimmingCharacters(in: .whitespaces).isEmpty) {
                save()
            }
        }
    }

    private var songList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("おぼえている きょく")
                .font(.kids(20))
                .foregroundStyle(Color.ink)
            ForEach(store.songs) { song in
                HStack {
                    Text(song.title)
                        .font(.kids(18))
                        .foregroundStyle(Color.ink)
                    Text("\(song.right.count)こ の おと・テンポ \(Int(song.tempo))")
                        .font(.kids(13))
                        .foregroundStyle(Color.ink.opacity(0.5))
                    Spacer()
                    Button {
                        store.delete(song)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(Color.red.opacity(0.7))
                            .padding(10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            }
        }
    }

    private func actionButton(_ title: String, systemName: String, color: Color, disabled: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemName)
                .font(.kids(18))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Capsule().fill(color))
        }
        .buttonStyle(SquishyButtonStyle())
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
    }

    // MARK: - 動き

    private func add(_ pitch: Int) {
        guard !isPlaying else { return }
        savedMessage = ""
        notes.append(NoteEvent(pitch: pitch, duration: duration, finger: Pitch.rightHandFinger(pitch)))
    }

    private func playPreview() {
        isPlaying = true
        let secondsPerBeat = 60.0 / tempo
        let toPlay = notes
        playTask = Task {
            for note in toPlay {
                if Task.isCancelled { break }
                let length = note.duration.beats * secondsPerBeat
                services.audio.playNote(note.pitch, seconds: length * 0.9)
                try? await Task.sleep(for: .seconds(length))
            }
            isPlaying = false
        }
    }

    private func stopPreview() {
        playTask?.cancel()
        isPlaying = false
    }

    private func save() {
        let name = title.trimmingCharacters(in: .whitespaces)
        store.add(Song(title: name, tempo: tempo, right: notes))
        savedMessage = "「\(name)」を おぼえたよ!"
        notes.removeAll()
        title = "あたらしい きょく"
    }
}

/// おうちのひとだけが通れる確認
struct ParentGateView: View {
    let onPass: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var a = Int.random(in: 3...6)
    @State private var b = Int.random(in: 2...5)
    @State private var choices: [Int] = []
    @State private var failed = false

    var body: some View {
        VStack(spacing: 28) {
            Text("おうちのひとへ")
                .font(.kids(28))
                .foregroundStyle(Color.ink)
            Text("\(a) + \(b) は?")
                .font(.kids(48))
                .foregroundStyle(Color.ink)
            HStack(spacing: 20) {
                ForEach(choices, id: \.self) { n in
                    Button {
                        if n == a + b {
                            onPass()
                        } else {
                            failed = true
                            dismiss()
                        }
                    } label: {
                        Text("\(n)")
                            .font(.kids(36))
                            .foregroundStyle(Color.ink)
                            .frame(width: 100, height: 100)
                            .background(RoundedRectangle(cornerRadius: 22).fill(Color.pastelMint))
                    }
                    .buttonStyle(SquishyButtonStyle())
                }
            }
            Button("やめる") { dismiss() }
                .font(.kids(20))
        }
        .padding(40)
        .onAppear {
            let answer = a + b
            choices = [answer, answer + 2, answer - 1].shuffled()
        }
    }
}
