#if DEBUG
import SwiftUI
import SwiftData

/// Debug builds only, for looking at screens in the simulator without tapping. Never part of a
/// Release (TestFlight or App Store) build, so no example data can reach the product.
/// Launch arguments: -ccScreen flow|tags|result|resultcare|health|healthstep, -ccTab checkin|weeks|support|about, -ccExampleWeeks YES,
/// -ccExampleHealth YES, -ccScroll center|bottom. Settings can be set too, for example -settings.country US.
enum DebugScreens {
    private static var defaults: UserDefaults { .standard }

    static var tab: RootView.Tab? {
        switch defaults.string(forKey: "ccTab") {
        case "checkin": .checkin
        case "weeks": .weeks
        case "support": .support
        case "about": .about
        default: nil
        }
    }

    static var exampleHealth: Bool { defaults.bool(forKey: "ccExampleHealth") }

    /// -ccOpenResult YES opens this week's result from the home screen, as "See my result" does.
    static var openResult: Bool { defaults.bool(forKey: "ccOpenResult") }

    /// -ccScroll center|bottom opens scrolling screens there, for screenshots of long screens.
    static var scrollAnchor: UnitPoint {
        switch defaults.string(forKey: "ccScroll") {
        case "center": .center
        case "bottom": .bottom
        default: .top
        }
    }

    /// -ccScreen flow|result|health|healthstep opens that screen on its own.
    static var screen: String? { defaults.string(forKey: "ccScreen") }

    @MainActor static func addExampleWeeks(to context: ModelContext) {
        guard defaults.bool(forKey: "ccExampleWeeks"),
              (try? context.fetchCount(FetchDescriptor<WeeklyAnswer>())) == 0 else { return }
        let weeks: [[String: WeeklyResponse]] = [
            ["sleep": .yes, "planning": .no, "energy": .yes, "connection": .no],
            ["sleep": .no, "planning": .no, "energy": .no, "connection": .no],
            ["sleep": .yes, "planning": .skipped, "energy": .no, "connection": .no],
            ["sleep": .yes, "planning": .yes, "energy": .yes, "connection": .no],
        ]
        let tags: [Set<WeekTag>] = [[.exams], [.nothing], [.travelled, .social], [.exams, .ill]]
        for (back, answers) in weeks.enumerated() {
            let date = Calendar.current.date(byAdding: .day, value: -7 * back, to: .now) ?? .now
            _ = try? context.saveWeeklyCheckin(answers, tags: tags[back % tags.count], on: date)
        }
    }
}

/// Debug builds only: four weeks of example Apple Health values for every type.
struct ExampleHealthSignals: HealthSignalProvider {
    var isAvailable: Bool { true }
    func needsAuthorizationRequest() async -> Bool { false }
    func requestAccess() async {}
    func dailySummaries(days: Int) async -> [HealthDay] {
        let today = Calendar.current.startOfDay(for: .now)
        return (1...days).map { back in
            let thisWeek = back <= 7
            let wiggle = Double(back % 3) * 0.04
            return HealthDay(day: Calendar.current.date(byAdding: .day, value: -back, to: today)!, values: [
                .sleep: (thisWeek ? 6.3 : 7.4) + wiggle,
                .sleepRegularity: (thisWeek ? 55 : 35) + wiggle * 100,
                .steps: (thisWeek ? 9100 : 7600) * (1 + wiggle),
                .stateOfMind: thisWeek ? 0.1 : 0.4,
                .restingHeartRate: 58 + wiggle * 10,
                .exercise: 31 + wiggle * 20,
                .daylight: (thisWeek ? 22 : 41) + wiggle * 10,
                .mindful: 10,
                .heartRateVariability: (thisWeek ? 38 : 47) + wiggle * 10,
            ])
        }
    }
}
#endif
