import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

export 'package:supabase_flutter/supabase_flutter.dart'
    show OAuthProvider, Session;

/// Uses the app's initialized Supabase Auth client.
final class SupabaseSignInAdapter {
  SupabaseSignInAdapter([GoTrueClient? auth])
    : _auth = auth ?? Supabase.instance.client.auth;

  final GoTrueClient _auth;

  /// Sign-in events for the whole client, not a receipt for a specific tap.
  /// Subscribe before launching OAuth, handle errors and cancel on dispose.
  /// Restore an existing session separately through your app's auth listener.
  Stream<Session> get signedInSessions => _auth.onAuthStateChange
      .where(
        (event) =>
            event.event == AuthChangeEvent.signedIn && event.session != null,
      )
      .map((event) => event.session!);

  /// Returns when the browser opens. A session may never arrive, for example
  /// if the user dismisses the browser. Use an allow-listed [redirectTo].
  Future<void> launchOAuth(OAuthProvider provider, {Uri? redirectTo}) async {
    final opened = await _auth.signInWithOAuth(
      provider,
      redirectTo: redirectTo?.toString(),
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
    if (!opened) throw StateError('Could not open the OAuth sign-in page.');
  }

  /// Exchange tokens obtained from the same Google account and request.
  Future<Session> signInWithGoogleIdToken({
    required String idToken,
    required String accessToken,
  }) async {
    _require(idToken, 'idToken');
    _require(accessToken, 'accessToken');
    return _session(
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      ),
    );
  }

  /// Supply the original nonce whose SHA-256 hash was sent to Apple.
  Future<Session> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
  }) async {
    _require(idToken, 'idToken');
    _require(rawNonce, 'rawNonce');
    return _session(
      await _auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      ),
    );
  }

  static Session _session(AuthResponse response) =>
      response.session ??
      (throw StateError('Supabase did not return a session.'));

  static void _require(String value, String name) {
    if (value.trim().isEmpty) throw ArgumentError('$name is required.');
  }
}
