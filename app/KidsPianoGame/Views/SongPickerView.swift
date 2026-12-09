import SwiftUI

/// 曲を選ぶ画面
struct SongPickerView: View {
    @Binding var route: Route
    @Environment(SongStore.self) private var store

    private let colors: [Color] = [.pastelPink, .pastelMint, .pastelLavender, .pastelYellow, .pastelGreen]

    var body: some View {
        ZStack {
            FairyHouseBackground().ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    RoundIconButton(systemName: "house.fill") { route = .menu }
                    Spacer()
                    Text("どの きょくを ひく?")
                        .font(.kids(36))
                        .foregroundStyle(Color.ink)
                    Spacer()
                    Color.clear.frame(width: 60, height: 60)
                }
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 20)], spacing: 20) {
                        ForEach(Array(store.songs.enumerated()), id: \.element.id) { i, song in
                            Button {
                                route = .practice(song)
                            } label: {
                                VStack(spacing: 12) {
                                    Image(systemName: "music.note")
                                        .font(.system(size: 48))
                                        .foregroundStyle(Color.ink.opacity(0.7))
                                    Text(song.title)
                                        .font(.kids(24))
                                        .foregroundStyle(Color.ink)
                                        .multilineTextAlignment(.center)
                                    Text("\(song.right.count)こ の おと")
                                        .font(.kids(14))
                                        .foregroundStyle(Color.ink.opacity(0.55))
                                }
                                .frame(maxWidth: .infinity, minHeight: 170)
                                .background(RoundedRectangle(cornerRadius: 28).fill(colors[i % colors.count]))
                                .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.ink.opacity(0.25), lineWidth: 3))
                            }
                            .buttonStyle(SquishyButtonStyle())
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
            .padding(24)
        }
    }
}

/// クローゼット(ステップ3で作る。今は仮の画面)
struct ClosetView: View {
    @Binding var route: Route

    var body: some View {
        ZStack {
            FairyHouseBackground().ignoresSafeArea()
            VStack(spacing: 30) {
                HStack {
                    RoundIconButton(systemName: "house.fill") { route = .menu }
                    Spacer()
                }
                Spacer()
                HStack(spacing: 60) {
                    FloatingFairy(fairy: .kira, size: 160)
                    FloatingFairy(fairy: .moko, size: 150, phase: 1)
                }
                SpeechBubble(text: "クローゼットは じゅんびちゅう だよ\nもうすぐ おしゃれ できるよ!")
                Spacer()
            }
            .padding(24)
        }
    }
}
