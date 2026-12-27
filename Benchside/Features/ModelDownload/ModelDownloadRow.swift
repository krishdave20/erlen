import SwiftUI

/// Under a model in Settings: gets it, shows how far it is, or deletes it.
struct ModelDownloadRow: View {
    let model: DownloadableModel
    let downloads: ModelDownloads
    @State private var isDeleting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch downloads.state(of: model) {
            case .notOffered:
                line("model.soon")
            case .absent:
                getButton(Copy.text("model.get", size))
                line("model.from")
            case .downloading(let part):
                ProgressView(value: part)
                line(part == 0 ? "model.wait" : "model.going", part.formatted(.percent.precision(.fractionLength(0))))
                Button(Copy.text("model.stop")) { downloads.stop(model) }.frame(minHeight: 44)
            case .checking:
                line("model.checking")
            case .here:
                line("model.here")
                Button(Copy.text("model.delete"), role: .destructive) { isDeleting = true }.frame(minHeight: 44)
            case .stopped(let problem):
                if let problem { line(problem.key, neededRoom) }
                getButton(Copy.text(problem == nil || problem == .lost ? "model.goOn" : "model.again"))
            }
        }
        .confirmationDialog(Copy.text("model.delete.ask"), isPresented: $isDeleting, titleVisibility: .visible) {
            Button(Copy.text("model.delete"), role: .destructive) { downloads.delete(model) }
        }
    }

    private var size: String { downloads.bytes(of: model).map(Self.text) ?? "" }
    private var neededRoom: String { downloads.bytes(of: model).map { Self.text($0 + ModelDownloads.spareBytes) } ?? "" }

    static func text(_ bytes: Int64) -> String { bytes.formatted(.byteCount(style: .file)) }

    private func getButton(_ title: String) -> some View {
        Button(title) { downloads.start(model) }.fontWeight(.semibold).frame(minHeight: 44)
    }

    private func line(_ key: String, _ value: String = "") -> some View {
        Text(Copy.text(key, value)).font(.subheadline).monospacedDigit().foregroundStyle(Look.faintInk)
    }
}

extension ModelProblem {
    var key: String {
        switch self {
        case .noRoom: "model.problem.room"
        case .wrongFile: "model.problem.wrong"
        case .notThere: "model.problem.gone"
        case .lost: "model.problem.lost"
        }
    }
}
