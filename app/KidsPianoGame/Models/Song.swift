import Foundation

/// 音の長さ
enum NoteDuration: String, Codable, CaseIterable, Identifiable {
    case eighth, quarter, half, whole

    var id: String { rawValue }

    /// 4分音符 = 1拍
    var beats: Double {
        switch self {
        case .eighth: return 0.5
        case .quarter: return 1
        case .half: return 2
        case .whole: return 4
        }
    }

    var label: String {
        switch self {
        case .eighth: return "8ぶ"
        case .quarter: return "4ぶ"
        case .half: return "2ぶ"
        case .whole: return "ぜん"
        }
    }

    /// 白抜きの玉(2分音符、全音符)
    var isHollow: Bool { self == .half || self == .whole }
    var hasStem: Bool { self != .whole }
}

/// 1つの音
struct NoteEvent: Codable, Hashable, Identifiable {
    var id = UUID()
    /// MIDIノート番号(真ん中のド = 60)
    var pitch: Int
    var duration: NoteDuration
    /// 指番号(1〜5)。わからない音は nil
    var finger: Int?
}

/// 1曲。ステップ1では右手パートだけ
struct Song: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String
    /// テンポ(1分あたりの拍の数)
    var tempo: Double = 80
    var right: [NoteEvent]
}

/// 音の高さの計算
enum Pitch {
    static let names = ["ド", "ド♯", "レ", "レ♯", "ミ", "ファ", "ファ♯", "ソ", "ソ♯", "ラ", "ラ♯", "シ"]

    static func pitchClass(_ p: Int) -> Int { ((p % 12) + 12) % 12 }

    static func name(_ p: Int) -> String { names[pitchClass(p)] }

    static func isBlack(_ p: Int) -> Bool { [1, 3, 6, 8, 10].contains(pitchClass(p)) }

    /// 白鍵の通し番号(ド=0, レ=1 … 次のオクターブのド=7)。黒鍵はすぐ下の白鍵と同じ
    static func diatonic(_ p: Int) -> Int {
        let map = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
        let octave = Int((Double(p) / 12.0).rounded(.down))
        return octave * 7 + map[pitchClass(p)]
    }

    /// 右手・ドの位置での指番号(ド=1, レ=2, ミ=3, ファ=4, ソ=5)
    static func rightHandFinger(_ p: Int, thumb: Int = 60) -> Int? {
        guard !isBlack(p) else { return nil }
        let d = diatonic(p) - diatonic(thumb)
        return (0...4).contains(d) ? d + 1 : nil
    }
}

/// 最初から入っている曲。メロディーだけ(歌詞は入れない)
enum SampleSongs {
    private static func n(_ p: Int, _ d: NoteDuration = .quarter) -> NoteEvent {
        NoteEvent(pitch: p, duration: d, finger: Pitch.rightHandFinger(p))
    }

    private static let C = 60, D = 62, E = 64, F = 65, G = 67

    static var all: [Song] {
        [
            Song(title: "ドレミファソ", tempo: 72, right: [
                n(C), n(D), n(E), n(F), n(G, .half), n(G, .half),
                n(F), n(E), n(D), n(C), n(C, .whole),
            ]),
            Song(title: "メリーさんのひつじ", tempo: 80, right: [
                n(E), n(D), n(C), n(D), n(E), n(E), n(E, .half),
                n(D), n(D), n(D, .half), n(E), n(G), n(G, .half),
                n(E), n(D), n(C), n(D), n(E), n(E), n(E), n(E),
                n(D), n(D), n(E), n(D), n(C, .whole),
            ]),
            Song(title: "ちょうちょう", tempo: 84, right: [
                n(G), n(E), n(E, .half), n(F), n(D), n(D, .half),
                n(C), n(D), n(E), n(F), n(G), n(G), n(G, .half),
                n(G), n(E), n(E), n(E), n(F), n(D), n(D), n(D),
                n(C), n(E), n(G), n(G), n(E), n(E), n(E, .half),
            ]),
        ]
    }
}
