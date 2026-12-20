import Foundation

struct ConnectedDevice: Equatable {
    let name: String
    /// IOBluetooth address format: `aa-bb-cc-dd-ee-ff`.
    let address: String
}

/// Watches for a connected Galaxy Buds headset.
///
/// On macOS 27, both `IOBluetoothDevice.pairedDevices()` and
/// `IOBluetoothDevice.register(forConnectNotifications:selector:)` leave the process
/// with stale device objects whose `isConnected()` is always `false`, after which the
/// control channel can never be opened. Discovery therefore polls
/// `system_profiler` (~90 ms) off the main thread instead, and the process never
/// touches those IOBluetooth APIs.
final class DeviceDiscovery {
    var onChange: ((ConnectedDevice?) -> Void)?

    private let interval: TimeInterval
    private let namePattern: String
    private let queue = DispatchQueue(label: "BudsControl.discovery", qos: .utility)
    private var timer: Timer?
    private var current: ConnectedDevice?
    private var isScanning = false

    init(interval: TimeInterval = 4, namePattern: String = "buds") {
        self.interval = interval
        self.namePattern = namePattern
    }

    func start() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard timer == nil else { return }
        scan()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.scan()
        }
    }

    /// Triggers an immediate scan; the result is delivered only if it changed.
    func scan() {
        guard !isScanning else { return }
        isScanning = true
        let pattern = namePattern
        queue.async { [weak self] in
            let device = Self.findConnectedDevice(matching: pattern)
            DispatchQueue.main.async {
                guard let self else { return }
                self.isScanning = false
                guard device != self.current else { return }
                self.current = device
                self.onChange?(device)
            }
        }
    }

    private static func findConnectedDevice(matching pattern: String) -> ConnectedDevice? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            Log.bluetooth.error("system_profiler failed to start: \(error.localizedDescription)")
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let controller = (root["SPBluetoothDataType"] as? [[String: Any]])?.first,
            let connected = controller["device_connected"] as? [[String: [String: Any]]]
        else { return nil }

        for entry in connected {
            for (name, info) in entry where name.localizedCaseInsensitiveContains(pattern) {
                guard let address = info["device_address"] as? String else { continue }
                return ConnectedDevice(
                    name: name,
                    address: address.replacingOccurrences(of: ":", with: "-").lowercased()
                )
            }
        }
        return nil
    }
}
