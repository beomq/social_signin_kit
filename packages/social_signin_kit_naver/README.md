# social_signin_kit_naver

Follow the [Naver developer guide](https://developers.naver.com/docs/login/devguide/devguide.md)
and [flutter_naver_login 2.2.0](https://pub.dev/packages/flutter_naver_login/versions/2.2.0).
Configure the app's Android package and iOS URL scheme. The iOS plugin requires
iOS 15 or later. This adapter targets Android and iOS.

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
