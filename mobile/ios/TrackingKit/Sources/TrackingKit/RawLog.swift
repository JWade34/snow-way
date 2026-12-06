import Foundation

// The day's raw recording: fixed-size binary records, appended as they come, so a crash or a dead battery loses at
// most a few seconds. Replays and reprocessing read the same file back. About 1 MB for a 7-hour day.
public enum RawLog {
    public static let magic: UInt32 = 0x5357_4C31 // "SWL1"
    public static let recordSize = 8 * 9 + 1      // nine doubles and the motion byte

    public static func header() -> Data {
        var m = magic.littleEndian
        return Data(bytes: &m, count: 4)
    }

    public static func encode(_ s: Sample) -> Data {
        var d = Data(capacity: recordSize)
        for v in [s.time, s.lat, s.lng, s.horizontalAccuracy, s.gpsAltitude, s.speed, s.speedAccuracy, s.course, s.baroAltitude] {
            var bits = v.bitPattern.littleEndian
            d.append(Data(bytes: &bits, count: 8))
        }
        d.append(s.motion.rawValue)
        return d
    }

    public static func encode(_ samples: [Sample]) -> Data {
        var d = header()
        for s in samples { d.append(encode(s)) }
        return d
    }

    // Reads every whole record; a torn last record (the phone died mid-write) is dropped.
    public static func decode(_ data: Data) throws -> [Sample] {
        guard data.count >= 4 else { throw LogError.tooShort }
        let head = data.prefix(4).withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
        guard UInt32(littleEndian: head) == magic else { throw LogError.notALog }
        var out: [Sample] = []
        out.reserveCapacity((data.count - 4) / recordSize)
        var i = data.startIndex + 4
        while i + recordSize <= data.endIndex {
            let rec = data[i..<(i + recordSize)]
            let v: [Double] = (0..<9).map { k in
                let bits = rec.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: k * 8, as: UInt64.self) }
                return Double(bitPattern: UInt64(littleEndian: bits))
            }
            let motion = Sample.Motion(rawValue: rec[rec.startIndex + 72]) ?? .unknown
            out.append(Sample(time: v[0], lat: v[1], lng: v[2], horizontalAccuracy: v[3], gpsAltitude: v[4],
                              speed: v[5], speedAccuracy: v[6], course: v[7], baroAltitude: v[8], motion: motion))
            i += recordSize
        }
        return out
    }

    public enum LogError: Error { case tooShort, notALog }
}

// Appends samples to a file on disk, flushing often. Used while recording.
public final class RawLogWriter {
    private let handle: FileHandle
    private var pending = Data()
    private var lastFlush = Date.distantPast

    public init(url: URL) throws {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            fm.createFile(atPath: url.path, contents: RawLog.header())
        }
        handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
    }

    public func append(_ s: Sample) {
        pending.append(RawLog.encode(s))
        if Date().timeIntervalSince(lastFlush) >= 10 { flush() }
    }

    public func flush() {
        guard !pending.isEmpty else { return }
        try? handle.write(contentsOf: pending)
        try? handle.synchronize()
        pending.removeAll(keepingCapacity: true)
        lastFlush = Date()
    }

    deinit { flush(); try? handle.close() }
}
