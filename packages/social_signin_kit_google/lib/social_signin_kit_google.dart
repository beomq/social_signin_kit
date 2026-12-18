import 'package:google_sign_in/google_sign_in.dart';

export 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignIn, GoogleSignInException, GoogleSignInExceptionCode;

/// Short-lived Google credentials for immediate exchange with your auth service.
final class GoogleSignInResult {
  const GoogleSignInResult._(this.idToken, this.accessToken);

  final String idToken;
  final String? accessToken;
}

/// Uses the Google SDK initialized once by the app at startup.
final class GoogleSignInAdapter {
  GoogleSignInAdapter([GoogleSignIn? sdk])
    : _sdk = sdk ?? GoogleSignIn.instance;

  final GoogleSignIn _sdk;

  /// When false, use the SDK-rendered button or a hosted login flow.
  bool get supportsButton => _sdk.supportsAuthenticate();

  /// Returns null for SDK cancellation. Other SDK errors reach the caller.
  ///
  /// Pass [accessTokenScopes] only if an access token is required. A scope
  /// hint can be ignored, so check the actual grant before requesting consent.
  Future<GoogleSignInResult?> signIn({
    List<String> accessTokenScopes = const [],
  }) async {
    if (!supportsButton) {
      throw UnsupportedError('Use the Google SDK button on this platform.');
    }
    final scopes = List<String>.unmodifiable(accessTokenScopes);
    try {
      final account = await _sdk.authenticate(scopeHint: scopes);
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.trim().isEmpty) {
        throw StateError(
          'Google did not return an ID token. Check the client ID.',
        );
      }
      if (scopes.isEmpty) return GoogleSignInResult._(idToken, null);
      final client = account.authorizationClient;
      final grant =
          await client.authorizationForScopes(scopes) ??
          await client.authorizeScopes(scopes);
      if (grant.accessToken.trim().isEmpty) {
        throw StateError('Google did not return an access token.');
      }
      return GoogleSignInResult._(idToken, grant.accessToken);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }
}
