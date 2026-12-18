import XCTest
@testable import CalmTeams

/// CalmTeams: the company code and the work wording.
final class CalmTeamsTests: XCTestCase {
    func testCodesMatchWithoutCaseSpacesOrDashes() {
        XCTAssertEqual(Companies.normalized(" ex-am ple. "), "EXAMPLE")
        XCTAssertEqual(Companies.company(code: "example")?.code, "EXAMPLE")
        XCTAssertEqual(Companies.company(code: "Ex-Ample")?.code, "EXAMPLE")
        XCTAssertNil(Companies.company(code: "EXAMPLES"))
        XCTAssertNil(Companies.company(code: " - "))
        XCTAssertNil(Companies.company(code: nil))
    }

    func testCodesAreUnique() {
        let codes = Companies.all.map { Companies.normalized($0.code) }
        XCTAssertEqual(codes.count, Set(codes).count)
        XCTAssertFalse(codes.contains(""))
    }

    func testTheExampleCompanyHasNoContacts() {
        // Debug only, and nothing anyone could call or write to.
        for service in Companies.example.support.services {
            XCTAssertNil(service.phone); XCTAssertNil(service.email); XCTAssertNil(service.link)
        }
        XCTAssertTrue(Companies.listed.allSatisfy { $0.code != Companies.example.code })
    }

    /// BubblyDoo is in every build, Release included, and only reachable by its code.
    func testBubblyDooIsListedByItsCode() {
        XCTAssertEqual(Companies.listed.map(\.code), ["BUBBLYDOO"])
        XCTAssertEqual(Companies.company(code: "bubbly doo")?.support.id, "bubblydoo")
        XCTAssertNil(Companies.company(code: "BubblyDoo NV"))
        let support = Companies.bubblyDoo.support
        XCTAssertEqual(Set(support.serviceForLevel.keys), ["notice", "support", "care"])
        for service in support.services {
            XCTAssertNotNil(service.name.fr); XCTAssertNotNil(service.purpose.fr)
        }
    }

    func testTheCodeIsStoredAndDeletedWithTheOtherSettings() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "CalmTeamsTests"))
        defaults.removePersistentDomain(forName: "CalmTeamsTests")
        let settings = AppSettings(defaults: defaults, deviceLanguage: { .en }, deviceRegion: { "BE" })
        settings.companyCode = "EXAMPLE"
        XCTAssertEqual(AppSettings(defaults: defaults, deviceLanguage: { .en }, deviceRegion: { "BE" }).company?.code, "EXAMPLE")
        settings.reset()
        XCTAssertNil(AppSettings(defaults: defaults, deviceLanguage: { .en }, deviceRegion: { "BE" }).companyCode)
    }

    func testTeamsUsesItsOwnName() {
        for language in AppLanguage.allCases {
            XCTAssertTrue(S.welcomeLead.text(language).hasPrefix("CalmTeams"))
            XCTAssertTrue(S.feedbackSubject.text(language).contains("CalmTeams"))
            XCTAssertTrue(S.companyByline.text(language).hasSuffix("CalmCampus"))
        }
    }

    func testTheQuestionsTalkAboutWork() {
        XCTAssertEqual(S.qPlanning.text(.en), "Have you struggled to plan or organise your work?")
    }

    /// Texts CalmTeams shows never talk about studies. The disclaimer says the makers are students.
    func testTeamsTextsDoNotTalkAboutStudies() throws {
        let hidden: Set<S> = [.disclaimer]
        let student = try NSRegularExpression(pattern: "\\b(student|students|studies|studie|studenten|étudiant|étudiant·es|études|classes|lessen|cours|exams?|examens)\\b",
                                              options: [.caseInsensitive])
        for key in S.allCases where !hidden.contains(key) {
            for language in AppLanguage.allCases {
                let text = key.text(language)
                let range = NSRange(text.startIndex..., in: text)
                XCTAssertNil(student.firstMatch(in: text, range: range), "\(key).\(language): \(text)")
            }
        }
    }

    func testTeamsDisclaimerSaysEverythingRequired() {
        let en = S.disclaimer.text(.en).lowercased()
        XCTAssertTrue(en.contains("not medical professionals"))
        XCTAssertTrue(en.contains("does not diagnose or treat"))
        XCTAssertTrue(en.contains("doctor"))
    }
}
