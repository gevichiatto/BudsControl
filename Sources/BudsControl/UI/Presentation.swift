import BudsProtocol
import SwiftUI

/// How protocol values are presented in the interface.

extension NoiseControlMode {
    /// Modes offered by the panel, in display order. Buds2 Pro has no adaptive mode.
    static let selectable: [NoiseControlMode] = [.noiseCancelling, .ambientSound, .off]

    var title: String {
        switch self {
        case .noiseCancelling: L10n.noiseCancelling
        case .ambientSound, .adaptive: L10n.ambientSound
        case .off: L10n.off
        }
    }

    var symbol: String {
        switch self {
        case .noiseCancelling: "waveform.path.badge.minus"
        case .ambientSound, .adaptive: "ear.badge.waveform"
        case .off: "circle.slash"
        }
    }

    var tint: Color {
        switch self {
        case .noiseCancelling: .indigo
        case .ambientSound, .adaptive: .teal
        case .off: .gray
        }
    }
}

extension Optional<Placement> {
    var title: String {
        switch self {
        case .wearing: L10n.inEar
        case .outOfEar: L10n.outOfEar
        case .inCase, .unknown, nil: L10n.inCase
        }
    }
}

extension BudsController.Connection {
    var title: String {
        switch self {
        case .searching: L10n.searching
        case .connecting: L10n.connecting
        case .connected: L10n.connected
        case .failed: L10n.connectionFailed
        case .bluetoothDenied: L10n.connectionFailed
        }
    }
}
