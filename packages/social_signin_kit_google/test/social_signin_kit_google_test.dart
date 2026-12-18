import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_signin_kit_google/social_signin_kit_google.dart';

class _Google extends Mock implements GoogleSignIn {}

class _Account extends Mock implements GoogleSignInAccount {}

class _Authorization extends Mock implements GoogleSignInAuthorizationClient {}

void main() {
  late _Google sdk;
  late _Account account;
  late GoogleSignInAdapter adapter;

  setUp(() {
    sdk = _Google();
    account = _Account();
    adapter = GoogleSignInAdapter(sdk);
    when(sdk.supportsAuthenticate).thenReturn(true);
    when(
      () => sdk.authenticate(scopeHint: any(named: 'scopeHint')),
    ).thenAnswer((_) async => account);
    when(
      () => account.authentication,
    ).thenReturn(const GoogleSignInAuthentication(idToken: 'test-id-token'));
  });

  test('gets an ID token without requesting API access by default', () async {
    final result = await adapter.signIn();
    expect(result?.idToken, 'test-id-token');
    expect(result?.accessToken, isNull);
    expect(result.toString(), isNot(contains('test-id-token')));
    verifyNever(() => account.authorizationClient);
  });

  test('uses existing consent before asking for explicit scopes', () async {
    final auth = _Authorization();
    when(() => account.authorizationClient).thenReturn(auth);
    const scopes = ['openid'];
    when(
      () => auth.authorizationForScopes(scopes),
    ).thenAnswer((_) async => null);
    when(() => auth.authorizeScopes(scopes)).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'test-access'),
    );
    final result = await adapter.signIn(accessTokenScopes: scopes);
    expect(result?.accessToken, 'test-access');
    verifyInOrder([
      () => sdk.authenticate(scopeHint: scopes),
      () => auth.authorizationForScopes(scopes),
      () => auth.authorizeScopes(scopes),
    ]);
  });

  test('uses a preexisting grant without another consent prompt', () async {
    final auth = _Authorization();
    when(() => account.authorizationClient).thenReturn(auth);
    const scopes = ['openid'];
    when(() => auth.authorizationForScopes(scopes)).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'granted'),
    );
    expect(
      (await adapter.signIn(accessTokenScopes: scopes))?.accessToken,
      'granted',
    );
    verifyNever(() => auth.authorizeScopes(any()));
  });

  test('no partial credentials after missing or declined access', () async {
    final auth = _Authorization();
    when(() => account.authorizationClient).thenReturn(auth);
    const scopes = ['openid'];
    when(
      () => auth.authorizationForScopes(scopes),
    ).thenAnswer((_) async => null);
    when(() => auth.authorizeScopes(scopes)).thenAnswer(
      (_) async => const GoogleSignInClientAuthorization(accessToken: ' '),
    );
    await expectLater(
      adapter.signIn(accessTokenScopes: scopes),
      throwsStateError,
    );
    when(() => auth.authorizeScopes(scopes)).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    );
    expect(await adapter.signIn(accessTokenScopes: scopes), isNull);
  });

  test('cancellation returns null, configuration errors propagate', () async {
    for (final code in [
      GoogleSignInExceptionCode.canceled,
      GoogleSignInExceptionCode.clientConfigurationError,
    ]) {
      final error = GoogleSignInException(code: code);
      when(
        () => sdk.authenticate(scopeHint: any(named: 'scopeHint')),
      ).thenThrow(error);
      if (code == GoogleSignInExceptionCode.canceled) {
        expect(await adapter.signIn(), isNull);
      } else {
        await expectLater(adapter.signIn(), throwsA(same(error)));
      }
    }
  });

  test('SDK-rendered sign-in never calls authenticate', () async {
    when(sdk.supportsAuthenticate).thenReturn(false);
    await expectLater(adapter.signIn(), throwsUnsupportedError);
    verifyNever(() => sdk.authenticate(scopeHint: any(named: 'scopeHint')));
  });

  test('an absent ID token is a failure, not a cancellation', () async {
    when(
      () => account.authentication,
    ).thenReturn(const GoogleSignInAuthentication(idToken: null));
    await expectLater(adapter.signIn(), throwsStateError);
  });
}
