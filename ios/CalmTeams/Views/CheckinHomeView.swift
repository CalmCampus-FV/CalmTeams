import SwiftData
import SwiftUI

struct CheckinHomeView: View {
    let openSupport: () -> Void

    @Environment(AppSettings.self) private var settings
    @Environment(HealthModel.self) private var health
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeeklyAnswer.weekStart, order: .reverse) private var rows: [WeeklyAnswer]
    @State private var asking = false
    @State private var showResult = false
    @State private var finished = false

    private var weekStart: Date { WeeklyScoring.weekStart(for: .now) }

    private var thisWeek: WeekSummary? {
        WeeklyScoring.summaries(from: rows.map(\.stored)).first { $0.weekStart == weekStart }
    }

    var body: some View {
        NavigationStack {
            Screen(spacing: 24) {
                header
                if let summary = thisWeek { doneCard(summary) } else { startCard }
                HealthCardView()
            }
            .disclaimerFooter()
            .toolbar(.hidden, for: .navigationBar)
            .navigationTitle(settings.text(.tabCheckin))
            .navigationDestination(isPresented: $showResult) {
                if let summary = thisWeek {
                    ResultView(summary: summary, openSupport: openSupport)
                }
            }
        }
#if DEBUG
        .task { if DebugScreens.openResult, thisWeek != nil { showResult = true } }
#endif
        .fullScreenCover(isPresented: $asking, onDismiss: {
            // Show the result once the cover is gone, so the push is not lost.
            if finished { finished = false; showResult = true }
        }) {
            CheckinFlowView { answers, tags in
                _ = try? modelContext.saveWeeklyCheckin(answers, tags: tags)
                finished = true
                asking = false
            } onCancel: { asking = false }
            .environment(settings)
            .environment(health)
            .environment(\.locale, settings.language.locale)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            BrandMark(size: 40)
            Kicker(text: settings.text(.historyWeekOf,
                                       weekStart.formatted(.dateTime.day().month(.wide).locale(settings.language.locale))))
            Spacer()
        }
        .padding(.top, 8)
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(settings.text(.homeTitle))
                .font(.ccDisplay)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(settings.text(.homeLead))
                .font(.title3)
                .foregroundStyle(Color.ccMuted)
                .fixedSize(horizontal: false, vertical: true)
            Button(settings.text(.homeStart)) { asking = true }
                .buttonStyle(.ccPrimary)
                .padding(.top, 4)
        }
    }

    private func doneCard(_ summary: WeekSummary) -> some View {
        Card(fill: .ccSageWash) {
            Image(systemName: "checkmark")
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.ccOnSage)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.ccSage))
                .accessibilityHidden(true)
            Text(settings.text(.homeDoneTitle))
                .font(.ccTitle)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(settings.text(.homeDoneBody)).fixedSize(horizontal: false, vertical: true)
            Button(settings.text(.homeViewResult)) { showResult = true }
                .buttonStyle(.ccPrimary)
            Button(settings.text(.homeRedo)) { asking = true }
                .buttonStyle(.ccQuiet)
        }
    }
}
