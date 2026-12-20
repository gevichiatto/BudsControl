import Testing
@testable import BudsProtocol

/// Fixtures are frames captured from a Galaxy Buds2 Pro.
@Suite("Wire protocol")
struct ProtocolTests {
    // A real 0xC2 frame: header 0x5006 (size 6 plus flag bits), payload 26 01 01.
    let capturedFrame: [UInt8] = [0xFD, 0x06, 0x50, 0xC2, 0x26, 0x01, 0x01, 0xBA, 0x49, 0xDD]

    @Test func checksumMatchesCapturedFrame() {
        #expect(CRC16.checksum([0xC2, 0x26, 0x01, 0x01]) == 0x49BA)
    }

    @Test func checksumOfEmptyInputIsZero() {
        #expect(CRC16.checksum([]) == 0)
    }

    @Test func encodesSetNoiseControl() {
        // This exact frame switched a Buds2 Pro to ambient sound.
        #expect(Message.setNoiseControl(.ambientSound).encoded()
                == [0xFD, 0x04, 0x00, 0x78, 0x02, 0xB2, 0xA1, 0xDD])
    }

    @Test func encodesSetTouchControls() {
        let locked = TouchControls(isEnabled: false, doubleTap: false, tripleTap: false)
        #expect(Message.setTouchControls(locked).payload == [0, 1, 0, 0, 1, 1, 1])
        var oldRevision = locked
        oldRevision.isEnabled = true
        oldRevision.supportsCallGestures = false
        #expect(Message.setTouchControls(oldRevision).payload == [1, 1, 0, 0, 1])
        #expect(Message.setTouchControls(locked).encoded()[3] == 0x90)
    }

    @Test func encodedMessageRoundTrips() {
        let original = Message(id: .extendedStatusUpdate, payload: Array(0..<40), isResponse: true)
        var decoder = FrameDecoder()
        #expect(decoder.append(original.encoded()) == [original])
    }

    @Test func decodesCapturedFrame() {
        var decoder = FrameDecoder()
        let messages = decoder.append(capturedFrame)
        // Header 0x5006: size 6, response flag (0x1000) set.
        #expect(messages == [Message(id: MessageID(rawValue: 0xC2), payload: [0x26, 0x01, 0x01], isResponse: true)])
    }

    @Test func reassemblesFramesSplitAcrossChunks() {
        var decoder = FrameDecoder()
        let stream = capturedFrame + Message.setNoiseControl(.off).encoded()
        var messages: [Message] = []
        for byte in stream { messages += decoder.append([byte]) }
        #expect(messages.map(\.id) == [MessageID(rawValue: 0xC2), .setNoiseControl])
    }

    @Test func skipsLeadingGarbage() {
        var decoder = FrameDecoder()
        #expect(decoder.append([0x00, 0x13, 0x37] + capturedFrame).count == 1)
    }

    @Test func dropsFrameWithBadChecksumAndRecovers() {
        var corrupted = capturedFrame
        corrupted[4] ^= 0xFF
        var decoder = FrameDecoder()
        let messages = decoder.append(corrupted + capturedFrame)
        #expect(messages.count == 1)
        #expect(decoder.droppedFrames >= 1)
    }

    @Test func readsTenBitSizeField() {
        // Size 0x20A (522) is split across the header bytes: 0x0A, 0x42 & 0x03.
        let message = Message(id: MessageID(rawValue: 0xF2), payload: Array(repeating: 7, count: 519))
        let encoded = message.encoded()
        #expect(encoded[1] == 0x0A && encoded[2] & 0x03 == 0x02)
        var decoder = FrameDecoder()
        #expect(decoder.append(encoded) == [message])
    }
}

@Suite("Device status")
struct DeviceStatusTests {
    /// First 24 bytes captured from a Buds2 Pro extended status (left earbud in the
    /// ear, right one in the case), padded to the documented 34-byte layout.
    static func extendedStatus(mode: UInt8 = 0x00, oneEarbud: UInt8 = 0x00) -> Message {
        var payload: [UInt8] = [0x0E, 0x04, 0x63, 0x00, 0x00, 0x01, 0x10, 0x00, 0x00, 0x04, 0x39, 0x22,
                                mode, 0x00, 0x46, 0x01, 0x46, 0x01, 0x07, 0x01, 0x03, 0x66, 0x00, 0x01]
        payload += Array(repeating: 0, count: 34 - payload.count)
        payload[28] = oneEarbud
        return Message(id: .extendedStatusUpdate, payload: payload)
    }

    @Test func decodesExtendedStatus() throws {
        let status = try #require(DeviceStatus(Self.extendedStatus(mode: 2)))
        #expect(status.batteryLeft == 99)
        #expect(status.batteryRight == nil)          // 0 % for an unreported earbud means unknown
        #expect(status.placementLeft == .wearing)
        #expect(status.placementRight == .unknown)
        #expect(status.noiseControl == .ambientSound)
        #expect(status.noiseControlWithOneEarbud == false)
    }

    @Test func decodesTouchControls() throws {
        // The captured byte 0x39 (bit 7 clear) is a locked touchpad that keeps
        // single tap, touch and hold, and both call gestures configured.
        let locked = try #require(DeviceStatus(Self.extendedStatus())?.touchControls)
        #expect(locked == TouchControls(isEnabled: false, doubleTap: false, tripleTap: false))

        var message = Self.extendedStatus()
        message.payload[10] = 0x39 | 0x80
        #expect(try #require(DeviceStatus(message)?.touchControls).isEnabled)
    }

    @Test func flagsBlockedNoiseControlWithOneEarbud() throws {
        #expect(try #require(DeviceStatus(Self.extendedStatus(oneEarbud: 0))).isNoiseControlBlocked)
        #expect(try !#require(DeviceStatus(Self.extendedStatus(oneEarbud: 1))).isNoiseControlBlocked)
    }

    @Test func decodesStatusUpdate() throws {
        let message = Message(id: .statusUpdate, payload: [0x0E, 80, 75, 1, 0, 0x11, 40])
        let status = try #require(DeviceStatus(message))
        #expect(status == DeviceStatus(batteryLeft: 80, batteryRight: 75, batteryCase: 40,
                                       placementLeft: .wearing, placementRight: .wearing))
    }

    @Test func decodesNoiseControlUpdate() throws {
        let status = try #require(DeviceStatus(Message(id: .noiseControlUpdate, payload: [1, 0x10, 1])))
        #expect(status.noiseControl == .noiseCancelling)
    }

    @Test func ignoresUnrelatedAndTruncatedMessages() {
        #expect(DeviceStatus(Message(id: MessageID(rawValue: 0x41), payload: [1, 2, 3])) == nil)
        #expect(DeviceStatus(Message(id: .extendedStatusUpdate, payload: [1, 2, 3])) == nil)
    }

    @Test func mergeKeepsFieldsTheUpdateDoesNotCarry() throws {
        let full = try #require(DeviceStatus(Self.extendedStatus(mode: 1)))
        let merged = full.merging(DeviceStatus(noiseControl: .off))
        #expect(merged.noiseControl == .off)
        #expect(merged.batteryLeft == 99)
        #expect(merged.noiseControlWithOneEarbud == false)
        #expect(merged.touchControls?.isEnabled == false)
    }
}
