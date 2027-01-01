import 'package:flutter/services.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

export 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
    show KakaoSdk, KakaoException, KakaoAuthException, KakaoClientException;

/// Credentials for server verification. The SDK manages its own refresh token.
final class KakaoSignInResult {
  const KakaoSignInResult._(this.accessToken, this.idToken);

  final String accessToken;
  final String? idToken;
}

/// Initialize [KakaoSdk] in the app before using this mobile adapter.
final class KakaoSignInAdapter {
  KakaoSignInAdapter({
    UserApi? userApi,
    Future<bool> Function()? isTalkInstalled,
  }) : _userApi = userApi ?? UserApi.instance,
       _isTalkInstalled = isTalkInstalled ?? isKakaoTalkInstalled;

  final UserApi _userApi;
  final Future<bool> Function() _isTalkInstalled;

  /// Uses Kakao Account when Talk is unavailable or [useAccount] is explicit.
  /// Never opens another authorization screen after a dismissal or failure.
  Future<KakaoSignInResult?> signIn({
    String? nonce,
    bool useAccount = false,
  }) async {
    try {
      final preferTalk = !useAccount && await _isTalkInstalled();
      final token = preferTalk
          ? await _userApi.loginWithKakaoTalk(nonce: nonce)
          : await _userApi.loginWithKakaoAccount(nonce: nonce);
      if (token.accessToken.trim().isEmpty ||
          !token.expiresAt.isAfter(DateTime.now())) {
        throw StateError('Kakao did not return a valid access token.');
      }
      return KakaoSignInResult._(token.accessToken, token.idToken);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') return null;
      rethrow;
    } on KakaoClientException catch (error) {
      if (error.reason == ClientErrorCause.cancelled) return null;
      rethrow;
    } on KakaoAuthException catch (error) {
      if (error.error == AuthErrorCause.accessDenied) return null;
      rethrow;
    } on KakaoApiException catch (error) {
      if (error.code == ApiErrorCause.accessDenied) return null;
      rethrow;
    }
  }
}
