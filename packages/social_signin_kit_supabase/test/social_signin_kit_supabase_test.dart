import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_signin_kit_supabase/social_signin_kit_supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _Auth extends Mock implements GoTrueClient {}

class _Session extends Mock implements Session {}

class _User extends Mock implements User {}

class _Launcher extends UrlLauncherPlatform {
  @override
  LinkDelegate? get linkDelegate => null;

  final launches = <(String, PreferredLaunchMode)>[];
  bool opened = true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launches.add((url, options.mode));
    return opened;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late SupabaseSignInAdapter adapter;
  final session = _Session();

  setUp(() {
    auth = _Auth();
    when(() => session.user).thenReturn(_User());
    adapter = SupabaseSignInAdapter(auth);
  });

  test('Kakao launch and signed-in session are different events', () async {
    final original = UrlLauncherPlatform.instance;
    final browser = _Launcher();
    UrlLauncherPlatform.instance = browser;
    addTearDown(() => UrlLauncherPlatform.instance = original);
    const redirect = 'com.example.app://auth';
    when(
      () => auth.getOAuthSignInUrl(
        provider: OAuthProvider.kakao,
        redirectTo: redirect,
      ),
    ).thenAnswer(
      (_) async => const OAuthResponse(
        provider: OAuthProvider.kakao,
        url: 'https://example.com/auth',
      ),
    );
    when(() => auth.onAuthStateChange).thenAnswer(
      (_) => Stream.fromIterable([
        AuthState(AuthChangeEvent.initialSession, session),
        const AuthState(AuthChangeEvent.signedIn, null),
        AuthState(AuthChangeEvent.tokenRefreshed, session),
        AuthState(AuthChangeEvent.signedIn, session),
      ]),
    );
    final completed = expectLater(
      adapter.signedInSessions,
      emitsInOrder([session, emitsDone]),
    );
    await adapter.launchOAuth(
      OAuthProvider.kakao,
      redirectTo: Uri.parse(redirect),
    );
    expect(browser.launches, [
      (
        'https://example.com/auth',
        kIsWeb
            ? PreferredLaunchMode.platformDefault
            : PreferredLaunchMode.externalApplication,
      ),
    ]);
    await completed;
    browser.opened = false;
    await expectLater(
      adapter.launchOAuth(OAuthProvider.kakao, redirectTo: Uri.parse(redirect)),
      throwsStateError,
    );
  });

  test('preserves auth stream errors', () async {
    final error = StateError('offline');
    when(() => auth.onAuthStateChange).thenAnswer((_) => Stream.error(error));
    await expectLater(adapter.signedInSessions, emitsError(same(error)));
  });

  test(
    'Google sends both tokens and Apple sends the unmodified nonce',
    () async {
      when(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: 'id',
          accessToken: 'access',
        ),
      ).thenAnswer((_) async => AuthResponse(session: session));
      when(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.apple,
          idToken: 'apple',
          nonce: 'raw',
        ),
      ).thenAnswer((_) async => AuthResponse(session: session));
      expect(
        await adapter.signInWithGoogleIdToken(
          idToken: 'id',
          accessToken: 'access',
        ),
        same(session),
      );
      expect(
        await adapter.signInWithAppleIdToken(idToken: 'apple', rawNonce: 'raw'),
        same(session),
      );
    },
  );

  test('missing credentials and responses without a session fail', () async {
    await expectLater(
      adapter.signInWithGoogleIdToken(idToken: 'id', accessToken: ''),
      throwsArgumentError,
    );
    await expectLater(
      adapter.signInWithAppleIdToken(idToken: '', rawNonce: 'raw'),
      throwsArgumentError,
    );
    when(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: 'id',
        nonce: 'nonce',
      ),
    ).thenAnswer((_) async => AuthResponse());
    await expectLater(
      adapter.signInWithAppleIdToken(idToken: 'id', rawNonce: 'nonce'),
      throwsStateError,
    );
  });
}
