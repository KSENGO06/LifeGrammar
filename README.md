# Life Grammar

English grammar app for Ukrainian speakers, from A1 to C1. Live on the App Store (Ukraine and EU).

Built solo in SwiftUI by [Oksana Hryhoriv](https://ksengo06.github.io).

## Features
- 214 grammar topics across 6 levels (A1, A2, B1, B1+, B2, C1)
- 9,500+ exercises of 4 types: choose, type, build the sentence, key word transformation
- Placement test, daily warm-up and a mistakes review on a 1-3-7-day schedule
- Level practice (tests, texts with gaps, translation) and 7 illustrated graded reader books
- Home dashboard with streaks and per-level progress, reminders, saved cheat sheets
- Sign in with Apple, Google and email (Firebase Auth); subscriptions with StoreKit 2
- Tap-to-translate with Apple's Translation framework

## Architecture
- **Clean Architecture**: `Domain` (models, answer checking), `Data` (repositories, stores), `Presentation` (SwiftUI views by feature)
- **MVVM** with the Observation framework (`@Observable`)
- **Repository pattern**: lessons, practice sets and books load from JSON, so new topics or levels need no code changes
- **StoreKit 2**: `Transaction.updates` and current entitlements; sensitive values in the Keychain
- `AnswerChecker` accepts several correct answers and ignores case and punctuation

## Note on content
The learning content (lesson and practice JSON, books, cheat sheets and cover art) is private and is not included in this repository, so the project will not run as-is. `GoogleService-Info.plist` is also excluded.

## Tech
Swift, SwiftUI, Observation, StoreKit 2, AuthenticationServices, Firebase Auth, Google Sign-In, Translation, UserNotifications, Keychain
