/// Reassembles messages from the RFCOMM byte stream.
///
/// RFCOMM delivers arbitrary chunks: a chunk may hold several messages or only part
/// of one. The decoder buffers input, resynchronises on the start byte after
/// garbage, and drops frames with a bad end marker or checksum.
public struct FrameDecoder: Sendable {
    /// Bytes outside id + payload + CRC: start byte, 2-byte header, end byte.
    private static let framingOverhead = 4
    /// The smallest valid size field: id (1) + CRC (2).
    private static let minimumSize = 3

    private var buffer: [UInt8] = []
    public private(set) var droppedFrames = 0

    public init() {}

    public mutating func append<S: Sequence>(_ bytes: S) -> [Message] where S.Element == UInt8 {
        buffer.append(contentsOf: bytes)
        var messages: [Message] = []

        while true {
            guard let start = buffer.firstIndex(of: Message.startOfMessage) else {
                buffer.removeAll()
                break
            }
            buffer.removeFirst(start)
            guard buffer.count >= 3 else { break }

            let header = UInt16(buffer[1]) | UInt16(buffer[2]) << 8
            let size = Int(header & Message.sizeMask)
            guard size >= Self.minimumSize else {
                dropFrameStart()
                continue
            }
            let total = size + Self.framingOverhead
            guard buffer.count >= total else { break }

            let frame = buffer[0..<total]
            let body = frame[3..<(total - 3)]
            let crc = UInt16(frame[total - 3]) | UInt16(frame[total - 2]) << 8

            guard frame[total - 1] == Message.endOfMessage, CRC16.checksum(body) == crc else {
                dropFrameStart()
                continue
            }

            messages.append(Message(
                id: MessageID(rawValue: body.first!),
                payload: Array(body.dropFirst()),
                isResponse: header & Message.responseFlag != 0
            ))
            buffer.removeFirst(total)
        }
        return messages
    }

    /// Discards the current start byte so the next iteration looks for a new frame.
    private mutating func dropFrameStart() {
        droppedFrames += 1
        buffer.removeFirst()
    }
}
