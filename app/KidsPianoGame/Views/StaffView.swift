import SwiftUI

/// 五線譜(ト音記号・1段)。音符を横に並べ、今弾く音を光らせる
struct StaffView: View {
    let notes: [NoteEvent]
    var currentIndex: Int?
    /// 止まったときのヒント:今の音符をぴょこぴょこ跳ねさせる
    var bounceCurrent = false
    var showFingers = true
    var showNames = true

    static let lineSpacing: CGFloat = 18
    static let noteSpacing: CGFloat = 64
    static let leftMargin: CGFloat = 70

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        TimelineView(.animation) { timeline in
                            Canvas { context, size in
                                draw(in: &context, size: size,
                                     time: timeline.date.timeIntervalSinceReferenceDate)
                            }
                        }
                        // スクロール位置の目印
                        HStack(spacing: 0) {
                            ForEach(notes.indices, id: \.self) { i in
                                Color.clear
                                    .frame(width: Self.noteSpacing, height: 1)
                                    .id(i)
                            }
                        }
                        .padding(.leading, Self.leftMargin - Self.noteSpacing / 2)
                    }
                    .frame(width: max(geo.size.width, contentWidth), height: geo.size.height)
                }
                .onChange(of: currentIndex) { _, newValue in
                    guard let i = newValue else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo(i, anchor: UnitPoint(x: 0.3, y: 0.5))
                    }
                }
                .onChange(of: notes.count) { _, count in
                    guard count > 0 else { return }
                    withAnimation { proxy.scrollTo(count - 1, anchor: .trailing) }
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 24).fill(Color.paper))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.ink.opacity(0.15), lineWidth: 2))
    }

    private var contentWidth: CGFloat {
        Self.leftMargin + CGFloat(notes.count) * Self.noteSpacing + 40
    }

    private func x(for i: Int) -> CGFloat {
        Self.leftMargin + CGFloat(i) * Self.noteSpacing
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let ls = Self.lineSpacing
        let top = size.height / 2 - ls * 2
        let bottomLine = top + ls * 4
        let ink = Color.ink

        // 五線
        for k in 0..<5 {
            var line = Path()
            let y = top + CGFloat(k) * ls
            line.move(to: CGPoint(x: 16, y: y))
            line.addLine(to: CGPoint(x: size.width - 16, y: y))
            context.stroke(line, with: .color(ink.opacity(0.7)), lineWidth: 1.5)
        }
        // 左はし(ト音記号の代わりの仮の印)
        context.draw(Text("みぎて").font(.kids(13)).foregroundStyle(ink.opacity(0.6)),
                     at: CGPoint(x: 38, y: top - 14))

        var beats = 0.0
        for (i, note) in notes.enumerated() {
            let cx = x(for: i)
            let step = Pitch.diatonic(note.pitch) - Pitch.diatonic(64)   // ミ(下の線)からの段数
            var cy = bottomLine - CGFloat(step) * ls / 2
            let isCurrent = i == currentIndex
            let isDone = currentIndex.map { i < $0 } ?? false

            if isCurrent && bounceCurrent {
                cy -= abs(sin(time * 7)) * 8
            }

            // 今の音の光
            if isCurrent {
                let glow = Path(ellipseIn: CGRect(x: cx - 26, y: cy - 26, width: 52, height: 52))
                context.fill(glow, with: .color(Color.pastelYellow.opacity(0.45)))
            }

            // 加線(真ん中のドなど)
            if step <= -2 {
                for s in stride(from: -2, through: step, by: -2) {
                    let y = bottomLine - CGFloat(s) * ls / 2
                    var ledger = Path()
                    ledger.move(to: CGPoint(x: cx - ls, y: y))
                    ledger.addLine(to: CGPoint(x: cx + ls, y: y))
                    context.stroke(ledger, with: .color(ink.opacity(0.7)), lineWidth: 1.5)
                }
            }
            if step >= 10 {
                for s in stride(from: 10, through: step, by: 2) {
                    let y = bottomLine - CGFloat(s) * ls / 2
                    var ledger = Path()
                    ledger.move(to: CGPoint(x: cx - ls, y: y))
                    ledger.addLine(to: CGPoint(x: cx + ls, y: y))
                    context.stroke(ledger, with: .color(ink.opacity(0.7)), lineWidth: 1.5)
                }
            }

            let color: Color = isCurrent ? Color.pastelPink : (isDone ? ink.opacity(0.35) : ink)

            // 玉
            let hw = ls * 0.66, hh = ls * 0.48
            let head = Path(ellipseIn: CGRect(x: cx - hw, y: cy - hh, width: hw * 2, height: hh * 2))
                .applying(CGAffineTransform(translationX: cx, y: cy)
                    .rotated(by: -0.35)
                    .translatedBy(x: -cx, y: -cy))
            if note.duration.isHollow {
                context.stroke(head, with: .color(color), lineWidth: 2.6)
            } else {
                context.fill(head, with: .color(color))
            }

            // ぼう
            if note.duration.hasStem {
                var stem = Path()
                if step < 4 {
                    stem.move(to: CGPoint(x: cx + hw - 1.5, y: cy))
                    stem.addLine(to: CGPoint(x: cx + hw - 1.5, y: cy - ls * 3.3))
                } else {
                    stem.move(to: CGPoint(x: cx - hw + 1.5, y: cy))
                    stem.addLine(to: CGPoint(x: cx - hw + 1.5, y: cy + ls * 3.3))
                }
                context.stroke(stem, with: .color(color), lineWidth: 2)
            }
            if note.duration == .eighth {
                context.draw(Text("♪").font(.system(size: 12)).foregroundStyle(color),
                             at: CGPoint(x: cx + hw + 6, y: cy - ls * 2.6))
            }

            // ♯
            if Pitch.isBlack(note.pitch) {
                context.draw(Text("♯").font(.system(size: 18, weight: .bold)).foregroundStyle(color),
                             at: CGPoint(x: cx - hw - 10, y: cy))
            }

            // 指番号(上)と音名(下)
            if showFingers, let f = note.finger {
                context.draw(Text("\(f)").font(.kids(18)).foregroundStyle(isCurrent ? Color.pastelPink : ink.opacity(0.6)),
                             at: CGPoint(x: cx, y: top - 26))
            }
            if showNames {
                context.draw(Text(Pitch.name(note.pitch)).font(.kids(15)).foregroundStyle(isCurrent ? Color.pastelPink : ink.opacity(0.55)),
                             at: CGPoint(x: cx, y: bottomLine + ls * 2.4))
            }

            // 小節線(4拍ごと)
            beats += note.duration.beats
            if beats >= 4, i < notes.count - 1 {
                beats -= 4
                var bar = Path()
                let bx = cx + Self.noteSpacing / 2
                bar.move(to: CGPoint(x: bx, y: top))
                bar.addLine(to: CGPoint(x: bx, y: bottomLine))
                context.stroke(bar, with: .color(ink.opacity(0.5)), lineWidth: 1.5)
            }
        }
    }
}
