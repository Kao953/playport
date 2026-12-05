// SPDX-License-Identifier: GPL-3.0-or-later
// Fonts a player adds to the prefix (decision 0213): copied into C:\windows\Fonts, which win32u
// scans at every start of the runtime, so GDI finds them under their own family names and
// decision 0187's fallback takes one that covers Chinese, Japanese or Korean for the faces the
// prefix lacks. Each is also named in the Fonts key, through which DirectWrite finds a face.
// Every game shares the prefix, so a font added on one game's page is every game's.
//
// The runtime's own fonts in that folder are links (wine_host.c link_fonts); a player's are
// plain files, which is how the two are told apart.

import Foundation

public enum FontFileError: Error, Equatable, CustomStringConvertible {
    case notAFont(String)
    case runtimeFont(String)

    public var description: String {
        switch self {
        case let .notAFont(name): "\(name) is not a TrueType or OpenType font (.ttf, .otf, .ttc)"
        case let .runtimeFont(name): "\(name) is one of Playport's own fonts"
        }
    }
}

/// What a font file holds, read from its header and its first face's `name` table.
public struct FontFileInfo: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case trueType, openType, collection }

    public var kind: Kind
    /// The first face's family (name ID 16, else 1), nil when the table names none.
    public var family: String?
    /// The first face's full name (name ID 4), nil when the table names none.
    public var fullName: String?
    /// Faces in the file: 1, or a collection's count.
    public var faces: Int

    /// The Fonts key's value name, as Windows writes it: `Full Name (TrueType)` (OpenType for CFF outlines).
    public func registryName(fallback: String) -> String {
        let name = fullName ?? family ?? fallback
        return name + (kind == .openType ? " (OpenType)" : " (TrueType)")
    }

    /// Reads a font file's header and names; nil when it is not a TrueType, OpenType or collection file.
    public static func read(_ data: Data) -> FontFileInfo? {
        let bytes = [UInt8](data)
        func u16(_ o: Int) -> Int? { o + 2 <= bytes.count ? Int(bytes[o]) << 8 | Int(bytes[o + 1]) : nil }
        func u32(_ o: Int) -> Int? {
            guard let hi = u16(o), let lo = u16(o + 2) else { return nil }
            return hi << 16 | lo
        }
        guard let tag = u32(0) else { return nil }
        var kind: Kind, face = 0, faces = 1
        switch tag {
        case 0x0001_0000, 0x7472_7565: kind = .trueType      // 1.0, 'true'
        case 0x4F54_544F: kind = .openType                   // 'OTTO'
        case 0x7474_6366:                                    // 'ttcf'
            guard let n = u32(8), n > 0, let first = u32(12) else { return nil }
            kind = .collection; face = first; faces = n
        default: return nil
        }
        guard let tables = u16(face + 4) else { return nil }
        var family: String?, typographic: String?, full: String?
        for t in 0..<tables {
            let rec = face + 12 + t * 16
            guard let tableTag = u32(rec), let off = u32(rec + 8) else { return nil }
            guard tableTag == 0x6E61_6D65 else { continue }  // 'name'
            guard let count = u16(off + 2), let strings = u16(off + 4) else { break }
            for i in 0..<count {
                let r = off + 6 + i * 12
                guard let platform = u16(r), let encoding = u16(r + 2), let language = u16(r + 4),
                      let nameID = u16(r + 6), let length = u16(r + 8), let at = u16(r + 10) else { break }
                let start = off + strings + at
                guard start + length <= bytes.count, [1, 4, 16].contains(nameID) else { continue }
                let raw = Array(bytes[start..<start + length])
                let text: String?
                if platform == 3 || platform == 0 {          // Windows / Unicode: UTF-16BE
                    // English (0x409) wins; another language only fills a name still missing.
                    guard platform == 0 || encoding == 1 || encoding == 10 else { continue }
                    var units: [UInt16] = []
                    for k in stride(from: 0, to: raw.count - 1, by: 2) { units.append(UInt16(raw[k]) << 8 | UInt16(raw[k + 1])) }
                    text = String(decoding: units, as: UTF16.self)
                    if language != 0x409, platform == 3 {
                        switch nameID {
                        case 1 where family == nil: family = text
                        case 4 where full == nil: full = text
                        case 16 where typographic == nil: typographic = text
                        default: break
                        }
                        continue
                    }
                } else if platform == 1, encoding == 0 {     // Macintosh Roman
                    text = String(bytes: raw, encoding: .macOSRoman)
                    if nameID == 1, family != nil { continue }
                    if nameID == 4, full != nil { continue }
                    if nameID == 16, typographic != nil { continue }
                } else { continue }
                guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else { continue }
                switch nameID {
                case 1: family = text
                case 4: full = text
                default: typographic = text
                }
            }
            break
        }
        return FontFileInfo(kind: kind, family: typographic ?? family, fullName: full, faces: faces)
    }
}

