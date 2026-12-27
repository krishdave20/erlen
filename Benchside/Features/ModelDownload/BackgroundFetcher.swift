import Foundation

/// The only code in the app that uses the network. It asks Hugging Face for a model file the person
/// chose, and sends nothing about them.
///
/// iOS runs the download itself, so it goes on with the phone locked or the app closed.
@MainActor final class BackgroundFetcher: ModelFetching {
    var onEvent: ((FetchEvent) -> Void)?

    private let session: URLSession

    init(store: ModelStore = .standard) {
        let (events, sender) = AsyncStream.makeStream(of: FetchEvent.self)
        let setup = URLSessionConfiguration.background(withIdentifier: "dev.benchside.models")
        setup.allowsCellularAccess = false
        setup.isDiscretionary = false
        setup.httpCookieStorage = nil
        setup.httpShouldSetCookies = false
        setup.urlCredentialStorage = nil
        setup.urlCache = nil
        // The usual one names the versions of the app and of iOS.
        setup.httpAdditionalHeaders = ["User-Agent": "Erlen"]
        session = URLSession(configuration: setup, delegate: Listener(store: store, sender: sender), delegateQueue: nil)
        // The system calls the listener on a thread of its own. The stream brings the events here in order.
        Task { [weak self] in
            for await event in events { self?.onEvent?(event) }
        }
    }

    func start(_ model: DownloadableModel, from url: URL, resume: Data?) {
        let task = resume.map { session.downloadTask(withResumeData: $0) } ?? session.downloadTask(with: url)
        task.taskDescription = model.rawValue
        task.resume()
    }

    func stop(_ model: DownloadableModel) {
        Task {
            for task in await session.allTasks where task.taskDescription == model.rawValue {
                // The listener gets the resume data with the error, so it is not needed here.
                (task as? URLSessionDownloadTask)?.cancel(byProducingResumeData: { _ in })
            }
        }
    }

    func underWay() async -> [DownloadableModel] {
        await session.allTasks.compactMap { $0.taskDescription.flatMap(DownloadableModel.init) }
    }
}

/// Hears from the system on a background thread, so it only holds things that are safe there.
private final class Listener: NSObject, URLSessionDownloadDelegate {
    private let store: ModelStore
    private let sender: AsyncStream<FetchEvent>.Continuation

    init(store: ModelStore, sender: AsyncStream<FetchEvent>.Continuation) {
        (self.store, self.sender) = (store, sender)
    }

    func urlSession(
        _ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64
    ) {
        guard let model = Self.model(of: downloadTask) else { return }
        // The server doesn't always say how big the file is.
        let total = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : model.file.proof?.bytes ?? 0
        guard total > 0 else { return }
        sender.yield(.progress(model, min(1, Double(totalBytesWritten) / Double(total))))
    }

    /// The file is gone as soon as this returns, so it is moved here and checked later.
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let model = Self.model(of: downloadTask) else { return }
        guard let status = (downloadTask.response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) else {
            sender.yield(.stopped(model, resume: nil, .notThere))
            return
        }
        do {
            try store.hold(location, for: model.file)
            sender.yield(.arrived(model))
        } catch {
            sender.yield(.stopped(model, resume: nil, Self.problem(error)))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        // Without an error, the file has already been handled above.
        guard let error, let model = Self.model(of: task) else { return }
        let resume = (error as NSError).userInfo[NSURLSessionDownloadTaskResumeData] as? Data
        let wasStopped = (error as? URLError)?.code == .cancelled
        sender.yield(.stopped(model, resume: resume, wasStopped ? nil : Self.problem(error)))
    }

    private static func model(of task: URLSessionTask) -> DownloadableModel? {
        task.taskDescription.flatMap(DownloadableModel.init)
    }

    private static func problem(_ error: any Error) -> ModelProblem {
        if (error as? CocoaError)?.code == .fileWriteOutOfSpace || (error as? URLError)?.code == .cannotWriteToFile { return .noRoom }
        return .lost
    }
}
