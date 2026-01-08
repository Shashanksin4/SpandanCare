# Firebase Storage Setup for SpandanCare

## Storage Rules

The Firebase Storage rules are configured in `storage.rules` to allow authenticated users to upload and download prescription and report files.

### File Structure
```
Firebase Storage:
├── prescriptions/
│   └── {patientId}/
│       └── {timestamp}_{filename}
└── reports/
    └── {patientId}/
        └── {timestamp}_{filename}
```

### Security Rules
- Only authenticated users can read/write files
- Files are organized by patient ID for better security
- Timestamps prevent filename conflicts

## Setup Instructions

1. Deploy the storage rules to Firebase:
   ```bash
   firebase deploy --only storage
   ```

2. Ensure Firebase Authentication is enabled in your Firebase project

3. The app will automatically handle file uploads and downloads through the UI

## Supported File Types

### Prescriptions
- PDF files (.pdf)
- Document files (.doc, .docx)
- Images (.jpg, .png, .gif)

### Reports
- PDF files (.pdf)
- Document files (.doc, .docx)
- Images (.jpg, .png, .gif)

## Features

- ✅ File upload with progress indication
- ✅ File download and viewing
- ✅ File type validation
- ✅ File size tracking
- ✅ Organized storage structure
- ✅ Secure access control
