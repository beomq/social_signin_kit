<img src="https://raw.githubusercontent.com/beomq/social_signin_kit/main/logo.png" alt="social_signin_kit logo" width="96">

# social_signin_kit

Build sign-in and account connection buttons in Flutter. Choose from **35
providers**, use English or Korean labels, and connect each button to a
callback in your app. The UI package depends only on Flutter and its
`material_ui` package.

[Try the button builder](https://beomq.github.io/social_signin_kit/landing/index.html?lang=en) · [Get started](https://beomq.github.io/social_signin_kit/landing/getting-started.html?lang=en) · [한국어 연동 가이드](https://github.com/beomq/social_signin_kit/blob/main/docs/AUTH_INTEGRATION.md)

![Flutter buttons with English labels and rounded corners alongside Korean labels and pill shapes](https://raw.githubusercontent.com/beomq/social_signin_kit/main/docs/images/buttons-preview.png)

The preview uses Material icons. Bring your own permitted logos for production.
The package ships no brand images or authentication SDKs.

## Install

Run this in your app directory. Pub picks the newest release that supports
your Flutter SDK.

```sh
flutter pub add social_signin_kit
```

| Your app | Release |
| --- | --- |
| Flutter 3.50 or later, Dart 3.14 or later | 0.3.x |
| Flutter 3.29 to 3.47, Dart 3.7 or later | 0.2.x |

Version 0.3 is tested on Flutter 3.50.0 and on the latest stable release. It
builds the buttons with the standalone
[`material_ui`](https://pub.dev/packages/material_ui) package, which replaces
the deprecated `package:flutter/material.dart`. Apps that have not migrated yet
keep working, and the labels still use the app font. To migrate an app, run
`dart fix --apply --code=migrate_design_widgets`.

## Try a button

Paste this into `lib/main.dart` of an app created by `flutter create` on
Flutter 3.50 or later. Tap the button to see the callback run. This demo needs
no logo files or provider credentials.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

void main() => runApp(const MaterialApp(home: SignInPage()));

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          child: SocialButton.custom(
            social: Social.google,
            logo: const Icon(Icons.key_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Google button pressed')),
              );
            },
          ),
        ),
      ),
    );
  }
}
```

If you already have a sign-in service, call it from `onPressed`. If you're
starting from scratch, [choose an authentication flow](#connect-to-an-authentication-service).

## Use your own logos and handlers

Register files you have permission to use in the app's `pubspec.yaml`.

```yaml
flutter:
  assets:
    - assets/social/google.png
    - assets/social/kakao.png
```

Use one callback per provider. Let the app track the pending action so
that only the active button shows a spinner and the others stay disabled.

```dart
import 'package:flutter/widgets.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

Widget signInButtons({
  required VoidCallback onGoogle,
  required VoidCallback onKakao,
  Social? pending,
}) {
  return SocialButtonList.vertical(
    items: [
      SocialButton(
        social: Social.google,
        logo: 'assets/social/google.png',
        isLoading: pending == Social.google,
        onPressed: pending == null ? onGoogle : null,
      ),
      SocialButton(
        social: Social.kakao,
        logo: 'assets/social/kakao.png',
        isLoading: pending == Social.kakao,
        onPressed: pending == null ? onKakao : null,
      ),
    ],
  );
}
```

Set `pending` before starting a request. Clear it after cancellation or an
error so the user can try again. Navigate once your app confirms a session.
For a service connection such as a Notion workspace, keep the current user
signed in while linking the service.

## Connect to an authentication service

The six [optional SDK modules](https://github.com/beomq/social_signin_kit/tree/main/packages)
are separate Git or local path dependencies. Each has its own Flutter and
Dart requirements. Install only the modules for your flow.

| What your app needs | Modules to install | What happens next |
| --- | --- | --- |
| Existing sign-in handler | None | Call it from `onPressed`. |
| Native sign-in with your server | [Google](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_google), [Apple](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_apple), [Kakao](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_kakao) or [Naver](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_naver) | Your server verifies the credential and issues the session. |
| Google on mobile with Firebase | Google + [Firebase](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_firebase) | Exchange the Google ID token for a Firebase session. |
| Google popup on web or Firebase-managed Apple sign-in | Firebase | Let Firebase handle the provider flow. |
| Kakao or Naver on mobile with Firebase | Kakao or Naver + Firebase | Your server verifies the credential and issues a Firebase custom token. |
| Google, Apple or Kakao through hosted OAuth | [Supabase](https://github.com/beomq/social_signin_kit/tree/main/packages/social_signin_kit_supabase) | Confirm the Supabase session after the redirect. |

[Generate the installation YAML and checklist](https://beomq.github.io/social_signin_kit/landing/index.html?lang=en#integration)
by selecting the platform and authentication service. Merge the generated
entries into `dependencies`, configure the provider and initialize the SDKs.
The [Dart examples](https://github.com/beomq/social_signin_kit/blob/main/packages/integration_example/lib/sign_in_actions.dart)
also cover native Google and Apple with Supabase.

On web with `google_sign_in_web`, use the SDK's `renderButton()` and
authentication events. Check the [provider guide](https://beomq.github.io/social_signin_kit/landing/providers.html?lang=en)
before shipping. Some providers require their own controls or artwork.
A style preset does not imply provider approval.

## Customize the buttons

| Setting | Behavior |
| --- | --- |
| Layout | `SocialButtonList.vertical` stretches labelled buttons. `SocialButtonList.horizontal` defaults to circles. |
| Shape | Choose `rounded`, `pill` or `circle`. A circle keeps a tooltip and accessible name. Check `capabilities.shapeSupport` for provider guidance. |
| Appearance | Choose `providerDefault`, `light` or `dark`. An unavailable palette falls back to `providerDefault` and keeps your logo. |
| Language | The app locale selects Korean for `ko` and English otherwise. Override `locale`, `label` or `semanticLabel` per button. |
| Logo | Pass an asset path to `SocialButton` or a widget to `SocialButton.custom`. For a wide logo on a labelled button, set `logoAspectRatio` to width divided by height. |
| State and focus | Pass `null` to `onPressed` to disable a button. Use `isLoading` during a request and `focusNode` or `autofocus` for keyboard focus. |

## Examples and help

- [Flutter example app](https://github.com/beomq/social_signin_kit/tree/main/example) with a simulated sign-in flow you can try offline
- [API](https://github.com/beomq/social_signin_kit/blob/main/docs/API.md) · [Localization](https://github.com/beomq/social_signin_kit/blob/main/docs/LOCALIZATION.md) · [States and accessibility](https://github.com/beomq/social_signin_kit/blob/main/docs/STATES.md)
- [Logo usage](https://github.com/beomq/social_signin_kit/blob/main/docs/ASSETS.md) · [Troubleshooting](https://github.com/beomq/social_signin_kit/blob/main/docs/TROUBLESHOOTING.md) · [Migration](https://github.com/beomq/social_signin_kit/blob/main/docs/MIGRATION.md)
- [Agent instructions](https://github.com/beomq/social_signin_kit/blob/main/docs/AGENT_SETUP.md) and [JSON export format](https://github.com/beomq/social_signin_kit/blob/main/docs/LANDING_ASSETS.md)
