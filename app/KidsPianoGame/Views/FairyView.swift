import SwiftUI
import UIKit

enum FairyID: String, CaseIterable {
    case kira, moko

    var name: String {
        switch self {
        case .kira: return "きらちゃん"
        case .moko: return "もこちゃん"
        }
    }

    var color: Color {
        switch self {
        case .kira: return .pastelYellow
        case .moko: return .pastelGreen
        }
    }

    var hairColor: Color {
        switch self {
        case .kira: return Color(hex: 0xE3923C)
        case .moko: return Color(hex: 0x6A4430)
        }
    }
}

/// 妖精。アセットカタログに妖精のID("kira" / "moko")と同じ名前の画像があればそれを使い、なければ仮の絵を描く
struct FairyView: View {
    let fairy: FairyID
    var size: CGFloat = 90

    var body: some View {
        if let image = UIImage(named: fairy.rawValue) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            placeholder
                .frame(width: size, height: size)
        }
    }

    private var placeholder: some View {
        let s = size
        return ZStack {
            // 羽
            Ellipse()
                .fill(Color.white.opacity(0.8))
                .overlay(Ellipse().stroke(fairy.color, lineWidth: 2))
                .frame(width: s * 0.42, height: s * 0.28)
                .rotationEffect(.degrees(-30))
                .offset(x: -s * 0.34, y: s * 0.18)
            Ellipse()
                .fill(Color.white.opacity(0.8))
                .overlay(Ellipse().stroke(fairy.color, lineWidth: 2))
                .frame(width: s * 0.42, height: s * 0.28)
                .rotationEffect(.degrees(30))
                .offset(x: s * 0.34, y: s * 0.18)
            // 体
            Capsule()
                .fill(fairy.color)
                .frame(width: s * 0.34, height: s * 0.36)
                .offset(y: s * 0.3)
            // 耳
            ears(s)
            // 髪
            Circle()
                .fill(fairy.hairColor)
                .frame(width: s * 0.66)
                .offset(y: -s * 0.06)
            // 顔
            Circle()
                .fill(Color.skin)
                .frame(width: s * 0.52)
                .offset(y: -s * 0.01)
            HStack(spacing: s * 0.13) {
                eye(s)
                eye(s)
            }
            .offset(y: s * 0.01)
            HStack(spacing: s * 0.26) {
                Circle().fill(Color.pastelPink.opacity(0.5)).frame(width: s * 0.08)
                Circle().fill(Color.pastelPink.opacity(0.5)).frame(width: s * 0.08)
            }
            .offset(y: s * 0.1)
            // 前髪
            Capsule()
                .fill(fairy.hairColor)
                .frame(width: s * 0.5, height: s * 0.16)
                .offset(y: -s * 0.2)
        }
    }

    private func eye(_ s: CGFloat) -> some View {
        ZStack {
            Capsule().fill(Color.ink).frame(width: s * 0.08, height: s * 0.12)
            Circle().fill(Color.white).frame(width: s * 0.03).offset(x: s * 0.012, y: -s * 0.025)
        }
    }

    @ViewBuilder
    private func ears(_ s: CGFloat) -> some View {
        switch fairy {
        case .kira:
            HStack(spacing: s * 0.22) {
                EarTriangle().fill(fairy.hairColor).frame(width: s * 0.2, height: s * 0.26)
                EarTriangle().fill(fairy.hairColor).frame(width: s * 0.2, height: s * 0.26)
            }
            .offset(y: -s * 0.36)
        case .moko:
            HStack(spacing: s * 0.3) {
                Circle().fill(Color(hex: 0xB07A50)).frame(width: s * 0.2)
                Circle().fill(Color(hex: 0xB07A50)).frame(width: s * 0.2)
            }
            .offset(y: -s * 0.33)
        }
    }
}

struct EarTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// 正解したときのキラキラ。id を変えるたびに1回はじける
struct SparkleBurst: View {
    var color: Color = .pastelYellow
    @State private var go = false

    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                let angle = Double(i) / 10 * 2 * .pi
                Image(systemName: i % 2 == 0 ? "sparkle" : "star.fill")
                    .font(.system(size: i % 2 == 0 ? 26 : 16))
                    .foregroundStyle(i % 3 == 0 ? Color.pastelPink : color)
                    .offset(x: go ? cos(angle) * 90 : 0, y: go ? sin(angle) * 90 : 0)
                    .scaleEffect(go ? 1 : 0.3)
                    .opacity(go ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) { go = true }
        }
    }
}
