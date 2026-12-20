public enum NoiseControlMode: UInt8, Sendable, CaseIterable {
    case off = 0
    case noiseCancelling = 1
    case ambientSound = 2
    /// Only on newer models (Buds3 Pro and later).
    case adaptive = 3
}

public enum Placement: Equatable, Sendable {
    case wearing
    case outOfEar
    case inCase
    /// The earbud is not reported (typically asleep in a closed case).
    case unknown

    init(nibble: UInt8) {
        switch nibble {
        case 1: self = .wearing
        case 2: self = .outOfEar
        case 3, 4: self = .inCase
        default: self = .unknown
        }
    }

    /// Placement byte: high nibble is the left earbud, low nibble the right one.
    static func pair(from byte: UInt8) -> (left: Placement, right: Placement) {
        (Placement(nibble: byte >> 4), Placement(nibble: byte & 0x0F))
    }
}

/// A snapshot of what the earbuds report about themselves. Fields a message does not
/// carry are `nil`, so updates can be merged with `merging(_:)`.
public struct DeviceStatus: Equatable, Sendable {
    public var batteryLeft: Int?
    public var batteryRight: Int?
    public var batteryCase: Int?
    public var placementLeft: Placement?
    public var placementRight: Placement?
    public var noiseControl: NoiseControlMode?
    /// Whether noise control may be used while wearing a single earbud.
    public var noiseControlWithOneEarbud: Bool?
    public var touchControls: TouchControls?

    public init(
        batteryLeft: Int? = nil, batteryRight: Int? = nil, batteryCase: Int? = nil,
        placementLeft: Placement? = nil, placementRight: Placement? = nil,
        noiseControl: NoiseControlMode? = nil, noiseControlWithOneEarbud: Bool? = nil,
        touchControls: TouchControls? = nil
    ) {
        self.batteryLeft = batteryLeft
        self.batteryRight = batteryRight
        self.batteryCase = batteryCase
        self.placementLeft = placementLeft
        self.placementRight = placementRight
        self.noiseControl = noiseControl
        self.noiseControlWithOneEarbud = noiseControlWithOneEarbud
        self.touchControls = touchControls
    }

    /// Decodes the messages that carry device state; returns `nil` for anything else.
    ///
    /// Byte offsets follow the Buds+ and later layout (verified on Buds2 Pro), as
    /// documented by the Galaxy Buds Client project.
    public init?(_ message: Message) {
        let p = message.payload
        switch message.id {
        case .statusUpdate where p.count >= 7:
            // [0] revision, [1] battery L, [2] battery R, [3] coupled,
            // [4] main connection, [5] placement, [6] battery case
            self.init(placementByte: p[5], left: p[1], right: p[2], case: p[6])

        case .extendedStatusUpdate where p.count >= 29:
            // [0] revision, [2] battery L, [3] battery R, [6] placement, [7] battery case,
            // [10] touch controls, [12] noise control mode, [28] noise control with one earbud
            self.init(placementByte: p[6], left: p[2], right: p[3], case: p[7])
            touchControls = TouchControls(bitmask: p[10], revision: p[0])
            noiseControl = NoiseControlMode(rawValue: p[12])
            noiseControlWithOneEarbud = p[28] == 1

        case .noiseControlUpdate where !p.isEmpty:
            self.init(noiseControl: NoiseControlMode(rawValue: p[0]))

        default:
            return nil
        }
    }

    private init(placementByte: UInt8, left: UInt8, right: UInt8, case caseLevel: UInt8) {
        let placement = Placement.pair(from: placementByte)
        self.init(
            batteryLeft: Self.battery(left, placement.left),
            batteryRight: Self.battery(right, placement.right),
            batteryCase: Self.battery(caseLevel, nil),
            placementLeft: placement.left,
            placementRight: placement.right
        )
    }

    /// A level of 0 for an unreported earbud (or the case) means "unknown", not empty.
    private static func battery(_ level: UInt8, _ placement: Placement?) -> Int? {
        guard level <= 100 else { return nil }
        if level == 0, placement == nil || placement == .unknown { return nil }
        return Int(level)
    }

    /// Returns a copy with every non-`nil` field of `update` applied. A battery level
    /// that becomes unknown keeps its last reported value.
    public func merging(_ update: DeviceStatus) -> DeviceStatus {
        DeviceStatus(
            batteryLeft: update.batteryLeft ?? batteryLeft,
            batteryRight: update.batteryRight ?? batteryRight,
            batteryCase: update.batteryCase ?? batteryCase,
            placementLeft: update.placementLeft ?? placementLeft,
            placementRight: update.placementRight ?? placementRight,
            noiseControl: update.noiseControl ?? noiseControl,
            noiseControlWithOneEarbud: update.noiseControlWithOneEarbud ?? noiseControlWithOneEarbud,
            touchControls: update.touchControls ?? touchControls
        )
    }

    public var earbudsInEar: Int {
        [placementLeft, placementRight].filter { $0 == .wearing }.count
    }

    /// The earbuds refuse noise cancelling and ambient sound when only one earbud is
    /// worn, unless "noise controls with one earbud" is enabled.
    public var isNoiseControlBlocked: Bool {
        earbudsInEar == 1 && noiseControlWithOneEarbud == false
    }
}
