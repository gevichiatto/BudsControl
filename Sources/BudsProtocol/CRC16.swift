/// CRC-16/XMODEM (CCITT polynomial `0x1021`, initial value `0`), as used by the
/// Galaxy Buds SPP protocol. The checksum covers the message id and payload.
public enum CRC16 {
    private static let table: [UInt16] = (0..<256).map { byte in
        var crc = UInt16(byte) << 8
        for _ in 0..<8 {
            crc = (crc & 0x8000) != 0 ? (crc << 1) ^ 0x1021 : crc << 1
        }
        return crc
    }

    public static func checksum<S: Sequence>(_ bytes: S) -> UInt16 where S.Element == UInt8 {
        bytes.reduce(into: UInt16(0)) { crc, byte in
            crc = (crc << 8) ^ table[Int((crc >> 8) ^ UInt16(byte))]
        }
    }
}
