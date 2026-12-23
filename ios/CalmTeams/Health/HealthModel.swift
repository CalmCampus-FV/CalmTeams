import Foundation
import Observation

/// Holds the Apple Health picture in memory only. Nothing here is saved anywhere: values are
/// read again from Apple Health when needed. It never asks for permission by itself; only
/// `connect()` does, and only a button calls it.
@MainActor
@Observable
final class HealthModel {
    enum State: Equatable {
        case unavailable, notConnected, loading, noData
        case ready(WeekPicture)
    }

    /// Minimum gap between two reads, unless a read is forced.
    static let refreshInterval: TimeInterval = 60

    private(set) var state: State

    @ObservationIgnored private let provider: HealthSignalProvider
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var lastRead: Date?
    /// Only the newest read may set the state, so an older, slower read never wins.
    @ObservationIgnored private var generation = 0
    /// Counts opt-outs, so a `connect()` already in flight can tell the person has since opted out.
    @ObservationIgnored private var optOutEpoch = 0

    init(provider: HealthSignalProvider, calendar: Calendar = .current, now: @escaping () -> Date = { .now }) {
        self.provider = provider
        self.calendar = calendar
        self.now = now
        state = provider.isAvailable ? .notConnected : .unavailable
    }

    /// Reads from Apple Health when the person chose to connect. Never asks for permission.
    func refresh(connected: Bool, force: Bool = false) async {
        guard provider.isAvailable else { state = .unavailable; return }
        guard connected else {
            optOutEpoch += 1
            generation += 1
            lastRead = nil
            state = .notConnected
            return
        }
        let started = now()
        if !force, state != .notConnected, let lastRead,
           started.timeIntervalSince(lastRead) < Self.refreshInterval { return }
        lastRead = started
        generation += 1
        let current = generation
        state = .loading

        let days = await provider.dailySummaries(days: WeekPicture.daysNeeded)
        guard current == generation else { return }
        let picture = WeekPicture.make(days: days, now: now(), calendar: calendar)
        state = picture.metrics.isEmpty ? .noData : .ready(picture)
    }

    /// Only called from the "Connect Apple Health" button, after the caller has set
    /// `settings.healthConnected = true`. The system sheet shows only if iOS still needs to
    /// ask; if it was answered before, this just reads again.
    ///
    /// Authorization suspends, and the person may choose to stop showing Apple Health meanwhile.
    /// So the opt-out epoch and the current preference are checked again before every read, and
    /// a connection that was overtaken by an opt-out ends without reading anything.
    func connect(stillConnected: () -> Bool = { true }) async {
        let epoch = optOutEpoch
        guard stillConnected() else { return }
        if await provider.needsAuthorizationRequest() {
            guard epoch == optOutEpoch, stillConnected() else { return }
            await provider.requestAccess()
        }
        guard epoch == optOutEpoch, stillConnected() else { return }
        await refresh(connected: true, force: true)
    }
}