/// A font the player added.
public struct PrefixFont: Equatable, Sendable {
    /// Its file in the Fonts folder.
    public var file: String
    public var info: FontFileInfo?
    public var bytes: Int

    /// What the page shows: the family, else the file name.
    public var label: String { info?.family ?? file }
}

public struct PrefixFonts: Sendable {
    public let prefix: URL

    public init(prefix: URL) {
        self.prefix = prefix
    }

    /// `drive_c/windows/fonts`, as wine_host.c link_fonts creates it.
    public var folder: URL { prefix.appendingPathComponent("drive_c/windows/fonts", isDirectory: true) }

    static let fontsKey = "Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts"
    static let extensions: Set<String> = ["ttf", "otf", "ttc", "otc"]

    /// The player's fonts (plain files with a font's extension; the runtime's are links), by name.
    public func list() -> [PrefixFont] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: folder.path) else { return [] }
        return names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.compactMap { name in
            guard Self.extensions.contains((name as NSString).pathExtension.lowercased()) else { return nil }
            let url = folder.appendingPathComponent(name)
            guard let attrs = try? fm.attributesOfItem(atPath: url.path),
                  attrs[.type] as? FileAttributeType == .typeRegular else { return nil }
            let head = (try? FileHandle(forReadingFrom: url)).flatMap { h -> Data? in
                defer { try? h.close() }
                return try? h.readToEnd()
            }
            return PrefixFont(file: name, info: head.flatMap(FontFileInfo.read),
                              bytes: (attrs[.size] as? NSNumber)?.intValue ?? 0)
        }
    }

    /// Copies a font into the folder under its own file name (a player's font of that name is
    /// replaced) and names it in the Fonts key. Refuses a file that is not a font, and a name one
    /// of the runtime's links holds.
    @discardableResult
    public func add(_ source: URL) throws -> PrefixFont {
        let name = source.lastPathComponent
        let data = try Data(contentsOf: source)
        guard let info = FontFileInfo.read(data) else { throw FontFileError.notAFont(name) }
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        var file = name
        if !Self.extensions.contains((name as NSString).pathExtension.lowercased()) {
            file += info.kind == .collection ? ".ttc" : info.kind == .openType ? ".otf" : ".ttf"
        }
        let dest = folder.appendingPathComponent(file)
        if let attrs = try? fm.attributesOfItem(atPath: dest.path), attrs[.type] as? FileAttributeType == .typeSymbolicLink {
            throw FontFileError.runtimeFont(file)
        }
        try data.write(to: dest, options: .atomic)
        try PrefixRegistryFile(prefix: prefix).add([PrefixRegistryValue(
            hive: .system, key: Self.fontsKey, name: info.registryName(fallback: (file as NSString).deletingPathExtension),
            data: .string(file))])
        return PrefixFont(file: file, info: info, bytes: data.count)
    }

    /// Deletes a player's font. Its Fonts value stays in the hive (top-up never removes one), naming
    /// a file that is gone, which DirectWrite skips.
    public func remove(_ file: String) throws {
        let url = folder.appendingPathComponent((file as NSString).lastPathComponent)
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attrs[.type] as? FileAttributeType == .typeRegular else { throw FontFileError.runtimeFont(file) }
        try FileManager.default.removeItem(at: url)
    }
}
