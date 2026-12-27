import Foundation
import Testing

@testable import Benchside

/// A pretend model of a few bytes, in a folder of its own.
struct PretendModel {
    let store = ModelStore(folder: .temporaryDirectory.appending(path: "models-\(UUID().uuidString)"))
    let content = Data("hello".utf8)
    /// The checksum of "hello", from `printf hello | shasum -a 256`.
    static let sha256 = "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"

    func file(_ model: DownloadableModel, bytes: Int64 = 5, sha256: String = Self.sha256) -> ModelFile {
        ModelFile(name: "pretend-\(model.rawValue)", repository: "someone/pretend", proof: .init(revision: "abc123", bytes: bytes, sha256: sha256))
    }

    /// As the system leaves it: a file with a random name in the temporary folder.
    func arrive(_ data: Data? = nil) throws -> URL {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try (data ?? content).write(to: url)
        return url
    }

    func cleanUp() { try? FileManager.default.removeItem(at: store.folder) }
}

@Suite struct ModelStoreTests {
    let pretend = PretendModel()

    @Test func theRightFileIsKept() throws {
        defer { pretend.cleanUp() }
        let file = pretend.file(.small)
        try pretend.store.hold(pretend.arrive(), for: file)
        #expect(pretend.store.isWaiting(file))
        #expect(!pretend.store.has(file), "Nothing can use it before it is checked.")
        try pretend.store.keepWaiting(file)
        #expect(!pretend.store.isWaiting(file))
        let url = try #require(pretend.store.find(file.name))
        #expect(try Data(contentsOf: url) == pretend.content)
        #expect(try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test func aFileWithOtherContentIsDeleted() throws {
        defer { pretend.cleanUp() }
        let file = pretend.file(.small)
        // As long as the right one, so only the checksum can tell.
        try pretend.store.hold(pretend.arrive(Data("jello".utf8)), for: file)
        #expect(throws: ModelStore.Problem.wrongFile) { try pretend.store.keepWaiting(file) }
        #expect(!pretend.store.has(file))
        #expect(!pretend.store.isWaiting(file))
    }

    @Test func aFileOfTheWrongSizeIsDeleted() throws {
        defer { pretend.cleanUp() }
        let file = pretend.file(.small, bytes: 6)
        try pretend.store.hold(pretend.arrive(), for: file)
        #expect(throws: ModelStore.Problem.wrongFile) { try pretend.store.keepWaiting(file) }
        #expect(!pretend.store.has(file))
    }

    @Test func deletingLeavesNothing() throws {
        defer { pretend.cleanUp() }
        let file = pretend.file(.small)
        try pretend.store.hold(pretend.arrive(), for: file)
        try pretend.store.keepWaiting(file)
        pretend.store.save(resume: Data([1]), for: file)
        try pretend.store.delete(file)
        #expect(try FileManager.default.contentsOfDirectory(atPath: pretend.store.folder.path).isEmpty)
    }

    @Test func theAddressNamesOneExactFile() {
        #expect(pretend.file(.small).url?.absoluteString == "https://huggingface.co/someone/pretend/resolve/abc123/pretend-small.gguf")
        #expect(ModelFile(name: "a", repository: "b/c", proof: nil).url == nil)
    }

    /// Whoever fills in the facts may miss a letter.
    @Test(arguments: DownloadableModel.allCases) func theFactsLookRight(model: DownloadableModel) {
        guard let proof = model.file.proof else { return }
        let hex = Set("0123456789abcdef")
        #expect(proof.sha256.count == 64 && proof.sha256.allSatisfy(hex.contains))
        #expect(proof.revision.count == 40 && proof.revision.allSatisfy(hex.contains))
        #expect(proof.bytes > 100_000_000)
    }
}
