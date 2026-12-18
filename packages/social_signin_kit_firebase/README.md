# social_signin_kit_firebase

[Configure and initialize Firebase](https://firebase.google.com/docs/auth/flutter/start)
in the host app, then enable each selected [provider](https://firebase.google.com/docs/auth/flutter/federated-auth).
`FirebaseSignInAdapter()` uses the default Firebase Auth instance. Pass an
existing `FirebaseAuth` instance to target a different app or emulator.

```dart
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';

Future<UserCredential> signInWithApple() =>
    FirebaseSignInAdapter().signInWithApple();

Future<UserCredential> signInWithGoogleOnWeb() =>
    FirebaseSignInAdapter().signInWithGooglePopup();
```

Start a web popup directly from a user gesture. Managed Apple sign-in runs
the provider flow on mobile and a popup on web. Call one entry point per tap.

- **Native Google** — pass the Google ID token to `signInWithGoogleIdToken`.
- **Separate Apple SDK flow** — use `signInWithAppleIdToken` with the ID token
  and the original nonce. Pass given and family names if supplied on first use.
- **Kakao or Naver** — send the provider credential to your trusted server for
  verification and member lookup. Only that server should [mint a Firebase
  custom token](https://firebase.google.com/docs/auth/admin/create-custom-tokens).
  Pass its response to `signInWithCustomToken`. A provider access token cannot
  substitute for a Firebase custom token.

Empty inputs throw `ArgumentError`. Handle Firebase exceptions, including
dismissed popups and configuration errors, in the app. Drive navigation from
one place. When adding a provider to the current member, use the SDK's
[account-linking API](https://firebase.google.com/docs/auth/flutter/account-linking).

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
