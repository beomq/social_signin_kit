# social_signin_kit_google

Use the [Google Sign-In 7.x SDK](https://pub.dev/packages/google_sign_in/versions/7.2.0)
on Android and iOS. Configure the [Android signing SHA, package name and web client](https://pub.dev/packages/google_sign_in_android)
or [iOS client and URL scheme](https://pub.dev/packages/google_sign_in_ios).

```dart
import 'package:social_signin_kit_google/social_signin_kit_google.dart';

// Call once at startup. Supply the client IDs required by the host app.
Future<void> initializeGoogle(String webClientId) =>
    GoogleSignIn.instance.initialize(serverClientId: webClientId);

Future<GoogleSignInResult?> selectAccount() => GoogleSignInAdapter().signIn();
```

Wait for initialization before enabling a button. When `supportsButton` is
false, use the [SDK-rendered web button and authenticationEvents](https://pub.dev/packages/google_sign_in_web)
or a hosted auth flow. Calling `signIn()` there throws `UnsupportedError`.

An SDK cancellation returns `null`. Check client configuration if Android
repeatedly reports cancellation after account selection. On success, exchange
`result.idToken` with Firebase or your server. The default path requests no
additional API scopes. For a native Supabase exchange pass
`accessTokenScopes: ['openid']` and use the access token from the same result.
The adapter checks prior consent before requesting authorization. Handle
other SDK failures and a missing token as errors. Never log the result.

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
