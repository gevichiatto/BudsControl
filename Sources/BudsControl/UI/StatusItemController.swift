import AppKit
import Combine
import SwiftUI

/// The menu bar icon and its popover. The icon is only present while earbuds are
/// connected (or when there is a problem the user must act on).
final class StatusItemController: NSObject, NSPopoverDelegate {
    private let controller: BudsController
    private let popover = NSPopover()
    private var item: NSStatusItem?
    private var subscriptions = Set<AnyCancellable>()
    /// Closes the popover on clicks in other apps. `.transient` alone misses them,
    /// because a menu bar (accessory) app is usually not the active app.
    private var outsideClickMonitor: Any?

    init(controller: BudsController) {
        self.controller = controller
        super.init()
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = NSHostingController(rootView: PanelView(controller: controller))

        controller.objectWillChange
            .receive(on: DispatchQueue.main)   // deliver after the published value is set
            .sink { [weak self] in self?.update() }
            .store(in: &subscriptions)
        update()
    }

    private var shouldShow: Bool {
        controller.device != nil || controller.connection == .bluetoothDenied
    }

    private func update() {
        if shouldShow, item == nil {
            let newItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            newItem.button?.target = self
            newItem.button?.action = #selector(togglePopover)
            item = newItem
        } else if !shouldShow, let existing = item {
            popover.performClose(nil)
            NSStatusBar.system.removeStatusItem(existing)
            item = nil
        }

        guard let button = item?.button else { return }
        let symbol = controller.status.noiseControl == .ambientSound ? "ear.badge.waveform" : "earbuds"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Galaxy Buds")
        image?.isTemplate = true
        button.image = image
        button.appearsDisabled = controller.connection != .connected
    }

    @objc private func togglePopover() {
        guard let button = item?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
                matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] _ in
                self?.popover.performClose(nil)
            }
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
