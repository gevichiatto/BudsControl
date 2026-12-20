import BudsProtocol
import SwiftUI

/// The popover shown from the menu bar icon.
struct PanelView: View {
    @ObservedObject var controller: BudsController

    var body: some View {
        PanelContent(
            deviceName: controller.device?.name ?? "Galaxy Buds",
            connection: controller.connection,
            status: controller.status,
            launchAtLogin: controller.launchAtLogin,
            actions: .init(
                setMode: controller.setNoiseControl,
                setTouchControls: controller.setTouchControlsEnabled,
                reconnect: controller.reconnect,
                setLaunchAtLogin: controller.setLaunchAtLogin
            )
        )
    }
}

/// Stateless panel layout, so it can be rendered from sample data.
struct PanelContent: View {
    struct Actions {
        var setMode: (NoiseControlMode) -> Void = { _ in }
        var setTouchControls: (Bool) -> Void = { _ in }
        var reconnect: () -> Void = {}
        var setLaunchAtLogin: (Bool) -> Void = { _ in }
    }

    let deviceName: String
    let connection: BudsController.Connection
    let status: DeviceStatus
    let launchAtLogin: Bool
    var actions = Actions()
    /// `ImageRenderer` cannot draw menus or switches; snapshots draw stand-ins.
    var isSnapshot = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            batteries
            noiseControl
            touchControls
        }
        .padding(16)
        .frame(width: 300)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "earbuds")
                .font(.system(size: 20, weight: .medium))
                .frame(width: 36, height: 36)
                .background(Circle().fill(.primary.opacity(0.07)))
            VStack(alignment: .leading, spacing: 2) {
                Text(deviceName).font(.system(size: 13, weight: .semibold))
                HStack(spacing: 5) {
                    Circle()
                        .fill(connection == .connected ? Color.green : .orange)
                        .frame(width: 6, height: 6)
                    Text(connection.title).font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            settingsMenu
        }
    }

    private var gear: some View {
        Image(systemName: "gearshape.fill")
            .font(.system(size: 14))
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var settingsMenu: some View {
        if isSnapshot {
            gear
        } else {
            menu
        }
    }

    private var menu: some View {
        Menu {
            Button(L10n.reconnect, action: actions.reconnect)
            Toggle(L10n.openAtLogin, isOn: Binding(get: { launchAtLogin }, set: actions.setLaunchAtLogin))
            Divider()
            Button(L10n.quit) { NSApp.terminate(nil) }
        } label: {
            gear
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(L10n.settings)
    }

    private var batteries: some View {
        HStack(spacing: 4) {
            BatteryGauge(title: L10n.left, symbol: "earbud.left",
                         level: status.batteryLeft, caption: status.placementLeft.title)
            BatteryGauge(title: L10n.right, symbol: "earbud.right",
                         level: status.batteryRight, caption: status.placementRight.title)
            BatteryGauge(title: L10n.chargingCase, symbol: "earbuds.case.fill",
                         level: status.batteryCase)
        }
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.primary.opacity(0.04)))
    }

    private var noiseControl: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.noiseControl)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                ForEach(NoiseControlMode.selectable, id: \.self) { mode in
                    ModeButton(mode: mode,
                               isSelected: status.noiseControl == mode,
                               isEnabled: connection == .connected) { actions.setMode(mode) }
                }
            }
            if connection == .bluetoothDenied {
                Callout(text: L10n.bluetoothDenied)
            } else if status.isNoiseControlBlocked {
                Callout(text: L10n.oneEarbudWarning)
            }
        }
    }

    private var touchControls: some View {
        let isOn = status.touchControls?.isEnabled ?? false
        let isAvailable = connection == .connected && status.touchControls != nil
        return HStack(spacing: 10) {
            Image(systemName: isOn ? "hand.tap.fill" : "hand.raised.slash.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isOn ? Color.accentColor : .secondary)
                .frame(width: 28, height: 28)
                .background(Circle().fill(.primary.opacity(0.07)))
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.touchControls).font(.system(size: 12, weight: .semibold))
                Text(isOn ? L10n.touchControlsOn : L10n.touchControlsOff)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isSnapshot {
                SnapshotSwitch(isOn: isOn)
            } else {
                Toggle(L10n.touchControls, isOn: Binding(get: { isOn }, set: actions.setTouchControls))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                    .disabled(!isAvailable)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.primary.opacity(0.04)))
        .opacity(isAvailable ? 1 : 0.5)
        .animation(.easeOut(duration: 0.2), value: isOn)
    }
}
