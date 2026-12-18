# social_signin_kit_supabase

[Initialize Supabase](https://supabase.com/docs/reference/dart/initializing)
in the host app with the project URL and publishable key. Inject an existing
`GoTrueClient` or use `SupabaseSignInAdapter()` after initialization.

## Hosted OAuth

Configure [Google](https://supabase.com/docs/guides/auth/social-sign-in/auth-google),
[Apple](https://supabase.com/docs/guides/auth/social-sign-in/auth-apple) or
[Kakao](https://supabase.com/docs/guides/auth/social-sign-in/auth-kakao) in
Supabase. Register the Supabase callback in the provider console. Separately,
allow the app return URL in Supabase and set up [deep links](https://supabase.com/docs/guides/auth/native-mobile-deep-linking).
For Apple web OAuth, schedule client secret rotation before expiration.

```dart
import 'dart:async';
import 'package:social_signin_kit_supabase/social_signin_kit_supabase.dart';

StreamSubscription<Session> observeSignIns(
  SupabaseSignInAdapter auth,
  void Function(Session) onSession,
  void Function(Object, StackTrace) onError,
) => auth.signedInSessions.listen(onSession, onError: onError);

Future<void> openKakao(SupabaseSignInAdapter auth, Uri returnUri) =>
    auth.launchOAuth(OAuthProvider.kakao, redirectTo: returnUri);
```

Start the listener once **before** launching, keep its subscription, and call
`cancel()` on disposal. If the app already listens to [onAuthStateChange](https://supabase.com/docs/reference/dart/auth-onauthstatechange),
use that listener. Handle stream errors and existing sessions on startup.

`launchOAuth` finishes after opening the browser and throws if it fails to
open. A closed browser may produce no callback. Offer an explicit way to stop
waiting. `signedInSessions` forwards non-null `signedIn` events for the whole
client. An event can repeat or belong to another operation. Reconcile the
active app session before changing screens, including after web redirects.

## Native tokens

For [native login](https://supabase.com/docs/reference/dart/auth-signinwithidtoken),
`signInWithGoogleIdToken` requires the ID token and access token from the same
attempt. `signInWithAppleIdToken` requires the ID token and unhashed nonce.
Both return a non-null `Session` or fail. Do not also start hosted OAuth.

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
