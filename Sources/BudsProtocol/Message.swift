/// Identifier of a protocol message. Modelled as an open set so that messages the
/// app does not understand can still be framed, logged and skipped.
public struct MessageID: RawRepresentable, Hashable, Sendable, CustomStringConvertible {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }

    /// Periodic battery / placement update sent by the earbuds.
    public static let statusUpdate = MessageID(rawValue: 0x60)
    /// Full device state, sent right after the control channel opens.
    public static let extendedStatusUpdate = MessageID(rawValue: 0x61)
    /// Sent by the earbuds whenever the noise control mode changes.
    public static let noiseControlUpdate = MessageID(rawValue: 0x77)
    /// Request to change the noise control mode.
    public static let setNoiseControl = MessageID(rawValue: 0x78)
    /// Request to lock or unlock the touchpad and choose which gestures work.
    public static let setTouchControls = MessageID(rawValue: 0x90)

    public var description: String { "0x" + String(rawValue, radix: 16, uppercase: true) }
}

/// A single protocol message.
///
/// Wire format (all multi-byte fields little-endian):
///
///     ┌──────┬────────────────┬────┬─────────┬───────┬──────┐
///     │ 0xFD │ header (2 B)   │ id │ payload │ CRC16 │ 0xDD │
///     └──────┴────────────────┴────┴─────────┴───────┴──────┘
///
/// The low 10 bits of the header hold the size of `id + payload + CRC`; the upper
/// bits are flags. Bit 12 marks responses and bit 13 fragments.
public struct Message: Equatable, Sendable {
    public static let startOfMessage: UInt8 = 0xFD
    public static let endOfMessage: UInt8 = 0xDD

    static let sizeMask: UInt16 = 0x03FF
    static let responseFlag: UInt16 = 0x1000

    public var id: MessageID
    public var payload: [UInt8]
    public var isResponse: Bool

    public init(id: MessageID, payload: [UInt8] = [], isResponse: Bool = false) {
        self.id = id
        self.payload = payload
        self.isResponse = isResponse
    }

    /// Bytes ready to be written to the RFCOMM channel.
    public func encoded() -> [UInt8] {
        let body = [id.rawValue] + payload
        var header = UInt16(body.count + 2) & Self.sizeMask
        if isResponse { header |= Self.responseFlag }
        let crc = CRC16.checksum(body)
        return [Self.startOfMessage, UInt8(header & 0xFF), UInt8(header >> 8)]
            + body
            + [UInt8(crc & 0xFF), UInt8(crc >> 8), Self.endOfMessage]
    }
}

public extension Message {
    static func setNoiseControl(_ mode: NoiseControlMode) -> Message {
        Message(id: .setNoiseControl, payload: [mode.rawValue])
    }

    static func setTouchControls(_ controls: TouchControls) -> Message {
        Message(id: .setTouchControls, payload: controls.requestPayload)
    }
}
