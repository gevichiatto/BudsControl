import CoreBluetooth

/// Obtains the macOS Bluetooth permission.
///
/// IOBluetooth never shows the permission prompt and, without the permission,
/// silently reports every device as disconnected. Creating a `CBCentralManager`
/// is what makes macOS ask.
final class BluetoothPermission: NSObject, CBCentralManagerDelegate {
    private var manager: CBCentralManager?
    private var completion: ((Bool) -> Void)?

    func request(_ completion: @escaping (_ granted: Bool) -> Void) {
        self.completion = completion
        manager = CBCentralManager(delegate: self, queue: .main)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let authorization = CBManager.authorization
        Log.bluetooth.info("Bluetooth state \(central.state.rawValue), authorization \(authorization.rawValue)")
        guard authorization != .notDetermined, let completion else { return }
        self.completion = nil
        completion(authorization == .allowedAlways)
    }
}
