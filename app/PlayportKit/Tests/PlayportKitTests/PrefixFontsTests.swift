// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import XCTest
@testable import PlayportKit

final class PrefixFontsTests: XCTestCase {
    var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("fonts-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: root) }

    /// A one-table sfnt whose `name` table holds the given (platform, encoding, language, nameID, text).
    static func font(tag: UInt32 = 0x0001_0000, names: [(Int, Int, Int, Int, String)]) -> Data {
        var out = Data()
        func u16(_ v: Int) { out.append(UInt8(v >> 8 & 0xFF)); out.append(UInt8(v & 0xFF)) }
        func u32(_ v: UInt32) { u16(Int(v >> 16)); u16(Int(v & 0xFFFF)) }
        var strings = Data(), records: [(Int, Int, Int, Int, Int, Int)] = []
        for (p, e, l, id, text) in names {
            let bytes: Data = p == 1 ? Data(text.utf8)
                : Data(text.utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 0xFF)] })
            records.append((p, e, l, id, bytes.count, strings.count))
            strings.append(bytes)
        }
        let nameOffset = 12 + 16
        u32(tag); u16(1); u16(16); u16(0); u16(0)
        u32(0x6E61_6D65); u32(0); u32(UInt32(nameOffset)); u32(UInt32(6 + records.count * 12 + strings.count))
        u16(0); u16(records.count); u16(6 + records.count * 12)
        for r in records { u16(r.0); u16(r.1); u16(r.2); u16(r.3); u16(r.4); u16(r.5) }
        out.append(strings)
        return out
    }

    func testTheNameTableGivesTheFamilyAndFullNameEnglishFirst() {
        let data = Self.font(names: [(3, 1, 0x404, 1, "思源黑體"), (3, 1, 0x409, 1, "Noto Sans TC"),
                                     (3, 1, 0x409, 4, "Noto Sans TC Regular")])
        let info = FontFileInfo.read(data)
        XCTAssertEqual(info?.kind, .trueType)
        XCTAssertEqual(info?.family, "Noto Sans TC")
        XCTAssertEqual(info?.fullName, "Noto Sans TC Regular")
        XCTAssertEqual(info?.registryName(fallback: "x"), "Noto Sans TC Regular (TrueType)")
    }

    func testAFontWithOnlyAChineseNameStillHasOne() {
        let info = FontFileInfo.read(Self.font(tag: 0x4F54_544F, names: [(3, 1, 0x404, 1, "全字庫正楷體")]))
        XCTAssertEqual(info?.kind, .openType)
        XCTAssertEqual(info?.family, "全字庫正楷體")
        XCTAssertEqual(info?.registryName(fallback: "kai"), "全字庫正楷體 (OpenType)")
    }

    func testTheTypographicFamilyWinsOverTheLegacyOne() {
        let info = FontFileInfo.read(Self.font(names: [(3, 1, 0x409, 1, "Source Han Sans TC Bold"),
                                                       (3, 1, 0x409, 16, "Source Han Sans TC")]))
        XCTAssertEqual(info?.family, "Source Han Sans TC")
    }

    func testANonFontIsRefused() throws {
        XCTAssertNil(FontFileInfo.read(Data("MZ not a font".utf8)))
        let bad = root.appendingPathComponent("readme.ttf")
        try Data("hello".utf8).write(to: bad)
        XCTAssertThrowsError(try PrefixFonts(prefix: root).add(bad)) {
            XCTAssertEqual($0 as? FontFileError, .notAFont("readme.ttf"))
        }
    }

    func testAnAddedFontIsCopiedListedRegisteredAndRemoved() throws {
        let fonts = PrefixFonts(prefix: root)
        let src = root.appendingPathComponent("NotoSansTC.ttf")
        try Self.font(names: [(3, 1, 0x409, 1, "Noto Sans TC"), (3, 1, 0x409, 4, "Noto Sans TC Regular")]).write(to: src)
        // the runtime's own font is a link and is not the player's
        try FileManager.default.createDirectory(at: fonts.folder, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: fonts.folder.appendingPathComponent("tahoma.ttf"), withDestinationURL: src)

        try fonts.add(src)
        XCTAssertEqual(fonts.list().map(\.file), ["NotoSansTC.ttf"])
        XCTAssertEqual(fonts.list().first?.label, "Noto Sans TC")
        let reg = PrefixRegistryFile(prefix: root).values(.system)
        XCTAssertEqual(reg, [PrefixRegistryValue(hive: .system, key: "Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts",
                                                 name: "Noto Sans TC Regular (TrueType)", data: .string("NotoSansTC.ttf"))])

        try fonts.remove("NotoSansTC.ttf")
        XCTAssertEqual(fonts.list(), [])
        XCTAssertThrowsError(try fonts.remove("tahoma.ttf"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: fonts.folder.appendingPathComponent("tahoma.ttf").path))
    }

    func testARuntimeFontsNameIsNotReplaced() throws {
        let fonts = PrefixFonts(prefix: root)
        let src = root.appendingPathComponent("marlett.ttf")
        try Self.font(names: [(3, 1, 0x409, 1, "Mine")]).write(to: src)
        try FileManager.default.createDirectory(at: fonts.folder, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: fonts.folder.appendingPathComponent("marlett.ttf"),
                                                   withDestinationURL: root.appendingPathComponent("elsewhere"))
        XCTAssertThrowsError(try fonts.add(src)) { XCTAssertEqual($0 as? FontFileError, .runtimeFont("marlett.ttf")) }
    }
}
