# social_signin_kit_kakao

Use the [Kakao Flutter setup guide](https://developers.kakao.com/docs/ko/flutter/getting-started)
to register the Android package and key hash, iOS bundle ID and the app's
`kakao{nativeAppKey}://oauth` return path. Enable Kakao Login and select only
the required consent items.

```dart
import 'package:social_signin_kit_kakao/social_signin_kit_kakao.dart';

Future<void> initializeKakao(String nativeAppKey) =>
    KakaoSdk.init(nativeAppKey: nativeAppKey);

Future<KakaoSignInResult?> chooseKakao() => KakaoSignInAdapter().signIn();
```

Await startup once. On mobile, `signIn()` chooses Talk if installed and Kakao
Account otherwise. Use `useAccount: true` for a separate account choice. A
reported cancellation or denied consent returns `null`. A failure never opens
a second login dialog. Other SDK errors propagate.

Send `accessToken` to your server for [verification](https://developers.kakao.com/docs/ko/kakaologin/rest-api).
With [OpenID Connect](https://developers.kakao.com/docs/ko/kakaologin/utilize),
pass the nonce for the current request and verify the optional ID token. For
Firebase, request a custom token from that server only after verification.
For hosted Supabase OAuth, install only the Supabase module.

[Install with Git or a local path](../README.md) · [Combinations](../integration_example/lib/sign_in_actions.dart) · [한국어 가이드](../../docs/AUTH_INTEGRATION.md)
