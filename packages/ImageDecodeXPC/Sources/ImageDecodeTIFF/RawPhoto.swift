import Foundation
import ImageDecodeValidation

public struct RawPhoto {
    private static let fuji = Array("FUJIFILMCCD-RAW".utf8), panasonic: [UInt8] = [0x49, 0x49, 0x55, 0]
    private static let makers = [("NIKON", "com.nikon.raw-image"), ("SONY", "com.sony.arw-raw-image"), ("PENTAX", "com.pentax.raw-image"), ("RICOH", "com.pentax.raw-image"),
                                 ("SAMSUNG", "com.samsung.raw-image")]
    private static let maximumDirectories = 64

    public let type: String
    public let pixelCount: Int
    private let preview: Data
    private let orientation: Int?

    public static func hasHeader(_ data: Data) -> Bool { data.starts(with: fuji) || data.starts(with: panasonic) }

    public init?(_ data: Data, bytes: [UInt8]) {
        var ranges: [(offset: Int, length: Int)] = []
        if bytes.starts(with: Self.fuji) {
            guard bytes.count >= 92 else { return nil }
            func number(_ offset: Int) -> Int { bytes[offset ..< offset + 4].reduce(0) { $0 << 8 | Int($1) } }
            ranges = [(number(84), number(88))]
            (type, orientation) = ("com.fuji.raw-image", nil)
        } else {
            let isPanasonic = bytes.starts(with: Self.panasonic), isCanon = bytes.dropFirst(8).starts(with: [0x43, 0x52, 2])
            guard let file = TIFFBytes(bytes, hasOtherSignature: isPanasonic), let start = file.integer(at: 4, size: 4), let main = TIFFDirectory(file, at: start) else { return nil }
            var left = [start], seen: Set<Int> = [], isDigitalNegative = false, isRaw = isPanasonic || isCanon
            while seen.count < Self.maximumDirectories, let offset = left.popLast() {
                guard offset != 0, seen.insert(offset).inserted, let directory = TIFFDirectory(file, at: offset) else { continue }
                func value(_ tag: TIFFDirectory.Tag) -> Int? { directory.value(tag, in: file) }
                left.append(directory.next)
                left += directory.values(.subdirectories, atMost: Self.maximumDirectories, in: file) ?? []
                if directory.fields[.digitalNegativeVersion] != nil { isDigitalNegative = true }
                if isPanasonic, let preview = directory.range(.panasonicPreview, in: file) { ranges.append((preview.lowerBound, preview.count)) }
                if [32803, 34892].contains(value(.photometric)) {
                    isRaw = true
                } else if let offset = value(.previewOffset), let length = value(.previewByteCount) {
                    ranges.append((offset, length))
                } else if [6, 7].contains(value(.compression)), directory.fields[.stripOffsets]?.count == 1, let offset = value(.stripOffsets), let length = value(.stripByteCounts) {
                    ranges.append((offset, length))
                }
            }
            guard isRaw || isDigitalNegative else { return nil }
            let maker = String(decoding: main.range(.maker, in: file).map { bytes[$0].prefix(16) } ?? [], as: UTF8.self).uppercased()
            type = isDigitalNegative ? "com.adobe.raw-image" : isCanon ? "com.canon.cr2-raw-image" : isPanasonic ? "com.panasonic.rw2-raw-image"
                : Self.makers.first { maker.hasPrefix($0.0) }?.1 ?? "public.camera-raw-image"
            orientation = main.value(.orientation, in: file).flatMap { (1 ... 8).contains($0) ? $0 : nil }
        }
        var room = bytes.count, best: (preview: Data, pixelCount: Int)?
        for (offset, length) in ranges.sorted(by: { $0.length > $1.length }) where length <= room && offset <= bytes.count - length {
            room -= length
            let preview = data[data.startIndex + offset ..< data.startIndex + offset + length]
            guard let header = ImageDecodeFileHeader(preview), header.kind == .jpeg, header.width * header.height > best?.pixelCount ?? 0 else { continue }
            best = (preview, header.width * header.height)
        }
        guard let best else { return nil }
        (preview, pixelCount) = best
    }

    public var previewBytes: Int { preview.count + 36 }

    public func jpeg() -> Data {
        guard let orientation else { return Data(preview) }
        let block: [UInt8] = [0xff, 0xe1, 0, 34] + Array("Exif".utf8) + [0, 0, 0x4d, 0x4d, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, UInt8(orientation), 0, 0, 0, 0, 0, 0]
        return Data(preview.prefix(2) + block + preview.dropFirst(2))
    }
}
