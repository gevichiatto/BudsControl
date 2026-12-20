import AppKit
import Combine
import SwiftUI

/// The menu bar icon and its popover. The icon is only present while earbuds are
/// connected (or when there is a problem the user must act on).
final class StatusItemController {
    private let controller: BudsController
    private let popover = NSPopover()
    private var item: NSStatusItem?
    private var subscriptions = Set<AnyCancellable>()

    init(controller: BudsController) {
        self.controller = controller
        popover.behavior = .transient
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
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
