# ApexCore App

Spark-safe Firebase MVP for browsing externally hosted media assets.

## Firebase setup

The app is prepared for Firebase but intentionally does not include project secrets or generated Firebase config yet.

Required Firebase inputs:

- Spark-plan Firebase project ID.
- Authentication enabled for Anonymous and Google providers.
- Firestore database in production mode and the chosen region.
- Android package name: `com.apexcore.app`.
- iOS bundle identifier: `com.apexcore.app`.
- Web app config if the admin form is used on Flutter web.
- Android SHA-1/SHA-256 fingerprints for Google Sign-In.
- iOS reversed client ID URL scheme from `GoogleService-Info.plist`.
- At least one admin UID stored as `config/admins/uids/{uid}`. Create the first admin document from the Firebase Console or Admin SDK because client rules only let existing admins manage the allow-list.

Recommended activation commands:

```sh
dart pub global activate flutterfire_cli
flutterfire configure \
  --project=<firebase-project-id> \
  --out=lib/firebase_options.dart \
  --ios-bundle-id=com.apexcore.app \
  --android-package-name=com.apexcore.app \
  --platforms=android,ios,web
firebase deploy --only firestore:rules,firestore:indexes
```

Do not enable Firebase Storage or Cloud Functions for the MVP. Media files must be hosted externally over HTTPS, then entered in the admin form as URLs. Until media is hosted, the feed intentionally starts empty.
