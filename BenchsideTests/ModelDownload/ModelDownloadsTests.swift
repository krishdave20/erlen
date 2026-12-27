import Foundation
import Testing

@testable import Benchside

/// Remembers what it was asked. It never touches the network.
@MainActor private final class PretendFetcher: ModelFetching {
    var onEvent: ((FetchEvent) -> Void)?
    var started: [(model: DownloadableModel, url: URL, resume: Data?)] = []
    var stopped: [DownloadableModel] = []
    var going: [DownloadableModel] = []

    func start(_ model: DownloadableModel, from url: URL, resume: Data?) { started.append((model, url, resume)) }
    func stop(_ model: DownloadableModel) { stopped.append(model) }
    func underWay() async -> [DownloadableModel] { going }
}

@MainActor @Suite struct ModelDownloadsTests {
    private let pretend = PretendModel()
    private let fetcher = PretendFetcher()

    private func make(bytes: Int64 = 5, free: Int64? = nil) -> ModelDownloads {
        let pretend = pretend
        return ModelDownloads(store: pretend.store, fetcher: fetcher, file: { pretend.file($0, bytes: bytes) }, freeBytes: { free })
    }

    @Test func nothingIsFetchedWithoutATap() async {
        let downloads = make()
        await downloads.catchUp()
        #expect(fetcher.started.isEmpty)
        #expect(downloads.state(of: .small) == .absent)
    }

    @Test func aDownloadArrivesAndCanBeDeleted() async throws {
        defer { pretend.cleanUp() }
        let downloads = make()
        var arrived: [DownloadableModel] = []
        downloads.onArrival = { arrived.append($0) }
        downloads.start(.small)
        downloads.start(.small)
        #expect(fetcher.started.count == 1, "A second tap starts nothing.")
        fetcher.onEvent?(.progress(.small, 0.5))
        #expect(downloads.state(of: .small) == .downloading(0.5))
        try pretend.store.hold(pretend.arrive(), for: pretend.file(.small))
        fetcher.onEvent?(.arrived(.small))
        #expect(downloads.state(of: .small) == .checking)
        await downloads.checks[.small]?.value
        #expect(downloads.state(of: .small) == .here)
        #expect(arrived == [.small])
        #expect(downloads.state(of: .better) == .absent)
        downloads.delete(.small)
        #expect(downloads.state(of: .small) == .absent)
    }

    @Test func aDamagedFileIsNotUsed() async throws {
        defer { pretend.cleanUp() }
        let downloads = make()
        downloads.start(.small)
        try pretend.store.hold(pretend.arrive(Data("jello".utf8)), for: pretend.file(.small))
        fetcher.onEvent?(.arrived(.small))
        await downloads.checks[.small]?.value
        #expect(downloads.state(of: .small) == .stopped(.wrongFile))
    }

    @Test func itGoesOnWhereItStopped() {
        defer { pretend.cleanUp() }
        let first = make()
        first.start(.better)
        first.stop(.better)
        #expect(fetcher.stopped == [.better])
        fetcher.onEvent?(.stopped(.better, resume: Data([7]), nil))
        #expect(first.state(of: .better) == .stopped(nil))
        // The app was closed in between.
        let second = make()
        #expect(second.state(of: .better) == .stopped(nil))
        second.start(.better)
        #expect(fetcher.started.last?.resume == Data([7]))
        #expect(pretend.store.resumeData(for: pretend.file(.better)) == nil, "It works only once.")
    }

    @Test func itSaysSoWhenThereIsNoRoom() {
        let downloads = make(free: ModelDownloads.spareBytes)
        downloads.start(.small)
        #expect(downloads.state(of: .small) == .stopped(.noRoom))
        #expect(fetcher.started.isEmpty)
    }

    @Test func aModelWithoutFactsIsNotOffered() {
        let store = pretend.store
        let downloads = ModelDownloads(store: store, fetcher: fetcher, file: { ModelFile(name: $0.rawValue, repository: "a/b", proof: nil) })
        downloads.start(.small)
        #expect(downloads.state(of: .small) == .notOffered)
        #expect(fetcher.started.isEmpty)
    }

    @Test func itCatchesUpAfterTheAppWasClosed() async throws {
        defer { pretend.cleanUp() }
        try pretend.store.hold(pretend.arrive(), for: pretend.file(.small))
        fetcher.going = [.better]
        let downloads = make()
        await downloads.catchUp()
        await downloads.checks[.small]?.value
        #expect(downloads.state(of: .small) == .here)
        #expect(downloads.state(of: .better) == .downloading(0))
    }

    // MARK: What onboarding asks

    private func check(_ questions: inout ModelQuestions, _ isYes: Bool, _ expected: ModelQuestions.Pick?) {
        let pick = questions.answer(isYes)
        #expect(pick == expected)
    }

    @Test func smallFirstThenApplesThenNone() throws {
        var questions = try #require(ModelQuestions(offersSmall: true, hasApple: true))
        #expect(questions.question == .small)
        check(&questions, false, nil)
        #expect(questions.question == .apple)
        check(&questions, false, .off)
    }

    @Test func aYesEndsTheQuestions() throws {
        var questions = try #require(ModelQuestions(offersSmall: true, hasApple: true))
        check(&questions, true, .small)
        var other = try #require(ModelQuestions(offersSmall: false, hasApple: true))
        check(&other, true, .apple)
    }

    @Test func applesIsNotOfferedWhereThePhoneLacksIt() throws {
        var questions = try #require(ModelQuestions(offersSmall: true, hasApple: false))
        check(&questions, false, .off)
        #expect(ModelQuestions(offersSmall: false, hasApple: false) == nil)
    }

    /// These are saved as the person's choice.
    @Test func theNamesMatchTheSavedChoices() {
        #expect(DownloadableModel.allCases.map(\.rawValue) == ["small", "better"])
        #expect([ModelQuestions.Pick.small, .apple, .off].map(\.rawValue) == ["small", "apple", "off"])
    }
}
