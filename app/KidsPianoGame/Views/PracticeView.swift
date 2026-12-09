import SwiftUI

/// 練習画面。上に五線譜、下に右手と妖精
struct PracticeView: View {
    let song: Song
    @Binding var route: Route
    @Environment(AppServices.self) private var services
    @Environment(InputHub.self) private var hub
    @State private var session: PracticeSession?
    @State private var showKeyboard = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.roomWall, Color(hex: 0xFCEFF4)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            if let session {
                content(session)
            }
        }
        .onAppear(perform: setUp)
        .onDisappear {
            hub.onNoteOn = nil
            session?.stop()
        }
    }

    private func setUp() {
        hub.refreshMIDI()
        showKeyboard = hub.midiSourceCount == 0
        let s = PracticeSession(song: song, audio: services.audio, voice: services.voice)
        session = s
        hub.onNoteOn = { [weak s] note in s?.handle(note) }
        s.start()
    }

    @ViewBuilder
    private func content(_ s: PracticeSession) -> some View {
        VStack(spacing: 16) {
            // 上のバー
            HStack {
                RoundIconButton(systemName: "house.fill") { route = .menu }
                Spacer()
                Text(s.phase == .handSetup ? "ゆびの たいそう" : song.title)
                    .font(.kids(30))
                    .foregroundStyle(Color.ink)
                Spacer()
                RoundIconButton(systemName: showKeyboard ? "pianokeys.inverse" : "pianokeys") {
                    showKeyboard.toggle()
                }
            }

            // 五線譜
            StaffView(notes: s.phase == .handSetup ? s.setupNotes : song.right,
                      currentIndex: s.phase == .handSetup ? min(s.setupStep, 4) : (s.phase == .playing ? s.index : nil),
                      bounceCurrent: s.hintLevel >= 1)
                .frame(height: 220)

            // 手と妖精
            ZStack(alignment: .topTrailing) {
                HandView(fairy: .kira,
                         fairyFinger: s.fairyFinger,
                         glowingFinger: s.glowingFinger,
                         beatPosition: { services.audio.beatPosition() },
                         sparkleTrigger: s.sparkleCount)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                    .modifier(Shake(trigger: s.wrongCount))

                if !s.message.isEmpty {
                    SpeechBubble(text: s.message)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring, value: s.message)

            if showKeyboard {
                TestKeyboard()
            }
        }
        .padding(24)
        .overlay { overlays(s) }
    }

    @ViewBuilder
    private func overlays(_ s: PracticeSession) -> some View {
        // 声を聞いているところ
        if s.listening {
            VStack(spacing: 8) {
                Image(systemName: "ear.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(Color.pastelPink)
                Capsule()
                    .fill(Color.pastelYellow)
                    .frame(width: 30 + CGFloat(min(s.micLevel * 1500, 220)), height: 14)
                    .animation(.easeOut(duration: 0.1), value: s.micLevel)
                Text("きいてるよ")
                    .font(.kids(22))
                    .foregroundStyle(Color.ink)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 28).fill(Color.paper.opacity(0.95)))
        }

        // カウント
        if let n = s.countNumber {
            Text("\(n)")
                .font(.kids(160))
                .foregroundStyle(Color.pastelPink)
                .shadow(color: .white, radius: 10)
                .id(n)
                .transition(.scale.combined(with: .opacity))
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: n)
        }

        // ごほうび
        if s.phase == .finished {
            VStack(spacing: 24) {
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: "star.fill")
                            .font(.system(size: 70))
                            .foregroundStyle(i < s.stars ? Color.pastelYellow : Color.ink.opacity(0.15))
                    }
                }
                Text("じょうず〜!")
                    .font(.kids(48))
                    .foregroundStyle(Color.ink)
                HStack(spacing: 20) {
                    bigButton("もういっかい", color: .pastelPink) { s.restart() }
                    bigButton("ほかの きょく", color: .pastelMint) { route = .songs }
                    bigButton("おうちに かえる", color: .pastelLavender) { route = .menu }
                }
            }
            .padding(40)
            .background(RoundedRectangle(cornerRadius: 36).fill(Color.paper))
            .overlay(SparkleBurst().id(s.stars))
            .transition(.scale)
        }
    }

    private func bigButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.kids(24))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(Capsule().fill(color))
        }
        .buttonStyle(SquishyButtonStyle())
    }
}

/// 間違えたときに、少しだけぷるっと揺れる
struct Shake: ViewModifier {
    var trigger: Int
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .onChange(of: trigger) { _, _ in
                withAnimation(.spring(response: 0.15, dampingFraction: 0.2)) { offset = 8 }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(0.12)) { offset = 0 }
            }
    }
}
