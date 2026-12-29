# Breakfast Habit Streak

A Flutter breakfast habit tracker that stores profile information, completions,
journal entries, reminder preferences, and photos locally on the device. The app
does not require an account, network access, Firebase configuration, or login.
Local records do not sync to other devices.

## Features

- Completed, Missed, and Pending daily statuses based on the device's local date.
- Local completion history, streaks, milestone achievements, calendar, and analytics.
- Breakfast journal entries with optional private, on-device photos.
- Scheduled local reminders and notification history.
- Profile, theme settings, healthy breakfast tips, and explicit local-data deletion.

## Development

From this folder, run:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

If the native Android runner is absent, generate it with:

```powershell
flutter create --project-name breakfast_habit_streak --org com.socselite --platforms=android .
```

Android builds require the Android SDK. Release APKs can be built with
`flutter build apk --release`. GitHub Actions runs formatting, analysis, tests, and
builds an APK artifact without Firebase credentials.

## Storage and privacy

Structured app data is saved using SharedPreferences. Journal and profile photos are
copied into the app's private documents directory. Use **Delete all local data** on
the Profile screen to remove the app's saved records and photos. Uninstalling the app
or clearing its storage may also permanently remove this data.

Material 3 styles are centralized in `lib/utilities/app_theme.dart`, reusable design
tokens are in `lib/utilities/design_tokens.dart`, and GoRouter navigation is defined
in `lib/routes/app_router.dart`.
