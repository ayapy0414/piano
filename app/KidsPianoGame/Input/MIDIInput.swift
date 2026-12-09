import CoreMIDI

/// 電子ピアノ(MIDI)からの入力。つながっている全部の機器を聞く
final class MIDIInput {
    private let client: MIDIClientRef
    private let port: MIDIPortRef

    nonisolated(unsafe) private static var currentPort: MIDIPortRef = 0

    /// sink: (押された=true / 離された=false, ノート番号)。MIDI用のスレッドから呼ばれる
    init(sink: @escaping @Sendable (Bool, Int) -> Void) {
        let created = Self.setUp(sink: sink)
        client = created.0
        port = created.1
    }

    static var sourceCount: Int { MIDIGetNumberOfSources() }

    nonisolated private static func setUp(sink: @escaping @Sendable (Bool, Int) -> Void) -> (MIDIClientRef, MIDIPortRef) {
        var client = MIDIClientRef()
        MIDIClientCreateWithBlock("KidsPianoGame" as CFString, &client) { notification in
            if notification.pointee.messageID == .msgSetupChanged {
                MIDIInput.connectAll(MIDIInput.currentPort)
            }
        }
        var port = MIDIPortRef()
        MIDIInputPortCreateWithBlock(client, "Input" as CFString, &port) { list, _ in
            MIDIInput.parse(list, sink: sink)
        }
        currentPort = port
        connectAll(port)
        return (client, port)
    }

    nonisolated private static func connectAll(_ port: MIDIPortRef) {
        guard port != 0 else { return }
        for i in 0..<MIDIGetNumberOfSources() {
            MIDIPortConnectSource(port, MIDIGetSource(i), nil)
        }
    }

    nonisolated private static func parse(_ list: UnsafePointer<MIDIPacketList>, sink: @Sendable (Bool, Int) -> Void) {
        let offset = MemoryLayout<MIDIPacketList>.offset(of: \MIDIPacketList.packet) ?? 4
        var packet = UnsafeRawPointer(list).advanced(by: offset).assumingMemoryBound(to: MIDIPacket.self)
        for _ in 0..<list.pointee.numPackets {
            let length = min(Int(packet.pointee.length), 256)
            let bytes = withUnsafeBytes(of: packet.pointee.data) { Array($0.prefix(length)) }
            parseBytes(bytes, sink: sink)
            packet = UnsafePointer(MIDIPacketNext(packet))
        }
    }

    /// ノートオン・ノートオフだけを取り出す(ランニングステータス対応)
    nonisolated private static func parseBytes(_ bytes: [UInt8], sink: @Sendable (Bool, Int) -> Void) {
        var i = 0
        var status: UInt8 = 0
        while i < bytes.count {
            let b = bytes[i]
            if b >= 0xF8 { i += 1; continue }                  // リアルタイムメッセージ
            if b == 0xF0 {                                       // システムエクスクルーシブ
                while i < bytes.count && bytes[i] != 0xF7 { i += 1 }
                i += 1
                continue
            }
            if b & 0x80 != 0 { status = b; i += 1 }
            let kind = status & 0xF0
            switch kind {
            case 0x80, 0x90, 0xA0, 0xB0, 0xE0:
                guard i + 1 < bytes.count else { return }
                let note = Int(bytes[i]), velocity = Int(bytes[i + 1])
                i += 2
                if kind == 0x90 && velocity > 0 {
                    sink(true, note)
                } else if kind == 0x80 || (kind == 0x90 && velocity == 0) {
                    sink(false, note)
                }
            default:
                i += 1
            }
        }
    }
}
