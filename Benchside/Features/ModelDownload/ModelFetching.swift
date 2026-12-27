import Foundation

enum ModelProblem: Error, Hashable, Sendable {
    case noRoom, wrongFile
    /// The server answered, but not with the file.
    case notThere
    /// The connection broke off. What is here so far is usually kept.
    case lost
}

enum FetchEvent: Sendable {
    /// From 0 to 1.
    case progress(DownloadableModel, Double)
    /// The file is in the store and has to be checked.
    case arrived(DownloadableModel)
    /// The problem is nil if the person stopped it.
    case stopped(DownloadableModel, resume: Data?, ModelProblem?)
}

/// Gets a file from the network. Tests use one without a network.
@MainActor protocol ModelFetching: AnyObject {
    var onEvent: ((FetchEvent) -> Void)? { get set }
    func start(_ model: DownloadableModel, from url: URL, resume: Data?)
    func stop(_ model: DownloadableModel)
    /// Downloads that went on while the app was closed.
    func underWay() async -> [DownloadableModel]
}
