import Foundation
import Observation

/// What is on the phone, what is on its way, and what can be done about it.
@MainActor @Observable final class ModelDownloads {
    enum State: Hashable, Sendable {
        /// The app doesn't know the exact file yet, so there is nothing to offer.
        case notOffered
        case absent
        /// From 0 to 1. At 0 it may still be waiting for Wi-Fi.
        case downloading(Double)
        case checking
        case here
        /// Stopped by the person, or by a problem.
        case stopped(ModelProblem?)
    }

    /// Runs when a model can be used, so the engine can load it.
    @ObservationIgnored var onArrival: ((DownloadableModel) -> Void)?
    /// Tests wait for these.
    @ObservationIgnored private(set) var checks: [DownloadableModel: Task<Void, Never>] = [:]

    private var states: [DownloadableModel: State] = [:]
    @ObservationIgnored private let store: ModelStore
    @ObservationIgnored private let fetcher: any ModelFetching
    @ObservationIgnored private let fileOf: (DownloadableModel) -> ModelFile
    @ObservationIgnored private let freeBytes: () -> Int64?
    /// Left free next to the model, so the phone still works.
    static let spareBytes: Int64 = 300_000_000

    init(
        store: ModelStore = .standard, fetcher: any ModelFetching, file: @escaping (DownloadableModel) -> ModelFile = { $0.file },
        freeBytes: (() -> Int64?)? = nil
    ) {
        (self.store, self.fetcher, self.fileOf) = (store, fetcher, file)
        self.freeBytes = freeBytes ?? { store.freeBytes() }
        for model in DownloadableModel.allCases { states[model] = resting(model) }
        fetcher.onEvent = { [weak self] in self?.hear($0) }
    }

    func state(of model: DownloadableModel) -> State { states[model] ?? .notOffered }

    func bytes(of model: DownloadableModel) -> Int64? { fileOf(model).proof?.bytes }

    /// Once at launch: picks up what went on or arrived while the app was closed.
    func catchUp() async {
        for model in DownloadableModel.allCases where store.isWaiting(fileOf(model)) { check(model) }
        for model in await fetcher.underWay() {
            switch state(of: model) {
            case .absent, .stopped: states[model] = .downloading(0)
            case .notOffered, .downloading, .checking, .here: break
            }
        }
    }

    func start(_ model: DownloadableModel) {
        switch state(of: model) {
        case .notOffered, .downloading, .checking, .here: return
        case .absent, .stopped: break
        }
        let file = fileOf(model)
        guard let url = file.url, let proof = file.proof else { return }
        if let free = freeBytes(), free < proof.bytes + Self.spareBytes {
            states[model] = .stopped(.noRoom)
            return
        }
        states[model] = .downloading(0)
        fetcher.start(model, from: url, resume: store.resumeData(for: file))
        // It can be used only once. If this stops again, there will be a new one.
        store.save(resume: nil, for: file)
    }

    func stop(_ model: DownloadableModel) {
        guard case .downloading = state(of: model) else { return }
        fetcher.stop(model)
    }

    func delete(_ model: DownloadableModel) {
        guard state(of: model) == .here else { return }
        try? store.delete(fileOf(model))
        states[model] = resting(model)
    }

    private func hear(_ event: FetchEvent) {
        switch event {
        case .progress(let model, let part):
            // The system reports many times a second. The screen needs whole percents.
            if case .downloading(let shown) = state(of: model), part < 1, abs(part - shown) < 0.01 { return }
            states[model] = .downloading(part)
        case .arrived(let model):
            check(model)
        case .stopped(let model, let resume, let problem):
            store.save(resume: resume, for: fileOf(model))
            states[model] = .stopped(problem)
        }
    }

    private func check(_ model: DownloadableModel) {
        guard state(of: model) != .checking else { return }
        states[model] = .checking
        let (store, file) = (store, fileOf(model))
        checks[model] = Task {
            // Reading a whole model takes seconds, so it happens off the main thread.
            let problem = await Task.detached { () -> ModelProblem? in
                do {
                    try store.keepWaiting(file)
                    return nil
                } catch {
                    return error is ModelStore.Problem ? .wrongFile : .lost
                }
            }.value
            if let problem {
                states[model] = .stopped(problem)
            } else {
                states[model] = .here
                onArrival?(model)
            }
        }
    }

    /// The state with nothing going on.
    private func resting(_ model: DownloadableModel) -> State {
        let file = fileOf(model)
        if store.has(file) { return .here }
        if file.url == nil { return .notOffered }
        return store.resumeData(for: file) == nil ? .absent : .stopped(nil)
    }
}
