# social_signin_kit_naver

Follow the [Naver developer guide](https://developers.naver.com/docs/login/devguide/devguide.md)
and [flutter_naver_login 2.2.0](https://pub.dev/packages/flutter_naver_login/versions/2.2.0).
Configure the app before enabling its button. Version 2.2.0 reads the host
configuration when the native plugin registers.

- **Android** — register the package name. Check the `application` metadata
  `com.naver.sdk.clientId`, `com.naver.sdk.clientSecret` and
  `com.naver.sdk.clientName` in the merged manifest for the selected build.
- **iOS 15+** — check `NidClientID`, `NidClientSecret`, `NidAppName` and
  `NidUrlScheme` in `Info.plist`. Match the URL type and console callback to
  that scheme. The plugin handles callbacks from AppDelegate and SceneDelegate.
  Avoid registering a second handler for the same Naver URL.

Keep configuration values out of exported checklists and logs. Treat values
bundled with a mobile app as recoverable. Keep server credentials on the server.

Flutter 3.47.9 built the Android debug APK with a warning about the Kotlin
Gradle Plugin used by `flutter_naver_login` 2.2.0. If your build requires
[built-in Kotlin](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers),
check compatibility with your resolved plugin version before adoption.

```dart
import 'package:social_signin_kit_naver/social_signin_kit_naver.dart';

Future<NaverSignInResult?> chooseNaver() =>
    const NaverSignInAdapter().signIn();
```

A logged-out result returns `null`. The plugin can report a dismissal as an
error on some platforms. The adapter does not infer cancellation from
translated messages. A token is fetched separately only after a successful
login that returned no token object. Blank or expired tokens fail the request.

Pass `result.accessToken` to your trusted server. Verify the provider identity
and resolve the app user even if the user did not consent to sharing an email.
A local expiry check alone cannot establish identity. Never put the provider
token into Firebase's custom-token method or into logs.

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
