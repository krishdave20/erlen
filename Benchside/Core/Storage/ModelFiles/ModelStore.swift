import CryptoKit
import Foundation

/// The downloaded models on this phone. They are left out of phone backups, because they can be
/// downloaded again.
struct ModelStore: Sendable {
    enum Problem: Error, Hashable, Sendable {
        /// Not the file that was asked for, or damaged on the way.
        case wrongFile
    }

    let folder: URL

    static let standard = ModelStore(folder: .applicationSupportDirectory.appending(path: "Models"))

    /// For the engine: the file in the app if there is one, or else the downloaded one.
    func find(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "gguf") ?? existing(place(name, "gguf"))
    }

    func has(_ file: ModelFile) -> Bool { existing(place(file.name, "gguf")) != nil }

    /// Nil if the phone doesn't say.
    func freeBytes() -> Int64? {
        try? URL.homeDirectory
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage
    }

    // MARK: A file that has just arrived

    /// Moves it out of the system's temporary folder, which is emptied right away. It still has to be
    /// checked with `keepWaiting`.
    func hold(_ arrived: URL, for file: ModelFile) throws {
        try makeFolder()
        try move(arrived, to: place(file.name, "arrived"))
    }

    func isWaiting(_ file: ModelFile) -> Bool { existing(place(file.name, "arrived")) != nil }

    /// Checks the size and the checksum. A wrong file is deleted. Reads the whole file, so not on the
    /// main thread.
    func keepWaiting(_ file: ModelFile) throws {
        let waiting = place(file.name, "arrived")
        guard let proof = file.proof, try Self.size(of: waiting) == proof.bytes, try Self.sha256(of: waiting) == proof.sha256 else {
            try? FileManager.default.removeItem(at: waiting)
            throw Problem.wrongFile
        }
        var kept = place(file.name, "gguf")
        try move(waiting, to: kept)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try kept.setResourceValues(values)
    }

    func delete(_ file: ModelFile) throws {
        for ending in ["gguf", "arrived", "resume"] {
            if let url = existing(place(file.name, ending)) { try FileManager.default.removeItem(at: url) }
        }
    }

    // MARK: Going on after a stop

    /// What the system needs to go on with a download. Nil forgets it.
    func save(resume data: Data?, for file: ModelFile) {
        let url = place(file.name, "resume")
        guard let data else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        // Losing this only means starting from the beginning.
        try? makeFolder()
        try? data.write(to: url, options: .atomic)
    }

    func resumeData(for file: ModelFile) -> Data? { try? Data(contentsOf: place(file.name, "resume")) }

    // MARK: Files

    private func place(_ name: String, _ ending: String) -> URL { folder.appending(path: "\(name).\(ending)") }

    private func existing(_ url: URL) -> URL? { FileManager.default.fileExists(atPath: url.path) ? url : nil }

    private func makeFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var marked = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try marked.setResourceValues(values)
    }

    private func move(_ from: URL, to: URL) throws {
        if let old = existing(to) { try FileManager.default.removeItem(at: old) }
        try FileManager.default.moveItem(at: from, to: to)
    }

    private static func size(of url: URL) throws -> Int64? {
        (try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value
    }

    /// In pieces, because a whole model does not fit in memory.
    static func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hash = SHA256()
        // Each piece is freed before the next one is read.
        while try autoreleasepool(invoking: {
            guard let piece = try handle.read(upToCount: 4_194_304), !piece.isEmpty else { return false }
            hash.update(data: piece)
            return true
        }) {}
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
