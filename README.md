# CalmTeams by CalmCampus for iPhone

**A private weekly check-in for people at work. All answers stay on the phone, and the employer never sees them.**

[![CI](https://github.com/CalmCampus-FV/CalmTeams/actions/workflows/ci.yml/badge.svg)](https://github.com/CalmCampus-FV/CalmTeams/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=CalmCampus-FV_CalmTeams&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=CalmCampus-FV_CalmTeams)
[![Security Rating](https://sonarcloud.io/api/project_badges/measure?project=CalmCampus-FV_CalmTeams&metric=security_rating)](https://sonarcloud.io/summary/new_code?id=CalmCampus-FV_CalmTeams)
[![Reliability Rating](https://sonarcloud.io/api/project_badges/measure?project=CalmCampus-FV_CalmTeams&metric=reliability_rating)](https://sonarcloud.io/summary/new_code?id=CalmCampus-FV_CalmTeams)
[![Maintainability Rating](https://sonarcloud.io/api/project_badges/measure?project=CalmCampus-FV_CalmTeams&metric=sqale_rating)](https://sonarcloud.io/summary/new_code?id=CalmCampus-FV_CalmTeams)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=CalmCampus-FV_CalmTeams&metric=coverage)](https://sonarcloud.io/summary/new_code?id=CalmCampus-FV_CalmTeams)

CalmTeams is the work version of CalmCampus. The person enters the code their company gave them (or goes on without one), answers four skippable yes or no questions about their week, and sees where support is: the company's own support next to the national helplines. It does not diagnose or treat anything, and it does not replace a doctor.

> We are students, not medical professionals. CalmTeams does not diagnose or treat. We strongly suggest talking to a doctor or the support your company offers. If you are in crisis, contact your local emergency number or a crisis line.

This repository was split from [CalmCampus-FV/CalmCampus](https://github.com/CalmCampus-FV/CalmCampus) at 8bdd281. See `CLAUDE.md` for the layout and rules.

## Getting started

You need macOS with full Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). The `.xcodeproj` files are generated from `ios/project.yml` and are not committed.

```bash
cd ios && xcodegen generate && open -a Xcode CalmTeams.xcodeproj

xcodebuild test -project ios/CalmTeams.xcodeproj -scheme CalmTeams \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

## Releasing to TestFlight

1. Increase `CURRENT_PROJECT_VERSION` by 1 in `ios/project.yml` (and `MARKETING_VERSION` for a new version).
2. Run `cd ios && xcodegen generate`.
3. Archive the CalmTeams scheme for Any iOS Device with automatic signing, and upload it to App Store Connect.

Capabilities and signing come from `ios/project.yml`, never from the Xcode UI. The App ID `app.calmcampus.teams` has HealthKit enabled. The privacy policy URL for App Store Connect is https://docs.calmcampus.app/teams/privacy/ (CalmDocs).

## Team

- Florian Braùn
- Hélène David

## License

[MIT](LICENSE) © 2026 Florian Braùn, Hélène David.
