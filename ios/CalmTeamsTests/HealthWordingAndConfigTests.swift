import XCTest
@testable import CalmTeams

/// Apple Health copy and configuration: read only, honest wording, localised permission text.
final class HealthWordingAndConfigTests: XCTestCase {
    private let healthKeys: [S] = [
        .healthHeading, .healthIntro, .healthCardIntro, .healthScreenTime, .healthConnect, .healthHide, .healthAccessNote, .healthWeekTitle,
        .healthSleepLine, .healthStepsLine, .healthHoursMinutes, .healthUsualLine,
        .healthLower, .healthAbout, .healthHigher, .healthNotEnough, .healthShownHere,
        .healthLoading, .healthNoData, .healthUnavailable, .welcomePoint4,
        .welcomeHealthTitle, .welcomeHealthBody, .welcomeHealthNotNow,
        .healthRegularityLine, .healthExerciseLine, .healthDaylightLine, .healthMindfulLine,
        .healthRestingLine, .healthVariabilityLine, .healthMoodLine,
        .healthMinutes, .healthBeatsPerMinute, .healthMilliseconds,
        .healthMoodUsualLine, .healthMoodLower, .healthMoodHigher, .healthRegularityLower, .healthRegularityHigher,
        .healthNameRegularity, .healthNightToNight,
        .tagsTitle, .tagsLead, .tagsDone, .tagsSkip, .tagsOptional, .tagsHeading, .tagsMarked,
        .tagExams, .tagIll, .tagTravelled, .tagSocial, .tagNothing,
        .dayLengthShorter, .dayLengthLonger, .dayLengthSame,
        .healthMood1, .healthMood2, .healthMood3, .healthMood4, .healthMood5, .healthMood6, .healthMood7,
    ]
    private let claimWords = ["diagnos", "detect", "détect", "predict", "prédi", "voorspel", "prevent", "spot "]
    private let judgementWords = ["good", "bad", "healthy", "unhealthy", "goed", "slecht", "bon ", "mauvais"]
    private let placeWords = ["location", "locatie", "localisation", "gps"]
    private let dashes = ["\u{2014}", "\u{2013}"]

    func testHealthKeysAreCoveredByWordingTestsInAllLanguages() {
        for key in healthKeys {
            XCTAssertTrue(S.allCases.contains(key), "\(key) is not in S.allCases, so WordingTests would miss it")
            for language in AppLanguage.allCases {
                let text = key.text(language)
                XCTAssertFalse(text.isEmpty, "\(key).\(language)")
                for word in claimWords + judgementWords + dashes {
                    XCTAssertFalse(text.lowercased().contains(word), "\(key).\(language) contains \"\(word)\": \(text)")
                }
            }
        }
    }

    func testNoPlaceWordsAnywhere() {
        for key in S.allCases {
            for language in AppLanguage.allCases {
                let text = key.text(language).lowercased()
                for word in placeWords {
                    XCTAssertFalse(text.contains(word), "\(key).\(language) contains \"\(word)\"")
                }
            }
        }
    }

    func testPrivacyTextMentionsAppleHealthAndScreenTime() {
        let en = S.privacyBody.text(.en)
        XCTAssertTrue(en.contains("Apple Health"))
        XCTAssertTrue(en.contains("never writes to it"))
        XCTAssertTrue(en.hasSuffix("Screen time is planned."))
        XCTAssertFalse(en.contains("Health is planned"))
        XCTAssertTrue(S.privacyBody.text(.nl).contains("Gezondheid-app"))
        XCTAssertTrue(S.privacyBody.text(.fr).contains("app Santé"))
        XCTAssertEqual(S.healthScreenTime.text(.en), "Screen time is planned.")
        XCTAssertTrue(S.healthNoData.text(.en).contains("Settings, Privacy and Security, Health"))
        XCTAssertTrue(S.deleteBody.text(.en).contains("managed by iOS"))
    }

    func testNumbersAreNeverPartOfTheConnectCopy() {
        // The connect state explains; it shows no numbers or placeholders.
        for language in AppLanguage.allCases {
            XCTAssertNil(S.healthIntro.text(language).rangeOfCharacter(from: .decimalDigits))
            XCTAssertNil(S.healthCardIntro.text(language).rangeOfCharacter(from: .decimalDigits))
        }
    }

    // MARK: Info.plist

    private var appBundle: Bundle { Bundle(for: AppSettings.self) }

    func testReadUsageStringIsPresentAndHonest() throws {
        let text = try XCTUnwrap(appBundle.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") as? String)
        XCTAssertFalse(text.isEmpty)
        for word in dashes + ["diagnose", "detect", "predict"] {
            XCTAssertFalse(text.lowercased().contains(word), "usage string contains \"\(word)\"")
        }
    }

    /// Apple requires a write purpose string whenever the HealthKit entitlement is present (ITMS-90683).
    /// The app never writes, so the string must say exactly that and claim nothing else.
    func testWriteUsageStringOnlySaysTheAppNeverWrites() throws {
        let text = try XCTUnwrap(appBundle.object(forInfoDictionaryKey: "NSHealthUpdateUsageDescription") as? String)
        XCTAssertTrue(text.contains("never writes"))
        for word in dashes + ["diagnose", "detect", "predict"] {
            XCTAssertFalse(text.lowercased().contains(word), "write usage string contains \"\(word)\"")
        }
    }

    func testNoBackgroundOrRequiredCapabilityKeys() {
        let info = appBundle.infoDictionary ?? [:]
        XCTAssertNil(info["UIBackgroundModes"])
        // Device builds get "arm64" from Xcode; the app must never require HealthKit to install.
        let capabilities = info["UIRequiredDeviceCapabilities"] as? [String] ?? []
        XCTAssertFalse(capabilities.contains("healthkit"))
    }

    func testPermissionTextIsLocalisedInAllThreeLanguages() throws {
        for language in ["en", "nl", "fr"] {
            let path = try XCTUnwrap(appBundle.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil,
                                                    forLocalization: language), "missing \(language).lproj/InfoPlist.strings")
            let table = try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String])
            let text = try XCTUnwrap(table["NSHealthShareUsageDescription"], "\(language) has no usage text")
            XCTAssertFalse(text.isEmpty)
            let write = try XCTUnwrap(table["NSHealthUpdateUsageDescription"], "\(language) has no write purpose text")
            XCTAssertFalse(write.isEmpty)
            for word in dashes {
                XCTAssertFalse(text.contains(word), "\(language) usage text has a dash")
                XCTAssertFalse(write.contains(word), "\(language) write purpose text has a dash")
            }
        }
    }
}
