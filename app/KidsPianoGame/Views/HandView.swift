import SwiftUI

/// 右手のイラスト(仮)。指の上に妖精が乗り、ビートに合わせて跳ねる
struct HandView: View {
    var fairy: FairyID = .kira
    /// 妖精がいる指(1〜5)。nil なら手の横で待つ
    var fairyFinger: Int?
    /// 光らせる指
    var glowingFinger: Int?
    /// 今が何拍目か(ビートが止まっていれば nil)
    var beatPosition: () -> Double?
    var sparkleTrigger = 0

    // 親指から小指までの指の高さ(手の幅に対する割合)
    private let fingerHeights: [CGFloat] = [0.42, 0.62, 0.68, 0.62, 0.5]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let fingerW = w * 0.13
            let palmTop = h * 0.55

            ZStack(alignment: .topLeading) {
                // 手のひら
                RoundedRectangle(cornerRadius: w * 0.08)
                    .fill(Color.skin)
                    .overlay(RoundedRectangle(cornerRadius: w * 0.08).stroke(Color.ink.opacity(0.4), lineWidth: 3))
                    .frame(width: w * 0.82, height: h - palmTop)
                    .position(x: w * 0.55, y: palmTop + (h - palmTop) / 2)

                // 指
                ForEach(1...5, id: \.self) { f in
                    let fh = h * fingerHeights[f - 1]
                    let glowing = glowingFinger == f
                    RoundedRectangle(cornerRadius: fingerW / 2)
                        .fill(glowing ? Color.pastelYellow : Color.skin)
                        .overlay(RoundedRectangle(cornerRadius: fingerW / 2)
                            .stroke(glowing ? Color.pastelPink : Color.ink.opacity(0.4), lineWidth: glowing ? 5 : 3))
                        .shadow(color: glowing ? Color.pastelYellow : .clear, radius: 16)
                        .overlay(alignment: .top) {
                            Text("\(f)")
                                .font(.kids(22))
                                .foregroundStyle(glowing ? Color.pastelPink : Color.ink.opacity(0.55))
                                .padding(.top, 10)
                        }
                        .frame(width: fingerW, height: fh)
                        .position(x: fingerX(f, w), y: fingerTop(f, h) + fh / 2)
                }

                // 妖精
                TimelineView(.animation) { timeline in
                    let bounce = bounceAmount(time: timeline.date.timeIntervalSinceReferenceDate)
                    let f = fairyFinger ?? 0
                    let fx = f > 0 ? fingerX(f, w) : w * 0.04
                    let fy = f > 0 ? fingerTop(f, h) - 46 : h * 0.4
                    ZStack {
                        SparkleBurst()
                            .id(sparkleTrigger)
                        FairyView(fairy: fairy, size: 96)
                    }
                    .position(x: fx, y: fy - bounce)
                    .animation(.spring(response: 0.35, dampingFraction: 0.55), value: fairyFinger)
                }
            }
        }
    }

    private func fingerX(_ f: Int, _ w: CGFloat) -> CGFloat {
        w * (0.16 + 0.17 * CGFloat(f - 1))
    }

    private func fingerTop(_ f: Int, _ h: CGFloat) -> CGFloat {
        h - h * 0.12 - h * fingerHeights[f - 1]
    }

    /// ビートの頭で跳ねる。ビートがなければゆっくり揺れる
    private func bounceAmount(time: TimeInterval) -> CGFloat {
        if let beat = beatPosition(), beat >= 0 {
            let phase = beat - beat.rounded(.down)
            return CGFloat(max(0, 1 - phase * 2.2)) * 16
        }
        return CGFloat(abs(sin(time * 2))) * 6
    }
}
