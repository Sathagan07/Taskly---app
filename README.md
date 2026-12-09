# Taskly — Smart Task Management App (Stages 1–10 Complete)

**Tagline:** *Plan Your Day. Get Things Done.*

This package contains the complete, production-structured **Flutter + Firebase** source code for **Taskly**, including all 13 screens, multi-user authentication, Cloud Firestore security rules, scheduled local notifications, recurring tasks, voice-to-task speech input, calendar views, productivity charts, and an automated **GitHub Actions APK builder**.

---

## Option A: Generate Your Android `.apk` in the Cloud (No Android Studio Needed)

1. **Create a new GitHub repository** (e.g., `taskly-app`) and upload all files from this ZIP archive.
2. *(Optional — Connect your live Firebase backend first)*:
   - Create a project in [Firebase Console](https://console.firebase.google.com/), enable **Email/Password** & **Google** Authentication, and create a **Cloud Firestore** database using `firestore.rules`.
   - Run `flutterfire configure` locally to generate `lib/firebase_options.dart` and `android/app/google-services.json`, OR encode `google-services.json` to Base64 and save it as a GitHub Repository Secret named `GOOGLE_SERVICES_JSON`.
3. Open the **Actions** tab in your GitHub repository -> select **Build Taskly Android APK** -> click **Run workflow**.
4. Once the green checkmark finishes (~3 minutes), scroll down to **Artifacts** and download **`taskly-release-apk`**, which contains your installable `app-release.apk`.

---

## Option B: Build Locally & Sign for Google Play Console

1. Run `flutter pub get` and `flutterfire configure`.
2. Generate your release signing key:
   ```bash
   keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Build your release APK or Google Play App Bundle:
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```
