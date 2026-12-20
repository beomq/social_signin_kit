# Optional sign-in modules

Install only the SDKs your app uses. The [UI package](../README.md) needs
Flutter 3.50+ from 0.3 (Flutter 3.29 to 3.47 apps resolve 0.2.x) and has no
authentication dependencies. Each module below has
its own `pubspec.yaml` and can also be used without the UI package.

[한국어 연동 가이드](../docs/AUTH_INTEGRATION.md) · [Flutter code for six combinations](integration_example/lib/sign_in_actions.dart) · [Setup checklist](https://beomq.github.io/social_signin_kit/landing/index.html#integration)

## Pick a path

| Module | Call from your app | Result | Declared minimum Flutter / Dart |
| --- | --- | --- | --- |
| [Google](social_signin_kit_google/README.md) | `GoogleSignInAdapter().signIn()` | ID token and optional access token | 3.29 / 3.7 |
| [Apple](social_signin_kit_apple/README.md) | `AppleSignInAdapter().signIn()` | Identity token, original nonce, code and available name fields | 3.44 / 3.12 |
| [Kakao](social_signin_kit_kakao/README.md) | `KakaoSignInAdapter().signIn()` | Talk or Account access token and optional OIDC ID token | 3.38 / 3.9 |
| [Naver](social_signin_kit_naver/README.md) | `NaverSignInAdapter().signIn()` | Locally checked access token | 3.41 / 3.7.2 |
| [Firebase](social_signin_kit_firebase/README.md) | `FirebaseSignInAdapter()` | Firebase Auth `UserCredential` | 3.44 / 3.12 |
| [Supabase](social_signin_kit_supabase/README.md) | `SupabaseSignInAdapter()` | Native exchange returns a `Session`. OAuth launches a browser. | 3.35 / 3.9 |

These are package constraints. Check the native plugins in your app's
`pubspec.lock` before choosing deployment targets. A Flutter 3.47.9 app with
all six modules built with Android `minSdk 24`, `compileSdk 36` and an iOS 15.0
deployment target. A smaller selection can have different requirements.
The [Naver setup notes](social_signin_kit_naver/README.md) cover the Kotlin
warning seen in that build. Your app supplies the provider configuration,
permitted logos and any token-minting server.

- **Existing auth service** — reuse its handler. No adapter is required.
- **Your server** — choose a provider adapter. Verify the credential and
  identify the member on the server before issuing an app session.
- **Firebase** — use Google + Firebase on mobile, or just Firebase for its
  Google web popup or managed Apple flow. Kakao and Naver need a trusted
  server to exchange their credentials for Firebase custom tokens.
- **Supabase** — the hosted OAuth path for Google, Apple or Kakao needs only
  the Supabase module. Native Google or Apple also needs the corresponding
  provider adapter. This example has no direct Naver-to-Supabase exchange.

## Install from a checkout or pinned Git revision

These modules are **unpublished** (`publish_to: none`). For a local checkout
next to your Flutter application, add the following to the app's `pubspec.yaml`.
Adjust the relative paths to reflect your checkout. The UI can stay on pub.dev.

```yaml
dependencies:
  social_signin_kit: ^0.2.2
  social_signin_kit_google:
    path: ../social_signin_kit/packages/social_signin_kit_google
  social_signin_kit_firebase:
    path: ../social_signin_kit/packages/social_signin_kit_firebase
```

For Git, [generate the entries for your selection](https://beomq.github.io/social_signin_kit/landing/index.html?lang=en#integration)
or use this Google example. The revision below contains all six SDK modules.
Pin each module to the same reviewed commit.

```yaml
dependencies:
  social_signin_kit_google:
    git:
      url: https://github.com/beomq/social_signin_kit.git
      ref: 6672cda2d187c1ad94ff5a92c61aa3f202a3643c
      path: packages/social_signin_kit_google
```

Run `flutter pub get` in your app. Import the SDK directly only when the
app also declares that SDK as a direct dependency. Configure Firebase or
Supabase through the app's usual initialization code before constructing an
adapter. The individual READMEs link to the platform instructions.

## Wire a mobile Google button to Firebase

The app must already initialize Firebase and supply a permitted, registered
logo asset. Await `GoogleSignIn.instance.initialize()` once at startup with the
client configuration for your app. In the login screen's `State`, use the same
guard across all sign-in buttons. This example assumes the app's existing
Firebase auth listener handles navigation.
If the account can change while the screen stays mounted, also check the
attempt ID before exchanging credentials, as in the
[combined example](integration_example/README.md). Serialize session changes
in the app's auth service so a second request waits for an ongoing exchange.
The snippet imports `material_ui`, which `flutter create` adds from Flutter
3.50. On older Flutter, import `package:flutter/material.dart` instead.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:social_signin_kit/social_signin_kit.dart';
import 'package:social_signin_kit_google/social_signin_kit_google.dart';
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';
```

```dart
final google = GoogleSignInAdapter();
final firebase = FirebaseSignInAdapter();
bool busy = false;

Future<void> handleGooglePressed() async {
  if (busy) return;
  setState(() => busy = true);
  try {
    final result = await google.signIn();
    if (result == null || !mounted) return;
    await firebase.signInWithGoogleIdToken(result.idToken);
  } catch (_) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sign-in failed. Please try again.')),
    );
  } finally {
    if (mounted) setState(() => busy = false);
  }
}

@override
Widget build(BuildContext context) => SocialButton(
  social: Social.google,
  logo: 'assets/social/google.png',
  isLoading: busy,
  onPressed: google.supportsButton ? handleGooglePressed : null,
);
```

On web, pick Firebase's popup **or** the Google SDK's rendered button.
For a cross-provider example with cancellation, server rejection, retry and
disposal, run `fvm flutter run -d chrome` from [example](../example) and expand
**Simulated sign-in**. It works offline without an auth project.

## Verify your app

1. Confirm the mobile app ID, signing keys or URL schemes and authorized return
   URLs. Initialize only the selected SDKs. Keep server credentials off the client.
2. Exercise consent, cancellation, rejected verification, browser dismissal,
   app restart and retry on the target platforms. Ensure one tap opens one flow.
3. Confirm the actual app user and session before navigating. Keep service
   connections and sign-in separate. Do not log credentials, SDK responses or
   full redirect URLs.
4. Run `fvm flutter analyze` and `fvm flutter test` in each selected module.
   The [combined consumer](integration_example) checks package resolution and
   credential handoffs with SDK doubles. It does not authenticate real accounts.
