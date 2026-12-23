import SwiftData
import SwiftUI

/// The optional Apple Health card on the check-in home. It lives inside a screen that already
/// shows the disclaimer footer. Numbers only, in neutral colours, never part of the result.
struct HealthCardView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(HealthModel.self) private var health

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "heart.text.square.fill").foregroundStyle(Color.ccTerracotta)
                Text(settings.text(.healthHeading)).font(.ccTitle3)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Card {
                HealthStatusView(intro: .healthCardIntro)
            }
        }
        .task(id: settings.healthConnected) {
            await health.refresh(connected: settings.healthConnected)
        }
    }
}

/// What Apple Health shows right now, shared by the home card and the About section.
struct HealthStatusView: View {
    /// Shown above the connect button; nil when the screen already explains Apple Health.
    var intro: S?
    /// One line instead of the full list, for the About tab: the numbers live on the Check-in tab.
    var compact = false
    @Environment(AppSettings.self) private var settings
    @Environment(HealthModel.self) private var health
    /// The person's marks of what shaped their weeks, shown next to the numbers they may explain.
    @Query private var tagRows: [WeeklyTag]

    var body: some View {
        switch health.state {
        case .unavailable:
            Text(settings.text(.healthUnavailable)).foregroundStyle(Color.ccMuted)
        case .notConnected:
            if let intro { Text(settings.text(intro)).fixedSize(horizontal: false, vertical: true) }
            HealthConnectButton()
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text(settings.text(.healthLoading)).foregroundStyle(Color.ccMuted)
            }
            .accessibilityElement(children: .combine)
        case .noData:
            Text(settings.text(.healthNoData)).foregroundStyle(Color.ccMuted)
                .fixedSize(horizontal: false, vertical: true)
        case .ready where compact:
            Label(settings.text(.healthShownOnCheckin), systemImage: "checkmark.circle")
                .foregroundStyle(Color.ccInk)
                .fixedSize(horizontal: false, vertical: true)
        case .ready(let picture):
            VStack(alignment: .leading, spacing: 4) {
                Kicker(text: settings.text(.healthWeekTitle))
                if let range = range(picture) {
                    Text(range).font(.footnote).foregroundStyle(Color.ccMuted)
                }
            }
            if let line = dayLength() {
                Label(line, systemImage: "sun.horizon")
                    .font(.footnote)
                    .foregroundStyle(Color.ccInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let start = picture.windowStart, case let marked = WeeklyTag.tags(tagRows, overlapping: start),
               !marked.isEmpty {
                Label(settings.text(.tagsMarked, WeekTag.list(marked, language: settings.language)),
                      systemImage: "tag")
                    .font(.footnote)
                    .foregroundStyle(Color.ccInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 0) {
                ForEach(Array(picture.shown.enumerated()), id: \.element.metric) { index, item in
                    if index > 0 { Divider().overlay(Color.ccLine) }
                    HealthMetricRow(metric: item.value, kind: item.metric, days: picture.daily[item.metric] ?? [],
                                    windowStart: picture.windowStart)
                        .padding(.vertical, 12)
                }
            }
            Text(settings.text(.healthShownHere)).font(.footnote).foregroundStyle(Color.ccMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension HealthStatusView {
    /// "Day length in Belgium: about 8 h 10 min now, 50 min shorter than four weeks ago."
    fileprivate func dayLength() -> String? {
        guard let country = settings.country,
              let day = DayLength.change(country: country.code, on: .now, calendar: .current) else { return nil }
        let language = settings.language
        let name = country.name(language)
        let now = HealthFormat.duration(minutes: day.now, language: language)
        if abs(day.change) < DayLength.sameMinutes { return settings.text(.dayLengthSame, name, now) }
        let change = HealthFormat.duration(minutes: abs(day.change), language: language)
        return settings.text(day.change < 0 ? .dayLengthShorter : .dayLengthLonger, name, now, change)
    }

    /// "Daily averages from 7 to 13 December": the window ends yesterday.
    fileprivate func range(_ picture: WeekPicture) -> String? {
        guard let start = picture.windowStart,
              let end = Calendar.current.date(byAdding: .day, value: WeekPicture.windowDays - 1, to: start)
        else { return nil }
        let style = Date.FormatStyle.dateTime.day().month(.wide).locale(settings.language.locale)
        return settings.text(.healthWeekRange, start.formatted(style), end.formatted(style))
    }
}

/// One value: name and usual on the left, this week and the comparison on the right. It reads
/// as one sentence for VoiceOver, and stacks at large text sizes.
private struct HealthMetricRow: View {
    let metric: WeekPicture.Metric
    let kind: HealthMetric
    let days: [Double?]
    let windowStart: Date?
    @Environment(AppSettings.self) private var settings

    private func format(_ value: Double) -> String {
        HealthFormat.value(kind, value, language: settings.language)
    }

    private var sentence: String {
        var parts = [settings.text(HealthFormat.line(kind), format(metric.thisWeek))]
        if let usual = metric.usual, let relation = metric.relation {
            parts.append(settings.text(HealthFormat.relation(relation, for: kind)))
            parts.append(settings.text(HealthFormat.usualLine(kind), format(usual)))
        } else {
            parts.append(settings.text(.healthNotEnough))
        }
        return parts.joined(separator: ". ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 12) {
                    icon
                    Text(settings.text(kind.name)).font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 8)
                    value
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 12) {
                        icon
                        Text(settings.text(kind.name)).font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    value
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Group {
                    if let usual = metric.usual {
                        Text(settings.text(kind.period)) + Text("  \u{00B7}  ")
                            + Text(settings.text(HealthFormat.usualLine(kind), format(usual)))
                    } else {
                        Text(settings.text(kind.period)) + Text("  \u{00B7}  ") + Text(settings.text(.healthNotEnough))
                    }
                }
                .font(.caption)
                .foregroundStyle(Color.ccMuted)
                .fixedSize(horizontal: false, vertical: true)
                if let relation = metric.relation {
                    RelationChip(relation: relation, text: settings.text(HealthFormat.relation(relation, for: kind)))
                }
                if days.count == WeekPicture.windowDays {
                    WeekBars(days: days, usual: metric.usual, kind: kind, windowStart: windowStart)
                        .padding(.top, 4)
                }
            }
            .padding(.leading, 42)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sentence)
    }

    private var icon: some View {
        Image(systemName: kind.symbol)
            .font(.subheadline)
            .foregroundStyle(Color.ccSage)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Color.ccSageWash))
    }

    private var value: some View {
        Text(format(metric.thisWeek)).font(.ccTitle3).monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Lower, about or higher than the usual, in neutral colours: a number, not a judgement.
private struct RelationChip: View {
    let relation: WeekPicture.Relation
    let text: String

    private var symbol: String {
        switch relation {
        case .lower: "arrow.down.right"
        case .about: "equal"
        case .higher: "arrow.up.right"
        }
    }

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.medium))
            .foregroundStyle(Color.ccInk)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(Color.ccLine.opacity(0.6)))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The only place that asks iOS for Apple Health access, and only when tapped.
struct HealthConnectButton: View {
    @Environment(AppSettings.self) private var settings
    @Environment(HealthModel.self) private var health

    var body: some View {
        Button {
            settings.healthConnected = true
            Task { await health.connect(stillConnected: { settings.healthConnected }) }
        } label: {
            Label(settings.text(.healthConnect), systemImage: "heart.text.square")
        }
        .buttonStyle(.ccSecondary)
    }
}

/// One small bar per day of the window, oldest on the left, with the usual as a dotted line.
/// A day without data shows a dot, never a zero bar. Hidden from VoiceOver: the row's sentence
/// already says the same.
private struct WeekBars: View {
    let days: [Double?]
    let usual: Double?
    let kind: HealthMetric
    let windowStart: Date?
    @Environment(AppSettings.self) private var settings

    private let height: CGFloat = 34

    /// Bar height from 0 to 1. State of Mind runs from -1 to 1, everything else from 0.
    private func level(_ value: Double, top: Double) -> CGFloat {
        if kind == .stateOfMind { return CGFloat((min(max(value, -1), 1) + 1) / 2) }
        return top > 0 ? CGFloat(max(value, 0) / top) : 0
    }

    private var top: Double {
        if kind == .stateOfMind { return 1 }
        return max(days.compactMap { $0 }.max() ?? 0, usual ?? 0)
    }

    private func letter(_ index: Int) -> String {
        guard let start = windowStart,
              let date = Calendar.current.date(byAdding: .day, value: index, to: start) else { return "" }
        return date.formatted(.dateTime.weekday(.narrow).locale(settings.language.locale))
    }

    var body: some View {
        let top = top
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(days.indices, id: \.self) { index in
                    Group {
                        if let value = days[index] {
                            Capsule()
                                .fill(Color.ccSage.opacity(index == days.count - 1 ? 1 : 0.55))
                                .frame(width: 10, height: max(4, level(value, top: top) * height))
                        } else {
                            Circle().fill(Color.ccLine).frame(width: 5, height: 5)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: height, alignment: .bottom)
                }
            }
            .frame(height: height)
            .overlay(alignment: .bottom) {
                if let usual {
                    GeometryReader { proxy in
                        Path { path in
                            let y = proxy.size.height * (1 - level(usual, top: top))
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                        }
                        .stroke(Color.ccMuted, style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    }
                }
            }
            HStack(spacing: 6) {
                ForEach(days.indices, id: \.self) { index in
                    Text(letter(index))
                        .font(.caption2)
                        .foregroundStyle(Color.ccMuted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: 240)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityHidden(true)
    }
}
