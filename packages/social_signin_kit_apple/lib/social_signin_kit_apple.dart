import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

export 'package:sign_in_with_apple/sign_in_with_apple.dart'
    show
        AppleIDAuthorizationScopes,
        WebAuthenticationOptions,
        SignInWithAppleException;

/// Exchange [idToken] and [rawNonce] as a pair. Never log either value.
final class AppleSignInResult {
  const AppleSignInResult._({
    required this.idToken,
    required this.rawNonce,
    required this.authorizationCode,
    this.givenName,
    this.familyName,
    this.email,
  });

  final String idToken;
  final String rawNonce;
  final String authorizationCode;
  final String? givenName;
  final String? familyName;
  final String? email;
}

/// Starts one Apple authorization request for each explicit user action.
final class AppleSignInAdapter {
  const AppleSignInAdapter();

  /// Android and web require [webAuthenticationOptions]. On Android, closing
  /// the browser can leave the SDK future pending. Allow a user-driven retry.
  /// An explicit cancellation from the SDK returns null.
  Future<AppleSignInResult?> signIn({
    List<AppleIDAuthorizationScopes> scopes = const [],
    WebAuthenticationOptions? webAuthenticationOptions,
  }) async {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android) {
      final options = webAuthenticationOptions;
      if (options == null ||
          options.clientId.trim().isEmpty ||
          options.redirectUri.scheme != 'https' ||
          options.redirectUri.host.isEmpty ||
          options.redirectUri.hasFragment) {
        throw ArgumentError(
          'Apple requires a Services ID and HTTPS return URL.',
        );
      }
    }
    final rawNonce = generateNonce();
    final state = generateNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: scopes,
        state: state,
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
        webAuthenticationOptions: webAuthenticationOptions,
      );
      if (credential.state != state) {
        throw StateError('Apple returned an unexpected authorization state.');
      }
      final idToken = credential.identityToken;
      if (idToken == null || idToken.trim().isEmpty) {
        throw StateError('Apple did not return an identity token.');
      }
      return AppleSignInResult._(
        idToken: idToken,
        rawNonce: rawNonce,
        authorizationCode: credential.authorizationCode,
        givenName: credential.givenName,
        familyName: credential.familyName,
        email: credential.email,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }
}
