# 1212

1212 is a Hong Kong marketplace for parents to sell, give away and exchange children’s toys, books and baby goods. It includes age-based recommendations, saved searches, private and group chat, transaction-linked reviews and administrator moderation.

This repository stores the app source and its version history. The initial source baseline is **0.1.0, build 6**, delivered on **9 December 2026 (Hong Kong)**. Earlier local working copies and APKs are not represented as historical Git commits.

## Project layout

- `lib/`: Flutter app, authentication, listings, chat, recommendations and moderation.
- `android/`, `ios/`, `macos/`: platform projects and native integrations.
- `functions/`: Firebase notification and account-deletion backend source and tests.
- `firestore.rules`, `storage.rules`: database and photo access rules.
- `test/`: Flutter unit and widget tests.
- `third_party/firebase_auth/`: the locally patched authentication package used by `pubspec.yaml`.
- `assets/`, `tools/`: production branding assets and asset-generation helpers.
- `legal/`, `public/legal/`: legal document configuration and generated public current-policy pages.
- `tool/`: verification and deployment helpers; several are specific to the original development Mac.

## Development setup

The current baseline was built with Flutter **3.35.2**. Use a compatible Flutter SDK, the Android SDK/JDK 17 for Android, and Xcode/CocoaPods for iOS. Backend development uses Node.js **22** and the dependencies pinned by `functions/package-lock.json`.

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
cd functions
npm ci
npm test
```

Firestore integration tests require a local emulator. Use a `demo-` project, never production data:

```sh
# Terminal 1, from the repository root; use a Java version supported by your emulator.
firebase emulators:start --only firestore --project demo-1212

# Terminal 2, from functions/
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node --test --test-concurrency=1 test/*.test.js test/*.integration.js
```

Use `flutter run` with a configured simulator or device. iOS signing requires choosing your own team in Xcode. The locally derived `RunnerPersonal` project, provisioning profiles and developer-specific files are excluded from Git.

## Release builds and signing

The app currently deserializes icon IDs, so release builds retain icon fonts:

```sh
flutter build apk --release --no-tree-shake-icons --build-number=6
```

Before signing a compatible Android update, restore the original private keystore and copy `android/key.properties.example` to `android/key.properties` locally with its real values. **Keep the keystore in a separate secure backup.** This repository intentionally does not contain release-signing secrets.

Use a higher build number for each future distribution. Review and test the change, commit it, and push it to GitHub. Tags identify source baselines; the first tag is `v0.1.0-build6`.

## Current functionality and external setup

Build 6 includes listing publication guards, bilingual station search, age preferences, offers/counteroffers, handover confirmation, independent buyer/seller reviews, saved-search bookmarks, public/private parent groups with owner management, personal message blocks, user/message reporting and photo outboxes.

Source implementation and automated tests do not mean every external service has been activated:

- Cloud photo sharing still needs Storage activation and matching Storage rules deployment. Photos waiting on a device are not proof of cross-device delivery.
- Notification/account-deletion Functions still need deployment and live verification.
- Phone SMS, Apple sign-in/APNs and store distribution have separate account/configuration requirements.
- Terms, Privacy, Safety and account/data-request pages describe the current beta and are published at https://project-8156903810836915343.web.app/. Their publication guard checks the reviewed operator, contact and declared service state. Public policies do not mark automated account deletion or store release as ready.
- New chat/trade/moderation flows still require acceptance tests on two real devices.

The build 6 validation recorded 194 Flutter tests, 73 backend checks and 33 local Storage-rule checks. Device logs, account exports, local verification reports and compiled APKs remain outside this repository.

## Configuration and repository privacy

Keep this repository **private**. Firebase client configuration needed to build the app is included; server service-account credentials, passwords, authentication tokens, Android signing files and Apple signing keys are not. See [Firebase’s API-key guidance](https://firebase.google.com/docs/projects/api-keys) for the distinction between client configuration and server credentials.

Ignored paths also exclude dependency caches, generated builds, local backups, test-account/device reports, design drafts and an unrelated project in the same workspace. Do not bypass these exclusions when committing. Configure deployment tools deliberately: uploading code to GitHub does not deploy the app or change Firebase billing.

The Git history begins with the current verified baseline. Commit and push future changes explicitly; local files are not backed up to GitHub until pushed.

## Changes after build 6

The current source keeps an unfinished listing while switching app tabs, clears it after a successful local publication, and separates drafts when the signed-in account changes. Signed-in users can resume an unsubmitted draft, including selected photos, on the same device after restarting the app. New listings require explicit category, condition, age, cleaning and meeting-station choices; hygiene items require an unopened confirmation. English administrator metadata and action labels are translated. These changes have not yet been installed on the phones or packaged into a new APK.
