# Spandan Care Center

Spandan Care Center is a cross-platform Flutter application for managing
patients, staff, clinical notes, daily vitals, prescriptions, reports,
conditions, and donations.

## Features

- Admin and staff login
- Patient records and active/inactive status
- Staff accounts and password changes
- Clinical notes and daily vitals
- Prescriptions and medical reports
- Prescription/report file uploads through Cloudinary
- Donation and receipt management
- Patient-specific donation records

## Tech Stack

- Flutter and Dart
- Firebase Core
- Cloud Firestore
- Firebase Storage (configured utility support)
- Cloudinary (current prescription/report uploads)
- PDF and printing packages

## Prerequisites

- Flutter SDK with Dart 3.8 or later
- A configured Firebase project
- Android Studio or Xcode for platform-specific development
- Firebase CLI for deploying rules and Firebase configuration

## Setup

1. Clone the repository and open it in the project directory.
2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Confirm that `lib/firebase_options.dart`, `android/app/google-services.json`,
   and `ios/Runner/GoogleService-Info.plist` contain configuration for the
   intended Firebase project.
4. Enable Cloud Firestore. Configure a trusted Cloudinary signing/deletion
   service before using prescription or report attachments; see
   [FIREBASE_STORAGE_SETUP.md](FIREBASE_STORAGE_SETUP.md).
5. Deploy the Storage rules if you use the Firebase Storage utility:

   ```bash
   firebase deploy --only storage
   ```

6. Run the app:

   ```bash
   flutter run
   ```

## Initial Administrator

The app does not create a default administrator account. Provision the first
administrator through a trusted, authenticated setup process before logging
in. Do not store plaintext passwords in Firestore. The current login uses the
Firestore `users` collection and is not Firebase Authentication.

## Storage Configuration

Prescription and report dialogs use Cloudinary, but credentials are not stored
in the app. Uploads and deletion require trusted backend endpoints. Configure
them with Dart build definitions when running/building the app:

```bash
flutter run --dart-define=CLOUDINARY_CLOUD_NAME=your-cloud-name --dart-define=CLOUDINARY_SIGNING_ENDPOINT=https://your-backend.example/sign --dart-define=CLOUDINARY_DELETE_ENDPOINT=https://your-backend.example/delete
```

The app requests signed upload parameters from the backend for folders
`prescriptions/{patientId}` and `reports/{patientId}`. See
[FIREBASE_STORAGE_SETUP.md](FIREBASE_STORAGE_SETUP.md) for the endpoint
contract and security requirements. The optional Firebase Storage utility
uses timestamped paths:

```text
prescriptions/{patientId}/{timestamp}_{filename}
reports/{patientId}/{timestamp}_{filename}
```

See [FIREBASE_STORAGE_SETUP.md](FIREBASE_STORAGE_SETUP.md) for supported file
types, upload behavior, and authentication requirements.

## Useful Commands

```bash
flutter analyze
flutter test
flutter run
flutter build apk
flutter build web
```

## Platform Notes

- Android: configure `android/app/google-services.json`
- iOS: configure `ios/Runner/GoogleService-Info.plist`
- macOS: configure `macos/Runner/GoogleService-Info.plist`
- Web and Windows: use the options generated in `lib/firebase_options.dart`

For the full Flutter setup guide, see
https://docs.flutter.dev/get-started.

## Contributors

- [![Shashanksin4](https://avatars.githubusercontent.com/u/143224651?s=64&v=4)](https://github.com/Shashanksin4) [Shashanksin4](https://github.com/Shashanksin4)
- [![Tisha-Malkani](https://avatars.githubusercontent.com/u/140828538?s=64&v=4)](https://github.com/Tisha-Malkani) [Tisha Malkani (@Tisha-Malkani)](https://github.com/Tisha-Malkani)
- [![Srishtiops](https://avatars.githubusercontent.com/u/141139224?s=64&v=4)](https://github.com/Srishtiops) [Srishti Ray (@Srishtiops)](https://github.com/Srishtiops)
- [![Swarali-31](https://avatars.githubusercontent.com/u/75970656?s=64&v=4)](https://github.com/Swarali-31) [Swarali Bhalerao (@Swarali-31)](https://github.com/Swarali-31)

