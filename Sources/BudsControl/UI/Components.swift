import BudsProtocol
import SwiftUI

/// A circular battery gauge with an icon, the level and a caption.
struct BatteryGauge: View {
    let title: String
    let symbol: String
    let level: Int?
    var caption: String = " "

    private var color: Color {
        switch level {
        case nil: .secondary
        case let l? where l <= 15: .red
        case let l? where l <= 30: .orange
        default: .green
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(.primary.opacity(0.08), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: CGFloat(level ?? 0) / 100)
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.5), value: level)
                VStack(spacing: 1) {
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(level == nil ? .secondary : .primary)
                    Text(level.map { "\($0)%" } ?? "—")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 62, height: 62)
            Text(title).font(.system(size: 11, weight: .semibold))
            Text(caption).font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(level.map { "\($0)%" } ?? "—"), \(caption)")
    }
}

/// A round, tinted toggle for one noise control mode.
struct ModeButton: View {
    let mode: NoiseControlMode
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                ZStack {
                    Circle()
                        .fill(isSelected ? AnyShapeStyle(mode.tint.gradient) : AnyShapeStyle(.primary.opacity(0.07)))
                        .frame(width: 46, height: 46)
                        .shadow(color: isSelected ? mode.tint.opacity(0.45) : .clear, radius: 6, y: 2)
                    Image(systemName: mode.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : .primary)
                }
                Text(mode.title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A rounded callout for warnings.
struct Callout: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 11))
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(.orange.opacity(0.12)))
    }
}

/// A drawn switch for snapshots, which cannot render the AppKit control.
struct SnapshotSwitch: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.primary.opacity(0.15)))
            .frame(width: 32, height: 18)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle().fill(.white).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5).padding(2)
            }
    }
}
