# Sela Plus Mobile App

Native Flutter app for Sela Plus students and teachers.

## Scope

- Arabic-only interface.
- RTL forced at app root.
- Student and teacher roles only.
- Talks only to the secure API v1.
- No production account testing unless explicitly approved.

## Requirements

- Flutter 3.44 or newer.
- Android SDK installed.
- A reachable API v1 server.

The current default API URL is:

```text
https://sela-plus.ly/api/v1/
```

Override it for local/staging runs:

```powershell
C:\src\flutter\bin\flutter.bat run --dart-define=SELA_API_BASE_URL=https://example.test/api/v1/
```

The URL must use HTTPS. Non-HTTPS URLs are rejected by the app client.

## Development Commands

Resolve dependencies:

```powershell
C:\src\flutter\bin\flutter.bat pub get
```

On this Windows machine, Flutter may report generated iOS/desktop ephemeral cleanup warnings after dependencies are resolved. Android-focused commands can continue with `--no-pub` once `.dart_tool/package_config.json` exists.

Analyze:

```powershell
C:\src\flutter\bin\flutter.bat analyze --no-pub
```

Run tests:

```powershell
C:\src\flutter\bin\flutter.bat test --no-pub --no-test-assets
```

Build debug APK:

```powershell
C:\src\flutter\bin\flutter.bat build apk --debug --no-pub
```

Output:

```text
build\app\outputs\flutter-apk\app-debug.apk
```

## Release Build

Create Android signing files outside the repository. Do not commit keystores or passwords.

Then build with obfuscation and split debug symbols:

```powershell
C:\src\flutter\bin\flutter.bat build apk --release --obfuscate --split-debug-info=build\symbols --dart-define=SELA_API_BASE_URL=https://sela-plus.ly/api/v1/
```

## Current Screens

Shared:

- Login
- Biometric/PIN unlock after cold start or 30 seconds in background
- Messages
- Events

Student:

- Home
- Timetable
- Homework
- Marks
- Attendance
- Invoices
- More/logout

Teacher:

- Home
- Assignments
- Attendance register
- Homework list/create/delete
- Messages
- More/logout

## Notes

- The live API has not yet been uploaded or tested against the production database.
- Develop against mocks/staging until the user approves live-account testing.
- Treat all server-provided text as plain text.
