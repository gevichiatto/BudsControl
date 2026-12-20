import BudsProtocol
import IOBluetooth

/// The RFCOMM control channel to a pair of Galaxy Buds.
///
/// Finds the Samsung SPP service over SDP, opens it, and turns the byte stream into
/// `Message`s. All callbacks arrive on the main thread.
final class ControlChannel: NSObject, IOBluetoothRFCOMMChannelDelegate {
    enum State: Equatable {
        case idle
        case connecting
        case open
        case failed(String)
    }

    /// Samsung's SPP service, used by Buds Live, Buds Pro, Buds2 and Buds2 Pro.
    private static let serviceUUID = IOBluetoothSDPUUID(
        bytes: [0x2E, 0x73, 0xA4, 0xAD, 0x33, 0x2D, 0x41, 0xFC,
                0x90, 0xE2, 0x16, 0xBE, 0xF0, 0x65, 0x23, 0xF2] as [UInt8],
        length: 16
    )

    var onStateChange: ((State) -> Void)?
    var onMessage: ((Message) -> Void)?

    private(set) var state: State = .idle {
        didSet { if state != oldValue { onStateChange?(state) } }
    }

    private let device: IOBluetoothDevice
    private var channel: IOBluetoothRFCOMMChannel?
    private var decoder = FrameDecoder()

    init?(address: String) {
        guard let device = IOBluetoothDevice(addressString: address) else { return nil }
        self.device = device
    }

    func open() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard state != .connecting, state != .open else { return }
        state = .connecting
        // Querying with a UUID filter never completes on macOS 27; query everything.
        let result = device.performSDPQuery(self)
        if result != kIOReturnSuccess { fail("SDP query failed (\(result))") }
    }

    func close() {
        channel?.setDelegate(nil)
        channel?.close()
        channel = nil
        decoder = FrameDecoder()
        state = .idle
    }

    @discardableResult
    func send(_ message: Message) -> Bool {
        guard let channel, state == .open else { return false }
        var bytes = message.encoded()
        let result = channel.writeSync(&bytes, length: UInt16(bytes.count))
        Log.protocolTrace.debug("TX \(bytes.hexString, privacy: .public) → \(result)")
        return result == kIOReturnSuccess
    }

    // MARK: SDP

    @objc func sdpQueryComplete(_ device: IOBluetoothDevice, status: IOReturn) {
        guard state == .connecting else { return }
        guard status == kIOReturnSuccess else { return fail("SDP query failed (\(status))") }

        var channelID: BluetoothRFCOMMChannelID = 0
        guard
            let record = device.getServiceRecord(for: Self.serviceUUID),
            record.getRFCOMMChannelID(&channelID) == kIOReturnSuccess
        else { return fail("Control service not found") }

        Log.bluetooth.info("Opening RFCOMM channel \(channelID)")
        var opened: IOBluetoothRFCOMMChannel?
        let result = device.openRFCOMMChannelAsync(&opened, withChannelID: channelID, delegate: self)
        if result != kIOReturnSuccess { fail("Could not open channel (\(result))") }
    }

    // MARK: IOBluetoothRFCOMMChannelDelegate

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status: IOReturn) {
        guard status == kIOReturnSuccess else { return fail("Channel failed to open (\(status))") }
        channel = rfcommChannel
        state = .open
        Log.bluetooth.info("Control channel open")
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        Log.bluetooth.info("Control channel closed")
        channel = nil
        decoder = FrameDecoder()
        state = .idle
    }

    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!,
                           data pointer: UnsafeMutableRawPointer!, length: Int) {
        let bytes = UnsafeRawBufferPointer(start: pointer, count: length)
        for message in decoder.append(bytes) {
            Log.protocolTrace.debug("RX \(message.id, privacy: .public) \(message.payload.count) bytes")
            onMessage?(message)
        }
    }

    private func fail(_ reason: String) {
        Log.bluetooth.error("\(reason, privacy: .public)")
        state = .failed(reason)
    }
}
