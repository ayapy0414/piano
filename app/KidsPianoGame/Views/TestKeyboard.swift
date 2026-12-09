import SwiftUI

/// テスト用の画面の鍵盤(ド〜上のド)。電子ピアノがないときやシミュレーターでの確認用
struct TestKeyboard: View {
    @Environment(InputHub.self) private var hub
    private let keys = [60, 62, 64, 65, 67, 69, 71, 72]

    var body: some View {
        VStack(spacing: 4) {
            Text("テストよう けんばん(でんしピアノが ないとき)")
                .font(.kids(12))
                .foregroundStyle(Color.ink.opacity(0.5))
            HStack(spacing: 4) {
                ForEach(keys, id: \.self) { key in
                    Button {
                        hub.screenKey(key)
                    } label: {
                        VStack {
                            Spacer()
                            Text(Pitch.name(key))
                                .font(.kids(16))
                                .foregroundStyle(Color.ink)
                                .padding(.bottom, 8)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 80)
                        .background(RoundedRectangle(cornerRadius: 8)
                            .fill(hub.pressed.contains(key) ? Color.pastelYellow : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.ink.opacity(0.3), lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: 560)
    }
}
