import SwiftUI

/// The step in onboarding. A yes to the small model starts the download, and onboarding goes on
/// without waiting for it.
struct ModelOffer: View {
    let downloads: ModelDownloads
    let done: (ModelQuestions.Pick) -> Void
    @State private var questions: ModelQuestions

    init(questions: ModelQuestions, downloads: ModelDownloads, done: @escaping (ModelQuestions.Pick) -> Void) {
        (self.downloads, self.done) = (downloads, done)
        _questions = State(initialValue: questions)
    }

    var body: some View {
        let name = questions.question == .small ? "small" : "apple"
        VStack(alignment: .leading, spacing: 16) {
            Text(Copy.text("model.ask.\(name)")).font(Look.title()).accessibilityAddTraits(.isHeader)
            Text(Copy.text("model.ask.\(name).body", downloads.bytes(of: .small).map(ModelDownloadRow.text) ?? ""))
            if questions.question == .small {
                Text(Copy.text("model.from")).font(.subheadline).foregroundStyle(Look.faintInk)
            }
            Button { answer(true) } label: {
                Text(Copy.text("model.ask.\(name).yes")).frame(maxWidth: .infinity)
            }
            .buttonStyle(InkButtonStyle(isProminent: true))
            Button { answer(false) } label: {
                Text(Copy.text("model.ask.no")).frame(maxWidth: .infinity, minHeight: 44)
            }
            Text(Copy.text("model.ask.without")).font(.subheadline).foregroundStyle(Look.faintInk)
        }
        .foregroundStyle(Look.ink)
    }

    private func answer(_ isYes: Bool) {
        guard let pick = questions.answer(isYes) else { return }
        if pick == .small { downloads.start(.small) }
        done(pick)
    }
}
