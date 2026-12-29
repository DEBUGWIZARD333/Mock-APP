# Breakfast Habit Streak

Flutter app source for `breakfast_habit_streak`.

## Getting started

From this folder, generate the Android and iOS runner projects, then fetch packages:

```powershell
flutter create --project-name breakfast_habit_streak --org com.socselite --platforms=android,ios .
flutter pub get
flutter run
```

The `flutter create` command adds the native runner projects to this existing app.
Android builds require the Android SDK and a connected device or emulator. iOS builds
require macOS and Xcode.

## Design system

Material 3 styles are centralized in `lib/utilities/app_theme.dart`, with reusable
palette, spacing, radius and shadow tokens in `lib/utilities/design_tokens.dart`.
Use `AppCard` from `lib/widgets/app_card.dart` for cards; button and input styles are
provided by the app theme.

## Navigation

GoRouter is configured in `lib/routes/app_router.dart`. Splash, onboarding, login and
registration are entry routes; forgot-password is available from login. Home, Calendar,
Insights and Profile share a stateful four-tab navigation shell. Journal is available as
a pushed page from Home.

## Firebase

Firebase Core initialization is handled by `lib/services/firebase_service.dart`, and
Firebase Auth status is checked by `lib/services/auth_service.dart`. The splash routes
authenticated users to Home and unauthenticated users to Onboarding. Without Firebase
project options, initialization is skipped and the app continues to Onboarding. To
initialize Firebase, pass the client options at run time:

```powershell
flutter run `
  --dart-define=FIREBASE_API_KEY=your-api-key `
  --dart-define=FIREBASE_PROJECT_ID=your-project-id `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id `
  --dart-define=FIREBASE_ANDROID_APP_ID=your-android-app-id `
  --dart-define=FIREBASE_IOS_APP_ID=your-ios-app-id
```

`FIREBASE_STORAGE_BUCKET` is optional. Firebase client API keys and app IDs are not
server secrets; configure appropriate restrictions in the Firebase/Google Cloud
console. Each platform needs its own Firebase app ID.

Email/password registration and login, password reset, and sign-out use Firebase Auth.
Firebase Auth persists the session; startup restores it and GoRouter redirects signed-in
users to Home while protecting app routes from signed-out users.

Before authentication, onboarding collects a required name and optional breakfast
reminder time and weekly goal. Users can skip either optional step. These preferences
are carried through registration or login and saved in `users/{uid}`. The profile
includes `preferredBreakfastReminderTime` (`HH:mm` or null), `weeklyBreakfastGoal`
(1-7 or null), `onboardingCompleted`, and `onboardingCompletedAt`, as well as the
user's name, email, UID and server creation timestamp. Registration creates the profile;
login merges onboarding preferences into an existing profile. The repository includes owner-scoped Firestore and Storage rules in `firestore.rules`
and `storage.rules`. Deploy them with `firebase deploy --only firestore:rules,storage`
from this folder. The settings UI and services surface profile-read and write errors.

The dashboard loads the greeting name from the signed-in user's Firestore profile.
Breakfast entries are stored at
`users/{uid}/breakfastEntries/{YYYY-MM-DD}` with `userId`, `date`, and a server-generated
`completedAt` timestamp. A Firestore transaction and deterministic daily document ID
prevent duplicate entries, and Home reloads the current week's records and displays
today's saved entry. Add a
nested rule like this so owners can read/create entries but cannot overwrite or remove
a daily completion:

```text
match /users/{uid}/breakfastEntries/{entryDate} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow create: if request.auth != null
    && request.auth.uid == uid
    && request.resource.data.keys().hasOnly(['userId', 'date', 'completedAt'])
    && request.resource.data.userId == uid
    && request.resource.data.date == entryDate
    && request.resource.data.completedAt == request.time;
  allow update, delete: if false;
}
```

After a successful completion, the dashboard animates a motivational confirmation,
updates its current statistics, and lets the user open today's entry to view its date
and completion time. Each day is marked Completed when an entry exists, Missed when
the local date has passed without an entry, or Pending for today and future dates.
Streaks, totals, achievements, calendar statuses, and analytics are calculated from
the user's full completion history. The history screen pages older entries from
Firestore.

The breakfast journal stores text in Firestore and optional private photos in Storage.
Photo bytes are loaded through authenticated Storage requests, not public download URLs.
The account deletion flow reauthenticates the user and removes the app's known
Firestore collections, Storage objects, profile document, and Firebase Auth account.
If new private subcollections are added, include them in the account cleanup service.
Breakfast completion records cannot be updated; owners can delete their own records
for account cleanup.

Reminder preferences are stored under the authenticated user's profile and scheduled
as local notifications in the device's timezone. Theme choice is stored locally on
the device. Legal/help pages contain informational text and are not substitutes for
published legal advice or medical advice.

## Checks

```powershell
flutter analyze
flutter test
flutter run
```

The repository's GitHub Actions workflow runs Firestore/Storage emulator rule tests,
formatting, analysis, Flutter tests, and a release Android build on hosted runners.
Add these repository Actions secrets to build an APK connected to your Firebase
Android app:

- `FIREBASE_API_KEY`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_STORAGE_BUCKET` (optional)

The generated APK is uploaded as the `breakfast-habit-streak-android` workflow
artifact. The workflow uses Flutter's default release signing; configure a protected
release keystore before distributing the APK publicly. Authentication credentials
are not included in the build. Enable Email/Password in Firebase Authentication and
create a test account in the app or Firebase Console.
