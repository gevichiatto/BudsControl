import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let permission = BluetoothPermission()
    private let controller = BudsController()
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = StatusItemController(controller: controller)
        permission.request { [controller] granted in
            if granted {
                controller.start()
            } else {
                Log.app.error("Bluetooth access denied")
                controller.bluetoothAccessDenied()
            }
        }
    }
}
