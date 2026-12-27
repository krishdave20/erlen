/// What onboarding asks about the models, one question at a time: the small model, then Apple's if
/// the phone has it, then none.
struct ModelQuestions: Hashable, Sendable {
    enum Question: Hashable, Sendable {
        case small, apple
    }

    /// The raw values match the choices in `ErlenAI`.
    enum Pick: String, Hashable, Sendable {
        case small, apple, off
    }

    let hasApple: Bool
    private(set) var question: Question

    /// Nil if there is nothing to ask. Then the pick is `off`.
    init?(offersSmall: Bool, hasApple: Bool) {
        guard offersSmall || hasApple else { return nil }
        self.hasApple = hasApple
        question = offersSmall ? .small : .apple
    }

    /// Nil if there is another question.
    mutating func answer(_ isYes: Bool) -> Pick? {
        switch (question, isYes) {
        case (.small, true): return .small
        case (.apple, true): return .apple
        case (.small, false) where hasApple:
            question = .apple
            return nil
        case (.small, false), (.apple, false): return .off
        }
    }
}
