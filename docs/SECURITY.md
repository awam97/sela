# Security Notes

## Token Storage

- Access and refresh tokens are stored only through `flutter_secure_storage`.
- Android uses the package's secure default `AndroidOptions`, backed by Android secure storage.
- Tokens are never logged.
- Logout calls `POST auth/logout` and then clears local secure storage.

## Refresh Flow

- The Dio interceptor adds `Authorization: Bearer <access_token>` for authenticated requests.
- On a `401`, the app performs a single-flight refresh: only one refresh request is allowed at a time.
- Requests that hit `401` wait for the same refresh result and retry once.
- `invalid_refresh`, `session_revoked`, and `account_disabled` clear local tokens and return the user to login.

## Local Unlock

- The app asks for biometric or device credential unlock on cold start when a saved session exists.
- The app asks again after more than 30 seconds in the background.
- Device credential fallback is enabled.
- Screenshot blocking is intentionally not implemented.
- Certificate pinning is intentionally not implemented.

## Network

- API base URLs must use HTTPS.
- Android has `android:usesCleartextTraffic="false"`.
- Android backups are disabled with `android:allowBackup="false"`.

## Release

- Use obfuscation for release builds:

```powershell
C:\src\flutter\bin\flutter.bat build apk --release --obfuscate --split-debug-info=build\symbols --dart-define=SELA_API_BASE_URL=https://sela-plus.ly/api/v1/
```

- Keep keystores, passwords, and generated symbol archives out of git unless a separate secure storage process is approved.
