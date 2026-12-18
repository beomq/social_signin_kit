# social_signin_kit_apple

Configure the [Apple capability](https://developer.apple.com/help/account/capabilities/about-sign-in-with-apple/)
and follow [sign_in_with_apple 8.2.0](https://pub.dev/packages/sign_in_with_apple/versions/8.2.0).
For iOS, enable the capability on the app target. For Android and web, register
a Services ID, domain and HTTPS return URL. Configure the Android callback
activity and server redirect, or load the Apple JS SDK on web.

```dart
import 'package:social_signin_kit_apple/social_signin_kit_apple.dart';

Future<AppleSignInResult?> chooseApple({WebAuthenticationOptions? web}) =>
    const AppleSignInAdapter().signIn(
      scopes: [AppleIDAuthorizationScopes.email],
      webAuthenticationOptions: web,
    );
```

Pass `WebAuthenticationOptions(clientId: servicesId, redirectUri: returnUri)`
on Android and web. Request only the user fields you need. Name and email
may be unavailable after the initial authorization.

Each attempt uses a new state and SHA-256 nonce. A mismatched state or missing
ID token fails. Send the returned `idToken` and **raw** `rawNonce` together to
Firebase or Supabase. A custom backend must perform its own Apple verification.
Handle the authorization code as a secret.

Explicit SDK cancellation returns `null`. Popup dismissal may surface as an
SDK error, and closing the Android browser can leave the request pending.
Let the user leave or retry and ignore outdated completions. If Firebase
manages Apple sign-in, use its module alone.

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
