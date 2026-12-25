import Foundation
@testable import ImageDecodeTIFF
import ImageDecodeValidation
import XCTest

final class RawPhotoTests: XCTestCase {
    private enum Value {
        case number(Int)
        case bytes([UInt8], type: Int)
        case directory(Int)
        case directories([Int])
        case jpeg(Int)
        case length(Int)
    }

    private struct File {
        var isLittleEndian = true
        var signature: [UInt8]?
        var mark: [UInt8] = []
        var jpegs: [[UInt8]] = []
        var directories: [[Int: Value]] = []
        var next: [Int: Int] = [:]

        func number(_ value: Int, _ size: Int) -> [UInt8] {
            let bytes = (0 ..< size).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) }
            return isLittleEndian ? bytes : bytes.reversed()
        }

        var bytes: [UInt8] {
            var body: [UInt8] = mark, places: [Int] = [], starts: [Int] = []
            for jpeg in jpegs {
                places.append(8 + body.count)
                body += jpeg
            }
            var start = 8 + body.count
            for directory in directories {
                starts.append(start)
                start += 6 + directory.count * 12
            }
            var tail: [UInt8] = []
            for (index, directory) in directories.enumerated() {
                body += number(directory.count, 2)
                for (tag, value) in directory.sorted(by: { $0.key < $1.key }) {
                    var type = 4, count = 1, stored: [UInt8] = []
                    switch value {
                    case let .number(value): stored = number(value, 4)
                    case let .bytes(bytes, kind): (type, count, stored) = (kind, bytes.count, bytes)
                    case let .directory(index): stored = number(starts[index], 4)
                    case let .directories(indexes): (type, count, stored) = (13, indexes.count, indexes.flatMap { number(starts[$0], 4) })
                    case let .jpeg(index): stored = number(places[index], 4)
                    case let .length(index): stored = number(jpegs[index].count, 4)
                    }
                    if stored.count > 4 {
                        let place = start + tail.count
                        tail += stored
                        stored = number(place, 4)
                    }
                    body += number(tag, 2) + number(type, 2) + number(count, 4) + stored + [UInt8](repeating: 0, count: 4 - stored.count)
                }
                body += number(next[index].map { starts[$0] } ?? 0, 4)
            }
            return (signature ?? (isLittleEndian ? [0x49, 0x49, 42, 0] : [0x4d, 0x4d, 0, 42])) + number(starts[0], 4) + body + tail
        }
    }

    private func jpeg(_ width: Int, _ height: Int, frame: UInt8 = 0xc0, orientation: UInt8? = nil) -> [UInt8] {
        let exif = orientation.map { [0xff, 0xe1, 0, 34] + Array("Exif".utf8) + [0, 0, 0x49, 0x49, 42, 0, 8, 0, 0, 0, 1, 0, 0x12, 1, 3, 0, 1, 0, 0, 0, $0, 0, 0, 0, 0, 0, 0, 0] } ?? []
        return [0xff, 0xd8] + exif + [0xff, frame, 0, 11, 8, UInt8(height >> 8), UInt8(height & 255), UInt8(width >> 8), UInt8(width & 255), 1, 1, 0x11, 0, 0xff, 0xda, 0, 8, 1, 1, 0, 0, 63, 0, 1, 2, 3, 0xff, 0xd9]
    }

    private func photo(_ file: File) -> RawPhoto? { RawPhoto(Data(file.bytes), bytes: file.bytes) }

    private func maker(_ name: String) -> Value { .bytes(Array(name.utf8) + [0], type: 2) }

    private func size(_ photo: RawPhoto?) -> [Int]? {
        photo.flatMap { ImageDecodeFileHeader($0.jpeg()) }.map { [$0.width, $0.height, $0.orientation] }
    }

    private let sensor: [Int: Value] = [256: .number(6000), 257: .number(4000), 259: .number(1), 262: .number(32803)]

    private func nikon(orientation: Int = 1) -> File {
        var file = File(isLittleEndian: false, jpegs: [jpeg(640, 424), jpeg(6000, 4000)])
        file.directories = [[256: .number(160), 257: .number(120), 262: .number(2), 271: maker("NIKON CORPORATION"), 274: .number(orientation), 330: .directories([1, 2, 3])],
                            [259: .number(6), 513: .jpeg(0), 514: .length(0)], sensor, [259: .number(6), 513: .jpeg(1), 514: .length(1)]]
        return file
    }

    private func canon() -> File {
        var file = File(mark: [0x43, 0x52, 2, 0, 0, 0, 0, 0], jpegs: [jpeg(5472, 3648), jpeg(160, 120), jpeg(5568, 3708, frame: 0xc3)])
        file.directories = [[256: .number(5472), 257: .number(3648), 259: .number(6), 271: maker("Canon"), 273: .jpeg(0), 274: .number(8), 279: .length(0)],
                            [513: .jpeg(1), 514: .length(1)], [259: .number(6), 273: .jpeg(2), 279: .length(2)]]
        file.next = [0: 1, 1: 2]
        return file
    }

    private func sony() -> File {
        var file = File(jpegs: [jpeg(1616, 1080), jpeg(160, 120)])
        file.directories = [[259: .number(6), 271: maker("SONY"), 274: .number(6), 330: .directory(2), 513: .jpeg(0), 514: .length(0)], [259: .number(6), 513: .jpeg(1), 514: .length(1)], sensor]
        file.next = [0: 1]
        return file
    }

    private func negative() -> File {
        var file = File(jpegs: [jpeg(1024, 683), jpeg(4000, 3000, frame: 0xc3)])
        file.directories = [[256: .number(256), 257: .number(171), 262: .number(2), 271: maker("Leica"), 274: .number(3), 330: .directories([1, 2]), 50706: .bytes([1, 4, 0, 0], type: 1)],
                            [259: .number(7), 262: .number(34892), 273: .jpeg(1), 279: .length(1)], [259: .number(7), 262: .number(6), 273: .jpeg(0), 279: .length(0)]]
        return file
    }

    private func panasonic() -> File {
        var file = File(signature: [0x49, 0x49, 0x55, 0])
        file.directories = [[46: .bytes(jpeg(1920, 1440, orientation: 1), type: 7), 271: maker("Panasonic"), 274: .number(6)]]
        return file
    }

    private func fuji(offset: Int = 148, length: Int? = nil) -> [UInt8] {
        let preview = jpeg(1920, 1280, orientation: 8)
        func number(_ value: Int) -> [UInt8] { (0 ..< 4).map { UInt8(truncatingIfNeeded: value >> (24 - $0 * 8)) } }
        return Array("FUJIFILMCCD-RAW 0201".utf8) + [UInt8](repeating: 0, count: 64) + number(offset) + number(length ?? preview.count) + [UInt8](repeating: 0, count: 56) + preview
    }

    func testEveryMakerShowsItsLargestPreview() {
        for (name, file, type, expected) in [("NEF", nikon(orientation: 6), "com.nikon.raw-image", [6000, 4000, 6]), ("CR2", canon(), "com.canon.cr2-raw-image", [5472, 3648, 8]),
                                             ("ARW", sony(), "com.sony.arw-raw-image", [1616, 1080, 6]), ("DNG", negative(), "com.adobe.raw-image", [1024, 683, 3]),
                                             ("RW2", panasonic(), "com.panasonic.rw2-raw-image", [1920, 1440, 6])] {
            let found = photo(file)
            XCTAssertEqual(found?.type, type, name)
            XCTAssertEqual(size(found), expected, name)
            XCTAssertEqual(found?.pixelCount, expected[0] * expected[1], name)
            XCTAssertEqual(found.map { $0.jpeg().count <= $0.previewBytes }, true, name)
        }
        for (name, type) in [("PENTAX K-3", "com.pentax.raw-image"), ("RICOH", "com.pentax.raw-image"), ("SAMSUNG", "com.samsung.raw-image"), ("Epson", "public.camera-raw-image")] {
            var file = sony()
            file.directories[0][271] = maker(name)
            XCTAssertEqual(photo(file)?.type, type)
        }
        let raf = fuji(), found = RawPhoto(Data(raf), bytes: raf)
        XCTAssertEqual(found?.type, "com.fuji.raw-image")
        XCTAssertEqual(size(found), [1920, 1280, 8])
    }

    func testTheOrientationOfThePhotoReplacesThatOfItsPreview() throws {
        for orientation in 1 ... 8 {
            for isLittleEndian in [true, false] {
                var file = nikon(orientation: orientation)
                file.isLittleEndian = isLittleEndian
                file.jpegs[1] = jpeg(6000, 4000, orientation: 5)
                XCTAssertEqual(size(photo(file)), [6000, 4000, orientation])
            }
        }
        for stated in [0, 9, 65536] { XCTAssertEqual(size(photo(nikon(orientation: stated))), [6000, 4000, 1]) }
        var file = nikon()
        file.directories[0][274] = nil
        file.jpegs[1] = jpeg(6000, 4000, orientation: 5)
        XCTAssertEqual(size(photo(file)), [6000, 4000, 5])
        XCTAssertEqual(Array(try XCTUnwrap(photo(file)).jpeg()), file.jpegs[1])
    }

    func testAnOrdinaryTIFFIsNotAPhoto() {
        for name in ["Canon", "NIKON CORPORATION", "EPSON"] {
            var file = nikon()
            file.directories = [[256: .number(64), 257: .number(32), 259: .number(7), 262: .number(6), 271: maker(name), 273: .jpeg(0), 279: .length(0)]]
            XCTAssertNil(photo(file), name)
            let writer = TIFFWriter(2, 1, cells: [[1, 2]])
            XCTAssertNil(RawPhoto(Data(writer.file), bytes: writer.file))
        }
        XCTAssertFalse(RawPhoto.hasHeader(Data(nikon().bytes)))
        XCTAssertTrue(RawPhoto.hasHeader(Data(panasonic().bytes)))
        XCTAssertTrue(RawPhoto.hasHeader(Data(fuji())))
    }

    func testSensorDataIsNeverThePreview() {
        var file = canon()
        file.directories[0][259] = .number(1)
        file.directories[1] = [:]
        XCTAssertNil(photo(file))
        file = negative()
        file.directories[2] = [259: .number(7), 262: .number(34892), 273: .jpeg(0), 279: .length(0)]
        XCTAssertNil(photo(file))
    }

    func testLoopsAndWrongPlacesEnd() {
        var file = nikon()
        file.next = [0: 0, 1: 3, 2: 1, 3: 2]
        file.directories[1][330] = .directories([0, 1, 2, 3])
        XCTAssertEqual(size(photo(file)), [6000, 4000, 1])
        for (offset, length) in [(Int(UInt32.max), 40), (8, Int(UInt32.max)), (0, 0), (9, 40)] {
            file = nikon()
            file.directories[3] = [513: .number(offset), 514: .number(length)]
            XCTAssertEqual(size(photo(file)), [640, 424, 1], "\(offset) \(length)")
            let raf = fuji(offset: offset, length: length)
            XCTAssertNil(RawPhoto(Data(raf), bytes: raf))
        }
        file = nikon()
        file.jpegs[1] = jpeg(65535, 65535)
        XCTAssertEqual(size(photo(file)), [640, 424, 1])
        file = File(jpegs: [jpeg(640, 424)])
        file.directories = [[271: maker("SONY"), 330: .directories(Array(repeating: 1, count: 64)), 513: .jpeg(0), 514: .length(0)]] + (1 ..< 200).map { _ in sensor }
        for index in 1 ..< 199 { file.next[index] = index + 1 }
        XCTAssertEqual(size(photo(file)), [640, 424, 1])
    }

    func testDamagedFilesEndWithoutAnAccident() {
        for bytes in [nikon().bytes, canon().bytes, sony().bytes, negative().bytes, panasonic().bytes, fuji()] {
            for index in bytes.indices {
                let cut = Array(bytes[..<index])
                _ = RawPhoto(Data(cut), bytes: cut)?.jpeg()
                for change in [0xff, 0x80, 1] as [UInt8] {
                    var damaged = bytes
                    damaged[index] ^= change
                    if let photo = RawPhoto(Data(damaged), bytes: damaged) { XCTAssertNotNil(ImageDecodeFileHeader(photo.jpeg()), "\(index)") }
                }
            }
        }
    }
}
