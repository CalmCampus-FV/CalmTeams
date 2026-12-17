import Foundation

/// The Apple Health data CalmTeams shows, in the order the app shows it: the signals with the
/// strongest evidence for students first (sleep, how regular sleep is, steps, State of Mind,
/// resting heart rate), then the rest. Each one is shown on screen next to the person's own
/// usual; Apple only allows reading what the app shows. Adding a type that Health stores
/// changes what the app reads: update the privacy policy (CalmDocs) first.
///
/// Left out on purpose: walking and running distance and active energy (they mostly repeat
/// steps, and active energy is the least accurate value a watch gives), average heart rate (it
/// mostly reflects how active the day was) and breathing rate, wrist temperature and blood
/// oxygen (they mostly move with illness or the menstrual cycle, not with how a week went).
enum HealthMetric: String, CaseIterable, Hashable {
    case sleep, sleepRegularity, steps, stateOfMind, restingHeartRate
    case exercise, daylight, mindful, heartRateVariability

    /// How "this week" is compared with the usual. Most values compare as a ratio. State of
    /// Mind valence runs from -1 to 1, and sleep regularity is a small number of minutes, so
    /// both compare by difference. Sleep (in hours) compares by difference too: a week counts as
    /// lower or higher once the nightly average moves more than 30 minutes from the usual,
    /// whatever the usual is. A 15 percent margin would let a full hour less every night read
    /// as "about your usual".
    enum Comparison: Equatable { case ratio, difference(tolerance: Double) }

    var comparison: Comparison {
        switch self {
        case .stateOfMind: .difference(tolerance: 0.15)
        case .sleep: .difference(tolerance: 0.5)
        case .sleepRegularity: .difference(tolerance: 20)
        default: .ratio
        }
    }
}
