# Firebase Storage Setup for SpandanCare

## Current Upload Provider

The prescription, report, and patient-condition attachment screens use
`CloudinaryUploader` from `lib/utils/cloudinary_uploader.dart`. Firebase
Storage remains available through `lib/utils/file_upload_helper.dart`, but it
is not the provider used by those screens.

The client has no Cloudinary API secret. Before attachments can be uploaded or
deleted, configure these Dart defines:

```text
CLOUDINARY_CLOUD_NAME
CLOUDINARY_SIGNING_ENDPOINT
CLOUDINARY_DELETE_ENDPOINT
```

The signing endpoint accepts a JSON object containing `folder` and optionally
`public_id`, then responds with `api_key`, `timestamp`, and `signature`. The
deletion endpoint accepts `{"public_id":"..."}` and returns a successful HTTP
status only after deleting the asset. The backend must keep the Cloudinary API
secret private, validate allowed folders and patient access, authenticate and
authorize each request, and enforce upload limits.

The app's current username/password login is backed by Firestore, not Firebase
Authentication. Do not treat a client-supplied patient ID or folder as proof
of access. Integrate a trusted authentication mechanism with the backend
before enabling these endpoints in production. The client currently does not
send an authenticated identity token to these endpoints, so they must remain
disabled until that authentication flow is implemented.

The previous client-side Cloudinary API secret must be revoked and rotated in
the Cloudinary console. Removing it from the current source does not remove it
from the repository's existing Git history.

## Firebase Storage Layout

The app uploads files to the following Firebase Storage paths:

```text
prescriptions/{patientId}/{timestamp}_{filename}
reports/{patientId}/{timestamp}_{filename}
```

The patient ID keeps records separated, and the timestamp reduces filename
collisions.

## Optional Firebase Storage Setup

1. Create or select a Firebase project.
2. Enable Firebase Storage in the Firebase console.
3. Apply `storage.rules`:

   ```bash
   firebase deploy --only storage
   ```

4. Enable Firebase Authentication and sign users in with Firebase before
   accessing files under the existing rules.
5. Run `flutter pub get` and launch the app with valid Firebase configuration.

## Authentication Note

Spandan Care currently implements login with the `users` collection in
Cloud Firestore. It does not use the Firebase Authentication SDK.

Because `storage.rules` requires `request.auth != null`, Firebase Storage
uploads can be denied unless the app signs the user into Firebase
Authentication too. Do not remove authentication from production rules merely
to make uploads work.

## Supported Files

- PDF: `.pdf`
- Word documents: `.doc`, `.docx`
- Images: `.jpg`, `.jpeg`, `.png`, `.gif`

Apply any desired upload-size limit in the Cloudinary account or in the app
before uploading. The Firebase Storage helper also accepts a caller-defined
`maxFileSizeMB` value.

## Features

- Upload progress for prescription and report files (after backend setup)
- File download and viewing
- File type and size validation
- Patient-specific Storage paths
- Server-signed Cloudinary requests

## Troubleshooting

- **Signing service not configured:** provide `CLOUDINARY_SIGNING_ENDPOINT`
  and `CLOUDINARY_CLOUD_NAME`.
- **Delete service not configured:** provide `CLOUDINARY_DELETE_ENDPOINT`.
- **Permission denied:** confirm the backend authenticates the user and
  authorizes access to the patient record.
- **Configuration not found:** verify the active platform has the correct
  Firebase configuration.
- **Invalid file type:** use an extension listed in `Supported Files`.
