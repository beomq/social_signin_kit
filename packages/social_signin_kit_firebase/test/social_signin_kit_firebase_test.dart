import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';

class _Auth extends Mock implements FirebaseAuth {}

class _Result extends Mock implements UserCredential {}

void main() {
  late _Auth auth;
  late FirebaseSignInAdapter adapter;
  final credential = _Result();

  setUpAll(() {
    registerFallbackValue(GoogleAuthProvider.credential(idToken: 'fallback'));
    registerFallbackValue(AppleAuthProvider());
  });
  setUp(() {
    auth = _Auth();
    adapter = FirebaseSignInAdapter(auth);
    when(
      () => auth.signInWithCredential(any()),
    ).thenAnswer((_) async => credential);
  });

  test(
    'exchanges the Google ID token with the configured Firebase instance',
    () async {
      expect(
        await adapter.signInWithGoogleIdToken('google-id'),
        same(credential),
      );
      final sent =
          verify(() => auth.signInWithCredential(captureAny())).captured.single
              as OAuthCredential;
      expect(sent.providerId, 'google.com');
      expect(sent.idToken, 'google-id');
    },
  );

  test(
    'uses the raw Apple nonce and preserves the first sign-in name',
    () async {
      expect(
        await adapter.signInWithAppleIdToken(
          idToken: 'apple-id',
          rawNonce: 'raw',
          givenName: 'A',
        ),
        same(credential),
      );
      final sent =
          verify(() => auth.signInWithCredential(captureAny())).captured.single
              as OAuthCredential;
      expect(sent.providerId, 'apple.com');
      expect(sent.idToken, 'apple-id');
      expect(sent.rawNonce, 'raw');
      expect(sent.appleFullPersonName?.givenName, 'A');
    },
  );

  test('server tokens are exchanged separately, failures propagate', () async {
    final error = FirebaseAuthException(code: 'invalid-custom-token');
    when(() => auth.signInWithCustomToken('server-issued')).thenThrow(error);
    await expectLater(
      adapter.signInWithCustomToken('server-issued'),
      throwsA(same(error)),
    );
    verifyNever(() => auth.signInWithCredential(any()));
  });

  test('starts only the Firebase Google popup for the web path', () async {
    when(() => auth.signInWithPopup(any())).thenAnswer((_) async => credential);
    expect(await adapter.signInWithGooglePopup(), same(credential));
    expect(
      verify(() => auth.signInWithPopup(captureAny())).captured.single,
      isA<GoogleAuthProvider>(),
    );
    verifyNever(() => auth.signInWithCredential(any()));
  });

  test('Apple starts a web popup or a native provider, once', () async {
    when(() => auth.signInWithPopup(any())).thenAnswer((_) async => credential);
    when(
      () => auth.signInWithProvider(any()),
    ).thenAnswer((_) async => credential);
    expect(await adapter.signInWithApple(), same(credential));
    if (kIsWeb) {
      expect(
        verify(() => auth.signInWithPopup(captureAny())).captured.single,
        isA<AppleAuthProvider>(),
      );
      verifyNever(() => auth.signInWithProvider(any()));
    } else {
      expect(
        verify(() => auth.signInWithProvider(captureAny())).captured.single,
        isA<AppleAuthProvider>(),
      );
      verifyNever(() => auth.signInWithPopup(any()));
    }
  });

  test('rejects blank credentials before calling the SDK', () async {
    await expectLater(
      adapter.signInWithGoogleIdToken(' '),
      throwsArgumentError,
    );
    await expectLater(
      adapter.signInWithAppleIdToken(idToken: 'id', rawNonce: ''),
      throwsArgumentError,
    );
    await expectLater(adapter.signInWithCustomToken(''), throwsArgumentError);
    verifyNever(() => auth.signInWithCredential(any()));
    verifyNever(() => auth.signInWithCustomToken(any()));
  });
}
