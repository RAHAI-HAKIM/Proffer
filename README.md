# Proffer — Sprint 1

Proffer helps freelancers manage client work from first contact through quotation and payment. This Android-first Flutter app is the Sprint 1 release for the ENSIA mobile development project.

## Sprint 1 features

| Requirement | Implementation |
|---|---|
| Cubit architecture | Screens use Cubits and repositories for app state and data access. |
| Local database | SQLite persists contacts, follow-ups, projects, quotes, and payments between launches. |
| English and French | App screens are localized with Flutter `gen-l10n`; language choice is saved in Settings. |
| Theme settings | System, light, and dark theme choices are saved in Settings. |
| Authentication | Firebase email/password sign-in, account creation, and password reset. |
| Cloud sync | User data syncs to Cloud Firestore under the signed-in user's `users/{uid}` path. Firestore rules restrict access by UID. |
| Notifications | Firebase Cloud Messaging handles device tokens, foreground messages, and notification routes. |
| Client workflow | Leads and clients, contact details/actions, follow-ups, quotes, quote acceptance, and payment history. |

PDF quote export and a public lead-intake form are not included in Sprint 1.

## Requirements

- Flutter with Dart 3.14 or newer and the Android toolchain.
- A configured Firebase project. The committed `firebase_options.dart` and `google-services.json` target `proffer-ensia`.
- A phone or Android emulator with Google Play services for FCM testing.
- Node.js LTS and Firebase CLI only if you need to deploy Firestore rules.

## Run locally

```powershell
flutter pub get
flutter run
```

Run the automated checks:

```powershell
flutter analyze
flutter test
```

The test suite uses fakes and does not contact Firebase. Firebase account, Firestore isolation, FCM delivery, and external phone/email/WhatsApp apps require on-device or Firebase-console verification.

## Firebase setup

Enable Email/Password under Firebase Authentication and create the demo users if they are not already present:

| Email | Password |
|---|---|
| `demo1@example.com` | `ProfferDemo1` |
| `demo2@example.com` | `ProfferDemo2` |

Deploy the checked-in Firestore rules from the repository root:

```powershell
firebase login
firebase deploy --only firestore:rules
```

The rules allow authenticated users to read and write only their own `users/{uid}/...` documents. Do not use personal passwords for demo accounts.

## Build the release APK

For a locally installable APK, the release build falls back to Android's debug signing key when `android/key.properties` is absent. **That fallback is for testing only.** To create an APK suitable for future updates, generate and securely back up a permanent upload key:

```powershell
keytool -genkey -v -keystore "$env:USERPROFILE\proffer-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias proffer
```

Create `android/key.properties` (never commit it) with:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=proffer
storeFile=C:/Users/YOUR_USER/proffer-upload.jks
```

Then run:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. For the Sprint 1 submission, name it `proffer-v0.5.0-sprint1.apk`. Use a fresh install to test the submitted file; Firebase services and external apps cannot be fully validated by widget tests.

## Sprint 1 demo checklist

- [ ] Install the APK and sign in; confirm demo data appears and survives an app restart.
- [ ] Switch to French and dark mode in Settings.
- [ ] Add a lead and follow-up; create and accept a quote; record and review a partial payment.
- [ ] Verify the same Firebase account syncs across two devices and a different account sees only its own data.
- [ ] Send a Firebase test notification and verify its banner and route.
- [ ] Verify Call, Email, and WhatsApp actions on a phone.
- [ ] Record the demonstration videos and archive the APK and videos in the team's shared Drive folder.
