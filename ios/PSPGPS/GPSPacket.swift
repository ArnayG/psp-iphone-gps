import Foundation

/// One position in the layout the PSP's USB GPS driver returns:
/// a 48-byte position record followed by a 196-byte satellite list.
struct GPSPacket {
    static let size = 244

    var latitude: Double
    var longitude: Double
    var altitude = 0.0
    /// Metres, or negative when unknown.
    var accuracy = -1.0
    /// Metres per second, or negative when unknown.
    var speed = -1.0
    /// Degrees clockwise from north, or negative when unknown.
    var course = -1.0
    /// When the phone measured this, for a position from before sharing
    /// started. Nil means it is live, and is stamped as it is sent.
    var measured: Date?

    enum Freshness: Equatable { case live, recent, stale }
    /// iOS can hand over an older position first. A recent one is worth sending
    /// while the GPS starts, as long as it keeps its own time.
    static func freshness(age: TimeInterval) -> Freshness { age < 10 ? .live : age < 120 ? .recent : .stale }

    func encoded(at date: Date) -> Data {
        var out = Data(capacity: Self.size)
        func int16(_ value: Int) { withUnsafeBytes(of: Int16(clamping: value).littleEndian) { out.append(contentsOf: $0) } }
        func float(_ value: Double) { withUnsafeBytes(of: Float(value).bitPattern.littleEndian) { out.append(contentsOf: $0) } }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let t = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: measured ?? date)
        for part in [t.year, t.month, t.day, t.hour, t.minute, t.second] { int16(part ?? 0) }
        out.append(contentsOf: [0, 0, 0, 0]) // Microseconds.
        // iOS reports metres rather than dilution. Five metres is a typical
        // error at a dilution of one, which is close enough for a signal bar.
        float(accuracy < 0 ? 50 : min(max(accuracy / 5, 0.8), 50))
        out.append(contentsOf: [1, 2, 0, 0]) // Position valid, then the fix mode.
        float(latitude)
        float(longitude)
        float(altitude)
        float(0)
        float(max(speed, 0) * 3.6)
        float(max(course, 0))

        // iOS does not expose satellites. PSP software may still require a
        // plausible count, so report four evenly spaced placeholders.
        int16(4)
        int16(0)
        for i in 0..<4 {
            out.append(contentsOf: [UInt8(i + 1), 45]) // Number and elevation.
            int16(i * 90)                              // Azimuth.
            out.append(contentsOf: [40, 1, 0, 0])      // Signal and in-use flag.
        }
        out.append(Data(count: Self.size - out.count))
        return out
    }
}
