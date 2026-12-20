/// Touchpad settings: the master switch plus the individual gestures it gates.
///
/// The extended status carries them as one bitmask byte (Buds2 and later layout,
/// as documented by the Galaxy Buds Client project):
///
///     bit 7       touch controls on (clear = touchpad locked)
///     bit 5 / 4   touch and hold / double tap during calls
///     bit 3…0     single tap, double tap, triple tap, touch and hold
///
/// Setting them (`0x90`) uses one byte per flag instead, so changing the master
/// switch must resend the gestures unchanged.
public struct TouchControls: Equatable, Sendable {
    public var isEnabled: Bool
    public var singleTap: Bool
    public var doubleTap: Bool
    public var tripleTap: Bool
    public var touchAndHold: Bool
    public var doubleTapDuringCalls: Bool
    public var touchAndHoldDuringCalls: Bool
    /// Whether the earbuds understand the call gesture bytes (status revision 1+).
    public var supportsCallGestures: Bool

    public init(
        isEnabled: Bool = true, singleTap: Bool = true, doubleTap: Bool = true,
        tripleTap: Bool = true, touchAndHold: Bool = true,
        doubleTapDuringCalls: Bool = true, touchAndHoldDuringCalls: Bool = true,
        supportsCallGestures: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.singleTap = singleTap
        self.doubleTap = doubleTap
        self.tripleTap = tripleTap
        self.touchAndHold = touchAndHold
        self.doubleTapDuringCalls = doubleTapDuringCalls
        self.touchAndHoldDuringCalls = touchAndHoldDuringCalls
        self.supportsCallGestures = supportsCallGestures
    }

    init(bitmask b: UInt8, revision: UInt8) {
        func bit(_ n: UInt8) -> Bool { b & (1 << n) != 0 }
        self.init(
            isEnabled: bit(7), singleTap: bit(3), doubleTap: bit(2), tripleTap: bit(1),
            touchAndHold: bit(0), doubleTapDuringCalls: bit(4), touchAndHoldDuringCalls: bit(5),
            supportsCallGestures: revision >= 1
        )
    }

    /// Payload of a `setTouchControls` request.
    var requestPayload: [UInt8] {
        var flags = [isEnabled, singleTap, doubleTap, tripleTap, touchAndHold]
        if supportsCallGestures { flags += [doubleTapDuringCalls, touchAndHoldDuringCalls] }
        return flags.map { $0 ? 1 : 0 }
    }
}
