import Foundation

/// A language model the person can download. The raw values match the choices in `ErlenAI`, so one can
/// be made from the other.
enum DownloadableModel: String, CaseIterable, Identifiable, Sendable {
    case small, better

    var id: Self { self }

    /// `proof` comes from `Tools/model-facts.sh`. Without it a model is not offered.
    var file: ModelFile {
        switch self {
        case .small: ModelFile(name: "LFM2.5-1.2B-Instruct-QAD-Q4_0", repository: "LiquidAI/LFM2.5-1.2B-Instruct-GGUF", proof: nil)
        case .better: ModelFile(name: "LFM3-1.7B-QAD-Q4_0", repository: "LiquidAI/LFM3-1.7B-GGUF", proof: nil)
        }
    }
}

/// One file on Hugging Face, and how to tell that the right one arrived.
struct ModelFile: Hashable, Sendable {
    struct Proof: Hashable, Sendable {
        /// The commit in the repository. A name such as "main" could point to another file tomorrow.
        let revision: String
        let bytes: Int64
        /// Lower case hex.
        let sha256: String
    }

    /// Without the ending, the way the engine asks for it.
    let name: String
    let repository: String
    let proof: Proof?

    var fileName: String { name + ".gguf" }

    /// Nil without a proof, so nothing unchecked can be fetched.
    var url: URL? {
        proof.flatMap { URL(string: "https://huggingface.co/\(repository)/resolve/\($0.revision)/\(fileName)") }
    }
}
