import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

export 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuthException, UserCredential;

/// Uses an initialized Firebase app. SDK errors go to the caller.
final class FirebaseSignInAdapter {
  FirebaseSignInAdapter([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Exchange the ID token returned by a native Google login.
  Future<UserCredential> signInWithGoogleIdToken(String idToken) async {
    _require(idToken, 'idToken');
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  /// Start from a user gesture on the web. Do not also start Google Sign-In.
  Future<UserCredential> signInWithGooglePopup() =>
      _auth.signInWithPopup(GoogleAuthProvider());

  /// Let Firebase manage the whole Apple flow, including the nonce.
  Future<UserCredential> signInWithApple() {
    final provider = AppleAuthProvider();
    return kIsWeb
        ? _auth.signInWithPopup(provider)
        : _auth.signInWithProvider(provider);
  }

  /// For a separate Apple SDK request, use the original, unhashed nonce.
  Future<UserCredential> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
    String? givenName,
    String? familyName,
  }) async {
    _require(idToken, 'idToken');
    _require(rawNonce, 'rawNonce');
    return _auth.signInWithCredential(
      AppleAuthProvider.credentialWithIDToken(
        idToken,
        rawNonce,
        AppleFullPersonName(givenName: givenName, familyName: familyName),
      ),
    );
  }

  /// Only pass a Firebase custom token minted by a trusted server after it
  /// verifies the provider credential. Never pass a provider access token.
  Future<UserCredential> signInWithCustomToken(String customToken) async {
    _require(customToken, 'customToken');
    return _auth.signInWithCustomToken(customToken);
  }

  static void _require(String value, String name) {
    if (value.trim().isEmpty) throw ArgumentError('$name is required.');
  }
}
