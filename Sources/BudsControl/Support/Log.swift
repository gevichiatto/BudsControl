import os

/// Unified logging. Stream it with:
///
///     /usr/bin/log stream --level debug --predicate 'subsystem == "io.github.gevichiatto.BudsControl"'
enum Log {
    private static let subsystem = "io.github.gevichiatto.BudsControl"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let bluetooth = Logger(subsystem: subsystem, category: "bluetooth")
    static let protocolTrace = Logger(subsystem: subsystem, category: "protocol")
}

extension Sequence<UInt8> {
    var hexString: String { map { String(format: "%02X", $0) }.joined(separator: " ") }
}
