import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    // 妖精の家(仮の配色)
    static let roomWall = Color(hex: 0xF6E3C8)
    static let roomWallDark = Color(hex: 0xE9CBA4)
    static let roomFloor = Color(hex: 0xC99A6E)
    static let roomWood = Color(hex: 0x9C6B45)
    static let ink = Color(hex: 0x5B3B3F)
    static let skin = Color(hex: 0xFFE9DC)

    static let pastelPink = Color(hex: 0xFF8FB8)
    static let pastelMint = Color(hex: 0x8EDBC4)
    static let pastelLavender = Color(hex: 0xC9B5E6)
    static let pastelYellow = Color(hex: 0xFFD54A)
    static let pastelGreen = Color(hex: 0x9BD66B)
    static let paper = Color(hex: 0xFFFBF5)
}

extension Font {
    /// 子ども向けの丸い太字
    static func kids(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }
}

/// 押すとぷにっと縮むボタン
struct SquishyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 丸い小さなボタン(戻るなど)
struct RoundIconButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Color.ink)
                .frame(width: 60, height: 60)
                .background(Circle().fill(Color.paper))
                .overlay(Circle().stroke(Color.ink.opacity(0.25), lineWidth: 2))
        }
        .buttonStyle(SquishyButtonStyle())
    }
}

/// 妖精のセリフの吹き出し
struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.kids(26))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color.paper))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.pastelPink, lineWidth: 3))
    }
}
