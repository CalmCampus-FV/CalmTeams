import SwiftUI

/// One question at a time, full screen. Yes, No or skip; every question can be skipped. After the
/// four questions comes one optional step to mark what shaped the week. It is not a question and
/// never part of the result.
struct CheckinFlowView: View {
    let onFinish: ([String: WeeklyResponse], Set<WeekTag>) -> Void
    let onCancel: () -> Void
    /// Debug screens only: open on the optional last step.
    var startOnTags = false

    @Environment(AppSettings.self) private var settings
    @State private var index = 0
    @State private var answers: [String: WeeklyResponse] = [:]
    /// The optional last step, after the four questions.
    @State private var onTagsStep = false
    @State private var tags: Set<WeekTag> = []
    /// Set once the week is saved, so a quick second tap cannot save it twice.
    @State private var finished = false

    private let questions = WeeklyQuestions.all

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topBar
            if onTagsStep { tagsStep } else { questionStep(questions[index]) }
        }
        .foregroundStyle(Color.ccInk)
        .background(Color.ccPaper.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: index)
        .disclaimerFooter()
        .onAppear {
            if startOnTags { index = questions.count - 1; onTagsStep = true }
        }
    }

    @ViewBuilder
    private func questionStep(_ question: WeeklyQuestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Kicker(text: settings.text(.checkinHeading), color: .ccSage)
                Text(settings.text(WeeklyQuestions.prompt(question.id)))
                    .font(.ccTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.padding)
            .padding(.top, 40)
            .id(question.id)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
        }
        .scrollBounceBehavior(.basedOnSize)
        VStack(spacing: 12) {
            answerButton(.yes, question)
            answerButton(.no, question)
            Button(settings.text(.skip)) { record(.skipped, for: question) }
                .buttonStyle(.ccQuiet)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.bottom, 8)
    }

    private var tagsStep: some View {
        Group {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Kicker(text: settings.text(.checkinHeading), color: .ccSage)
                    Text(settings.text(.tagsTitle))
                        .font(.ccTitle)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(settings.text(.tagsLead))
                        .foregroundStyle(Color.ccMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 10) {
                        ForEach(WeekTag.allCases) { tag in
                            TagToggle(tag: tag, selected: tags.contains(tag)) {
                                tags = WeekTag.toggling(tag, in: tags)
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.padding)
                .padding(.top, 24)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            VStack(spacing: 12) {
                Button(settings.text(.tagsDone)) { finish(with: tags) }
                    .buttonStyle(.ccPrimary)
                    .disabled(tags.isEmpty)
                Button(settings.text(.tagsSkip)) { finish(with: []) }
                    .buttonStyle(.ccQuiet)
            }
            .padding(.horizontal, Theme.padding)
            .padding(.bottom, 8)
        }
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { goBack() } label: {
                    Image(systemName: index == 0 ? "xmark" : "chevron.left")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.ccCard))
                        .overlay(Circle().strokeBorder(Color.ccLine))
                }
                .accessibilityLabel(settings.text(.back))
                Spacer()
                Text(onTagsStep ? settings.text(.tagsOptional) : settings.text(.progress, index + 1, questions.count))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.ccMuted)
                    .monospacedDigit()
            }
            HStack(spacing: 6) {
                ForEach(questions.indices, id: \.self) { step in
                    Capsule()
                        .fill(step <= index || onTagsStep ? Color.ccSage : Color.ccLine)
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)
            .animation(.easeInOut(duration: 0.25), value: index)
            .animation(.easeInOut(duration: 0.25), value: onTagsStep)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.top, 8)
    }

    private func answerButton(_ response: WeeklyResponse, _ question: WeeklyQuestion) -> some View {
        let selected = answers[question.id] == response
        return Button { record(response, for: question) } label: {
            Text(settings.text(response == .yes ? .yes : .no))
        }
        .buttonStyle(AnswerButtonStyle(selected: selected))
    }

    private func record(_ response: WeeklyResponse, for question: WeeklyQuestion) {
        // Ignore taps on a question that is already sliding away.
        guard !finished, !onTagsStep, question.id == questions[index].id else { return }
        answers[question.id] = response
        if index + 1 < questions.count {
            withAnimation(.easeInOut(duration: 0.3)) { index += 1 }
        } else {
            withAnimation(.easeInOut(duration: 0.3)) { onTagsStep = true }
        }
    }

    private func finish(with tags: Set<WeekTag>) {
        guard !finished else { return }
        finished = true
        onFinish(answers, tags)
    }

    private func goBack() {
        guard !finished else { return }
        if onTagsStep {
            withAnimation(.easeInOut(duration: 0.3)) { onTagsStep = false }
        } else if index > 0 {
            withAnimation(.easeInOut(duration: 0.3)) { index -= 1 }
        } else {
            onCancel()
        }
    }
}

/// One mark of what shaped the week: a full-width toggle, read as selected or not by VoiceOver.
private struct TagToggle: View {
    let tag: WeekTag
    let selected: Bool
    let toggle: () -> Void
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                Image(systemName: tag.symbol).frame(width: 24).accessibilityHidden(true)
                Text(settings.text(tag.label)).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .accessibilityHidden(true)
            }
            .font(.body.weight(.medium))
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .foregroundStyle(selected ? Color.ccOnSage : Color.ccInk)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(selected ? Color.ccSage : Color.ccCard))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(selected ? Color.clear : Color.ccLine, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A large answer card. Yes and No look the same: neither is the "right" answer.
private struct AnswerButtonStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ccTitle3)
            .frame(maxWidth: .infinity, minHeight: 64)
            .foregroundStyle(selected || configuration.isPressed ? Color.ccOnSage : Color.ccInk)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(selected || configuration.isPressed ? Color.ccSage : Color.ccCard))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(selected ? Color.clear : Color.ccLine, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
