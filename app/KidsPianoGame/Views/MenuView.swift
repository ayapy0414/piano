import SwiftUI
import UIKit

/// メニュー画面(妖精の家)。ピアノ=ひく、クローゼット=おしゃれする、カセット=おぼえる
struct MenuView: View {
    @Binding var route: Route
    @Environment(AppServices.self) private var services
    @State private var showGate = false
    @State private var pianoOpen = false
    @State private var closetOpen = false
    @State private var reelAngle = 0.0
    @State private var idleTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                FairyHouseBackground()

                HStack(alignment: .bottom, spacing: w * 0.06) {
                    menuObject(title: "おしゃれする", width: w * 0.2, height: h * 0.42) {
                        ClosetDrawing(open: closetOpen)
                    } action: {
                        withAnimation(.spring) { closetOpen = true }
                        go(.closet, after: 0.45)
                    }

                    menuObject(title: "ひく", width: w * 0.3, height: h * 0.4) {
                        PianoDrawing(open: pianoOpen)
                    } action: {
                        withAnimation(.spring) { pianoOpen = true }
                        services.audio.playNote(72, seconds: 0.5)
                        go(.songs, after: 0.45)
                    }

                    menuObject(title: "おぼえる", width: w * 0.15, height: h * 0.2) {
                        CassetteDrawing(reelAngle: reelAngle)
                    } action: {
                        withAnimation(.linear(duration: 0.6)) { reelAngle += 360 }
                        showGate = true
                    }
                }
                .padding(.bottom, h * 0.08)
                .frame(maxHeight: .infinity, alignment: .bottom)

                // 部屋の中の妖精
                FloatingFairy(fairy: .kira, size: 100)
                    .position(x: w * 0.5, y: h * 0.33)
                FloatingFairy(fairy: .moko, size: 90, phase: 1.3)
                    .position(x: w * 0.2, y: h * 0.36)
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showGate) {
            ParentGateView {
                showGate = false
                route = .record
            }
        }
        .onAppear { startIdleCall() }
        .onDisappear { idleTask?.cancel() }
    }

    private func go(_ next: Route, after seconds: Double) {
        idleTask?.cancel()
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            route = next
        }
    }

    /// しばらく何も押さないと、妖精が「ひこうよ〜」と呼ぶ
    private func startIdleCall() {
        idleTask?.cancel()
        idleTask = Task {
            try? await Task.sleep(for: .seconds(15))
            guard !Task.isCancelled else { return }
            await services.voice.say("ピアノ、ひこうよ〜")
        }
    }

    private func menuObject<Content: View>(title: String, width: CGFloat, height: CGFloat,
                                           @ViewBuilder content: () -> Content,
                                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                content()
                    .frame(width: width, height: height)
                Text(title)
                    .font(.kids(30))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.paper.opacity(0.9)))
            }
        }
        .buttonStyle(SquishyButtonStyle())
    }
}

/// ふわふわ浮いている妖精
struct FloatingFairy: View {
    let fairy: FairyID
    var size: CGFloat = 90
    var phase: Double = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate + phase
            FairyView(fairy: fairy, size: size)
                .offset(x: CGFloat(sin(t * 0.7)) * 14, y: CGFloat(sin(t * 1.6)) * 8)
                .rotationEffect(.degrees(sin(t * 1.1) * 5))
        }
    }
}

/// 妖精の家の背景。アセットに "menu_bg" があればその画像を使う
struct FairyHouseBackground: View {
    var body: some View {
        if let image = UIImage(named: "menu_bg") {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    LinearGradient(colors: [Color.roomWall, Color.roomWallDark], startPoint: .top, endPoint: .bottom)
                    // 床
                    Ellipse()
                        .fill(Color.roomFloor)
                        .frame(width: w * 1.4, height: h * 0.5)
                        .position(x: w / 2, y: h * 1.02)
                    // 丸窓
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0xBFE6FF), Color(hex: 0xFFF3C4)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().stroke(Color.roomWood, lineWidth: 12))
                        .overlay(Rectangle().fill(Color.roomWood).frame(width: 8))
                        .overlay(Rectangle().fill(Color.roomWood).frame(height: 8))
                        .frame(width: h * 0.26)
                        .position(x: w * 0.8, y: h * 0.2)
                    // つる草と豆電球
                    ForEach(0..<9, id: \.self) { i in
                        Circle()
                            .fill([Color.pastelYellow, Color.pastelPink, Color.pastelMint][i % 3])
                            .frame(width: 16)
                            .shadow(color: .white, radius: 6)
                            .position(x: w * (0.08 + 0.1 * CGFloat(i)), y: h * 0.07 + CGFloat(i % 2) * 14)
                    }
                    // 音符の飾り
                    Image(systemName: "music.note")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.pastelPink.opacity(0.6))
                        .position(x: w * 0.12, y: h * 0.25)
                    Image(systemName: "music.quarternote.3")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.pastelLavender)
                        .position(x: w * 0.62, y: h * 0.18)
                    // きのこ
                    Mushroom()
                        .frame(width: 60, height: 60)
                        .position(x: w * 0.06, y: h * 0.86)
                    Mushroom()
                        .frame(width: 44, height: 44)
                        .position(x: w * 0.95, y: h * 0.88)
                }
            }
        }
    }
}

