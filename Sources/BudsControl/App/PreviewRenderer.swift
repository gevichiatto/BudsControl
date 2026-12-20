import AppKit
import BudsProtocol
import SwiftUI

/// Renders the panel with sample data to PNG files, for documentation.
///
///     BUDSCONTROL_LANG=en BudsControl --render-preview <directory>
enum PreviewRenderer {
    static func render(to directory: URL) throws {
        let sample = DeviceStatus(
            batteryLeft: 82, batteryRight: 24, batteryCase: 58,
            placementLeft: .wearing, placementRight: .wearing,
            noiseControl: .ambientSound, noiseControlWithOneEarbud: false,
            touchControls: TouchControls(isEnabled: false)
        )
        var oneEarbud = sample
        oneEarbud.placementRight = .inCase

        let variants: [(name: String, scheme: ColorScheme, status: DeviceStatus)] = [
            ("panel-light", .light, sample),
            ("panel-dark", .dark, sample),
            ("panel-one-earbud", .dark, oneEarbud),
        ]

        try MainActor.assumeIsolated {
            for variant in variants {
                let view = PanelContent(
                    deviceName: "Galaxy Buds2 Pro",
                    connection: .connected,
                    status: variant.status,
                    launchAtLogin: true,
                    isSnapshot: true
                )
                .background(variant.scheme == .dark ? Color(white: 0.16) : Color(white: 0.97))
                .environment(\.colorScheme, variant.scheme)

                let renderer = ImageRenderer(content: view)
                renderer.scale = 2
                guard
                    let tiff = renderer.nsImage?.tiffRepresentation,
                    let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:])
                else { continue }
                try png.write(to: directory.appendingPathComponent("\(variant.name).png"))
            }
        }
    }
}
