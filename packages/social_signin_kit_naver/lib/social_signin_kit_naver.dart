import 'package:flutter_naver_login/flutter_naver_login.dart';
import 'package:flutter_naver_login/interface/types/naver_login_status.dart';

/// A short-lived token to verify with your server.
final class NaverSignInResult {
  const NaverSignInResult._(this.accessToken);

  final String accessToken;
}

/// Uses the Naver SDK settings from the Android or iOS host application.
final class NaverSignInAdapter {
  const NaverSignInAdapter();

  /// A logged-out result returns null. The plugin can also report dismissals
  /// as errors. Avoid guessing cancellation from localized error text.
  Future<NaverSignInResult?> signIn() async {
    final result = await FlutterNaverLogin.logIn();
    switch (result.status) {
      case NaverLoginStatus.loggedOut:
        return null;
      case NaverLoginStatus.error:
        throw StateError('Naver login did not complete.');
      case NaverLoginStatus.loggedIn:
        final token =
            result.accessToken ??
            await FlutterNaverLogin.getCurrentAccessToken();
        if (token.accessToken.trim().isEmpty || !token.isValid()) {
          throw StateError('Naver did not return a valid access token.');
        }
        return NaverSignInResult._(token.accessToken);
    }
  }
}
