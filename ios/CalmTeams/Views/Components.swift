import SwiftUI

/// The disclaimer shown at the bottom of every screen.
struct DisclaimerFooter: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(settings.text(.disclaimer))
            Label(settings.text(.staysOnPhone), systemImage: "lock.fill")
                .labelStyle(FooterLabelStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Color.ccInk)
        }
        .font(.caption2)
        .foregroundStyle(Color.ccMuted)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.padding)
        .padding(.vertical, 10)
        .background(Color.ccPaper)
        .overlay(alignment: .top) { Rectangle().fill(Color.ccLine).frame(height: 1) }
        // It is on every screen: keep it readable at large sizes without taking the screen over.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .combine)
    }
}

private struct FooterLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

extension View {
    func disclaimerFooter() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { DisclaimerFooter() }
    }
}

extension ResultLevel {
    /// Sage for the lighter levels, terracotta where the result points to support. Neither is
    /// an alarm colour.
    var tint: Color { self == .steady || self == .notice ? .ccSage : .ccTerracotta }
    var wash: Color { self == .steady || self == .notice ? .ccSageWash : .ccTerracottaWash }
    var symbol: String {
        switch self {
        case .steady: "leaf"
        case .notice: "eye"
        case .support: "hand.raised"
        case .care: "heart"
        }
    }
}

struct LevelPill: View {
    let level: ResultLevel
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Label(settings.text(level.pill), systemImage: level.symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(level.tint)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(level.wash))
    }
}

struct LanguagePicker: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Picker(settings.text(.languageHeading), selection: $settings.languageOverride) {
            Text(settings.text(.languageDevice)).tag(AppLanguage?.none)
            ForEach(AppLanguage.allCases) { language in
                Text(language.nativeName).tag(AppLanguage?.some(language))
            }
        }
    }
}

/// The country for the emergency number and helplines. Starts from the iPhone's region.
struct CountryPicker: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let language = settings.language
        Picker(settings.text(.countryHeading), selection: $settings.countrySelection) {
            ForEach(Countries.sorted(for: language)) { item in
                Text(item.name(language)).tag(item.code)
            }
            Text(settings.text(.countryOther)).tag(Countries.otherCode)
        }
    }
}
