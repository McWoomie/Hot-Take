# Hot Take

A Flutter web app where people post an opinion and the crowd chooses one of
two sides. Debates and votes are persisted in Cloud Firestore.

## Run in Chrome

## Firebase setup

1. Create a Firebase project and enable **Cloud Firestore** and **Anonymous**
   sign-in in Authentication.
2. Install the Firebase CLI, then run `dart pub global activate flutterfire_cli`
   and `flutterfire configure` from this directory. It replaces
   `lib/firebase_options.dart` with your project configuration.
3. Deploy the included security rules with `firebase deploy --only
   firestore:rules` (or paste `firestore.rules` into the Firebase console).

Or, without overwriting `lib/firebase_options.dart`, run:

```powershell
flutter pub get
flutter run -d chrome --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=... --dart-define=FIREBASE_MESSAGING_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=... --dart-define=FIREBASE_AUTH_DOMAIN=... --dart-define=FIREBASE_STORAGE_BUCKET=...
```

The first authenticated visitor creates the three original sample debates if
the `opinions` collection is empty. Votes use an authenticated Firestore
transaction, so a browser can switch sides without inflating the total.

The current rules allow authenticated clients to update vote totals in order
for the transaction to work. Before a public launch, move tally updates to a
trusted Cloud Function and deny direct opinion updates in the Firestore rules.
