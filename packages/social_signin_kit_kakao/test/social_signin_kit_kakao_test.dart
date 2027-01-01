import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_signin_kit_kakao/social_signin_kit_kakao.dart';

class _Api extends Mock implements UserApi {}

void main() {
  late _Api api;
  late KakaoSignInAdapter adapter;
  final token = OAuthToken(
    'test-access',
    DateTime.utc(2099),
    'test-refresh',
    null,
    null,
    idToken: 'test-id',
  );

  setUp(() {
    api = _Api();
    adapter = KakaoSignInAdapter(
      userApi: api,
      isTalkInstalled: () async => true,
    );
  });

  test(
    'Talk gets the nonce and only short-lived credentials leave the adapter',
    () async {
      when(
        () => api.loginWithKakaoTalk(nonce: 'requested'),
      ).thenAnswer((_) async => token);
      final result = await adapter.signIn(nonce: 'requested');
      expect(result?.accessToken, 'test-access');
      expect(result?.idToken, 'test-id');
      expect(result.toString(), isNot(contains('test-')));
      verifyNever(() => api.loginWithKakaoAccount());
    },
  );

  test('uses the account flow without opening Talk when unavailable', () async {
    adapter = KakaoSignInAdapter(
      userApi: api,
      isTalkInstalled: () async => false,
    );
    when(
      () => api.loginWithKakaoAccount(nonce: 'requested'),
    ).thenAnswer((_) async => token);
    expect(
      (await adapter.signIn(nonce: 'requested'))?.accessToken,
      'test-access',
    );
    verifyNever(() => api.loginWithKakaoTalk());
  });

  test('an explicit account choice never probes Talk', () async {
    adapter = KakaoSignInAdapter(
      userApi: api,
      isTalkInstalled: () async => fail('Talk was not requested'),
    );
    when(() => api.loginWithKakaoAccount()).thenAnswer((_) async => token);
    expect(
      (await adapter.signIn(useAccount: true))?.accessToken,
      'test-access',
    );
    verifyNever(() => api.loginWithKakaoTalk());
  });

  test('blank and expired access tokens do not reach a server', () async {
    for (final invalid in [
      OAuthToken(' ', DateTime.utc(2099), 'refresh', null, null),
      OAuthToken('stale', DateTime.utc(2000), 'refresh', null, null),
    ]) {
      when(() => api.loginWithKakaoTalk()).thenAnswer((_) async => invalid);
      await expectLater(adapter.signIn(), throwsStateError);
    }
  });

  test('declining consent or cancelling never opens a second window', () async {
    for (final error in [
      PlatformException(code: 'CANCELED'),
      KakaoClientException(ClientErrorCause.cancelled, 'cancelled'),
      KakaoAuthException(AuthErrorCause.accessDenied, 'declined'),
      KakaoApiException(ApiErrorCause.accessDenied, 'declined'),
    ]) {
      when(() => api.loginWithKakaoTalk()).thenThrow(error);
      expect(await adapter.signIn(), isNull);
    }
    verifyNever(() => api.loginWithKakaoAccount());
  });

  test('account flow propagates blocks but not consent denial', () async {
    final blocked = KakaoApiException(ApiErrorCause.blockedAccount, 'blocked');
    when(() => api.loginWithKakaoAccount()).thenThrow(blocked);
    await expectLater(adapter.signIn(useAccount: true), throwsA(same(blocked)));

    when(
      () => api.loginWithKakaoAccount(),
    ).thenThrow(KakaoApiException(ApiErrorCause.accessDenied, 'declined'));
    expect(await adapter.signIn(useAccount: true), isNull);
    verifyNever(() => api.loginWithKakaoTalk());
  });

  test(
    'a setup failure is observable and does not trigger account login',
    () async {
      final error = KakaoAuthException(AuthErrorCause.misconfigured, 'setup');
      when(() => api.loginWithKakaoTalk()).thenThrow(error);
      await expectLater(adapter.signIn(), throwsA(same(error)));
      verifyNever(() => api.loginWithKakaoAccount());
    },
  );
}