struct Mushroom: View {
    var body: some View {
        GeometryReader { g in
            let s = g.size.width
            ZStack {
                RoundedRectangle(cornerRadius: s * 0.1)
                    .fill(Color.paper)
                    .frame(width: s * 0.3, height: s * 0.45)
                    .offset(y: s * 0.2)
                Ellipse()
                    .fill(Color(hex: 0xF26B7A))
                    .frame(width: s, height: s * 0.6)
                    .offset(y: -s * 0.05)
                Circle().fill(Color.white).frame(width: s * 0.14).offset(x: -s * 0.2, y: -s * 0.1)
                Circle().fill(Color.white).frame(width: s * 0.1).offset(x: s * 0.18, y: -s * 0.15)
            }
            .frame(width: s, height: s)
        }
    }
}

// MARK: - 部屋の中の物(仮の絵)

struct PianoDrawing: View {
    var open: Bool

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.pastelPink)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.ink.opacity(0.5), lineWidth: 4))
                // 譜面台の楽譜
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.paper)
                    .frame(width: w * 0.36, height: h * 0.22)
                    .overlay(Image(systemName: "music.note.list").foregroundStyle(Color.ink.opacity(0.5)))
                    .offset(y: h * 0.1)
                // 鍵盤
                HStack(spacing: 2) {
                    ForEach(0..<10, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3).fill(Color.white)
                    }
                }
                .padding(6)
                .frame(height: h * 0.2)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.ink.opacity(0.6)))
                .padding(.horizontal, w * 0.06)
                .offset(y: h * 0.42)
                // ふた
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(hex: 0xF27AA6))
                    .frame(width: w * 0.92, height: h * 0.08)
                    .rotationEffect(.degrees(open ? -12 : 0), anchor: .leading)
                    .offset(y: h * 0.38)
                // 脚
                HStack {
                    Capsule().fill(Color.roomWood).frame(width: 14, height: h * 0.2)
                    Spacer()
                    Capsule().fill(Color.roomWood).frame(width: 14, height: h * 0.2)
                }
                .padding(.horizontal, w * 0.1)
                .offset(y: h * 0.86)
                Image(systemName: "sparkles")
                    .font(.system(size: 30))
                    .foregroundStyle(Color.pastelYellow)
                    .offset(x: w * 0.38, y: -12)
            }
        }
    }
}

struct ClosetDrawing: View {
    var open: Bool

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.pastelLavender)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.ink.opacity(0.5), lineWidth: 4))
                // 中のドレス
                HStack(spacing: 6) {
                    ForEach([Color.pastelPink, Color.pastelMint, Color.pastelYellow], id: \.self) { c in
                        EarTriangle().fill(c).frame(width: w * 0.18, height: h * 0.3)
                    }
                }
                .offset(y: -h * 0.05)
                // 扉
                HStack(spacing: 4) {
                    door
                        .rotation3DEffect(.degrees(open ? 70 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading)
                    door
                        .rotation3DEffect(.degrees(open ? -70 : 0), axis: (x: 0, y: 1, z: 0), anchor: .trailing)
                }
                .padding(10)
                Image(systemName: "heart.fill")
                    .foregroundStyle(Color.pastelPink)
                    .font(.system(size: 26))
                    .offset(y: -h * 0.44)
            }
        }
    }

    private var door: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(Color(hex: 0xDCCBF2))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.ink.opacity(0.3), lineWidth: 2))
            .overlay(alignment: .center) {
                Image(systemName: "heart.circle.fill")
                    .foregroundStyle(Color.pastelPink)
            }
    }
}

struct CassetteDrawing: View {
    var reelAngle: Double

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.pastelMint)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.ink.opacity(0.5), lineWidth: 4))
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.paper)
                    .frame(width: w * 0.8, height: h * 0.5)
                HStack(spacing: w * 0.2) {
                    reel(w * 0.2)
                    reel(w * 0.2)
                }
                Image(systemName: "star.fill")
                    .foregroundStyle(Color.pastelYellow)
                    .offset(x: w * 0.36, y: -h * 0.32)
            }
        }
    }

    private func reel(_ s: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.ink.opacity(0.75))
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(Color.paper)
                    .frame(width: s * 0.12, height: s * 0.4)
                    .offset(y: -s * 0.2)
                    .rotationEffect(.degrees(Double(i) * 120))
            }
        }
        .frame(width: s, height: s)
        .rotationEffect(.degrees(reelAngle))
    }
}
