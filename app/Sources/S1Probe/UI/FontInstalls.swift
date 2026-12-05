// SPDX-License-Identifier: GPL-3.0-or-later
// Game page › Add a font (decision 0213): the shell opens the Files picker (touch, as Install a
// mod's), and each picked font is copied into the prefix's C:\windows\Fonts by PlayportKit's
// PrefixFonts. Every game shares the prefix, so a font is every game's; it is loaded at the next
// start of a game.

import Combine
import Foundation
import PlayportKit
import SteamClientKit
import UniformTypeIdentifiers

@MainActor
final class FontInstalls: ObservableObject {
    static let shared = FontInstalls()
    /// Add a font: the shell opens the Files picker (AppShell).
    static let requests = PassthroughSubject<Void, Never>()
    static let contentTypes: [UTType] = [.font, .data]

    @Published private(set) var busy = false
    /// The player's fonts, read again after a change.
    @Published private(set) var fonts: [PrefixFont] = []
    private var context = ""
    private var loaded = false

    var store: PrefixFonts { PrefixFonts(prefix: WineHostRuntime.shared.prefixURL) }

    /// The list, read once and after every change (each file is read for its names).
    func current() -> [PrefixFont] {
        if !loaded {
            loaded = true
            let store = store
            Task {
                let list = await Task.detached(priority: .utility) { store.list() }.value
                fonts = list
            }
        }
        return fonts
    }

    func request(context: String) {
        guard !busy else { return }
        self.context = context
        Self.requests.send(())
    }

    /// What the picker returned: each file copied in, in the order picked.
    func picked(_ urls: [URL]) {
        guard !busy, !urls.isEmpty else { return }
        busy = true
        let store = store, context = context
        Task {
            var lines: [String] = [], failed = false
            for url in urls {
                let result = await Task.detached(priority: .userInitiated) { () -> Result<PrefixFont, Error> in
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    return Result { try store.add(url) }
                }.value
                switch result {
                case let .success(f):
                    SteamUILog.logger.info("fonts", "added \(f.file): \(f.info?.family ?? "no family name"), "
                                           + "\(f.info?.faces ?? 1) face(s), \(f.bytes) bytes")
                    lines.append("\(f.label) (\(f.file))")
                case let .failure(e):
                    SteamUILog.logger.warn("fonts", "\(url.lastPathComponent) not added: \(e)")
                    lines.append("\(url.lastPathComponent): \((e as? FontFileError)?.description ?? "\(e)")")
                    failed = true
                }
            }
            fonts = await Task.detached(priority: .userInitiated) { store.list() }.value
            busy = false
            PadModal.shared.picker(title: failed ? "Some fonts were not added" : "Fonts added", context: context,
                                   note: lines.joined(separator: "\n")
                                       + "\n\nEvery game can use them from its next start. A game that drew Chinese, "
                                       + "Japanese or Korean as boxes takes a font that covers them in place of the Windows one it asks for.",
                                   options: [PadOption(id: "ok", label: "OK")], selected: "ok") { _ in }
        }
    }

    func remove(_ font: PrefixFont, context: String) {
        guard !busy else { return }
        let store = store
        do {
            try store.remove(font.file)
            SteamUILog.logger.info("fonts", "removed \(font.file)")
        } catch {
            SteamUILog.logger.warn("fonts", "\(font.file) not removed: \(error)")
            PadModal.shared.picker(title: "Remove a font", context: context, note: "\(font.file) was not removed: \(error)",
                                   options: [PadOption(id: "ok", label: "OK")], selected: "ok") { _ in }
        }
        fonts = store.list()
    }
}
