import XCTest
@testable import CalmTeams

final class SettingsAndLanguageTests: XCTestCase {
    private func makeDefaults() -> UserDefaults {
        let name = "calmcampus.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func testDeviceLanguageIsUsedWhenSupported() {
        XCTAssertEqual(AppLanguage.fromDevice(preferred: ["fr-BE"]), .fr)
        XCTAssertEqual(AppLanguage.fromDevice(preferred: ["nl-BE", "en"]), .nl)
        XCTAssertEqual(AppLanguage.fromDevice(preferred: ["de-DE", "nl"]), .nl)
        XCTAssertEqual(AppLanguage.fromDevice(preferred: ["en-GB"]), .en)
    }

    func testUnsupportedDeviceLanguageFallsBackToEnglish() {
        XCTAssertEqual(AppLanguage.fromDevice(preferred: ["de-DE", "ja"]), .en)
        XCTAssertEqual(AppLanguage.fromDevice(preferred: []), .en)
    }

    func testOverrideBeatsDeviceAndPersists() {
        let defaults = makeDefaults()
        let settings = AppSettings(defaults: defaults, deviceLanguage: { .fr })
        XCTAssertEqual(settings.language, .fr)
        settings.languageOverride = .nl
        XCTAssertEqual(AppSettings(defaults: defaults, deviceLanguage: { .fr }).language, .nl)
    }

    func testRemindersAreOffByDefault() {
        XCTAssertFalse(AppSettings(defaults: makeDefaults()).reminderEnabled)
    }

    func testResetClearsChoicesButNotWelcome() {
        let settings = AppSettings(defaults: makeDefaults(), deviceLanguage: { .en })
        settings.welcomeSeen = true
        settings.companyCode = "EXAMPLE"
        settings.languageOverride = .nl
        settings.reminderEnabled = true
        settings.countryOverride = "US"
        settings.reset()
        XCTAssertNil(settings.companyCode)
        XCTAssertNil(settings.countryOverride)
        XCTAssertNil(settings.languageOverride)
        XCTAssertFalse(settings.reminderEnabled)
        XCTAssertTrue(settings.welcomeSeen)
    }

    func testHealthIsNotConnectedByDefaultPersistsAndIsClearedByReset() {
        let defaults = makeDefaults()
        let settings = AppSettings(defaults: defaults, deviceLanguage: { .en })
        XCTAssertFalse(settings.healthConnected)
        settings.healthConnected = true
        XCTAssertTrue(AppSettings(defaults: defaults, deviceLanguage: { .en }).healthConnected)
        settings.reset()
        XCTAssertFalse(settings.healthConnected)
        XCTAssertFalse(AppSettings(defaults: defaults, deviceLanguage: { .en }).healthConnected)
    }

    func testReminderIsWeeklyAndLocal() {
        let trigger = ReminderScheduler.trigger()
        XCTAssertTrue(trigger.repeats)
        XCTAssertEqual(trigger.dateComponents.weekday, 1)
    }

    func testCheckinWorksWithoutACompany() {
        let settings = AppSettings(defaults: makeDefaults(), deviceLanguage: { .en })
        XCTAssertNil(settings.company)
        XCTAssertNil(settings.institution)
        settings.companyCode = "NOT A CODE"
        XCTAssertNil(settings.institution, "an unknown code shows the national helplines only")
    }

    func testCompaniesMapToTheirServices() {
        for company in Companies.all {
            let support = company.support
            for service in support.services {
                for link in service.link?.allValues ?? [] {
                    XCTAssertTrue(link.hasPrefix("https://"), "\(support.id) link \(link)")
                }
            }
            for service in support.serviceForLevel.values {
                XCTAssertTrue(support.services.contains { $0.id == service }, "\(support.id) maps to missing service \(service)")
            }
        }
    }
}
