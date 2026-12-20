import BudsProtocol
import Combine
import Foundation

/// Owns the connection lifecycle and exposes the earbuds' state to the UI.
///
/// discovery ──device──▶ ControlChannel ──messages──▶ DeviceStatus ──▶ @Published
final class BudsController: ObservableObject {
    enum Connection: Equatable {
        case searching
        case connecting
        case connected
        case failed
        case bluetoothDenied
    }

    @Published private(set) var device: ConnectedDevice?
    @Published private(set) var connection: Connection = .searching
    @Published private(set) var status = DeviceStatus()
    @Published private(set) var launchAtLogin = LoginItem.isEnabled

    private let discovery: DeviceDiscovery
    private var channel: ControlChannel?
    private var retry: DispatchWorkItem?

    private static let reconnectDelay: TimeInterval = 3
    private static let retryAfterFailure: TimeInterval = 10

    init(discovery: DeviceDiscovery = DeviceDiscovery()) {
        self.discovery = discovery
        discovery.onChange = { [weak self] in self?.deviceChanged($0) }
    }

    func start() {
        discovery.start()
    }

    func bluetoothAccessDenied() {
        connection = .bluetoothDenied
    }

    // MARK: User actions

    func setNoiseControl(_ mode: NoiseControlMode) {
        guard channel?.send(.setNoiseControl(mode)) == true else { return }
        // Optimistic update; the earbuds confirm with a noise control update, or
        // correct it (e.g. when the mode is blocked with one earbud).
        status.noiseControl = mode
    }

    /// Locks or unlocks the touchpad, keeping the individual gesture settings.
    func setTouchControlsEnabled(_ enabled: Bool) {
        guard var controls = status.touchControls else { return }
        controls.isEnabled = enabled
        guard channel?.send(.setTouchControls(controls)) == true else { return }
        // The earbuds do not echo this change, so keep the requested state.
        status.touchControls = controls
    }

    func reconnect() {
        channel?.close()
        connect()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LoginItem.setEnabled(enabled)
        } catch {
            Log.app.error("Could not update login item: \(error.localizedDescription)")
        }
        launchAtLogin = LoginItem.isEnabled
    }

    // MARK: Connection lifecycle

    private func deviceChanged(_ newDevice: ConnectedDevice?) {
        teardown()
        device = newDevice
        if let newDevice {
            Log.app.info("Found \(newDevice.name, privacy: .public)")
            connect()
        } else {
            Log.app.info("Earbuds disconnected")
            connection = .searching
            status = DeviceStatus()
        }
    }

    private func connect() {
        retry?.cancel()
        guard let device else { return }
        if channel == nil {
            guard let newChannel = ControlChannel(address: device.address) else { return }
            newChannel.onStateChange = { [weak self] in self?.channelStateChanged($0) }
            newChannel.onMessage = { [weak self] in self?.handle($0) }
            channel = newChannel
        }
        channel?.open()
    }

    private func channelStateChanged(_ state: ControlChannel.State) {
        switch state {
        case .connecting:
            connection = .connecting
        case .open:
            connection = .connected
        case .idle:
            // Closed by the earbuds (e.g. both went back into the case).
            guard device != nil else { return }
            connection = .connecting
            scheduleConnect(after: Self.reconnectDelay)
        case .failed:
            connection = .failed
            scheduleConnect(after: Self.retryAfterFailure)
        }
    }

    private func scheduleConnect(after delay: TimeInterval) {
        retry?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.connect() }
        retry = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func teardown() {
        retry?.cancel()
        retry = nil
        channel?.onStateChange = nil
        channel?.onMessage = nil
        channel?.close()
        channel = nil
    }

    private func handle(_ message: Message) {
        guard let update = DeviceStatus(message) else { return }
        status = status.merging(update)
    }
}
