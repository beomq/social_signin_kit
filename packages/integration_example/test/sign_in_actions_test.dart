import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';
import 'package:social_signin_kit_integration_example/sign_in_actions.dart';
import 'package:social_signin_kit_supabase/social_signin_kit_supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

class _Firebase extends Mock implements FirebaseAuth {}

class _Credential extends Mock implements UserCredential {}

class _Supabase extends Mock implements supabase.GoTrueClient {}

class _Session extends Mock implements Session {}

class _User extends Mock implements supabase.User {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const naver = MethodChannel('flutter_naver_login');
  const apple = MethodChannel('com.aboutyou.dart_packages.sign_in_with_apple');

  tearDown(() {
    messenger.setMockMethodCallHandler(naver, null);
    messenger.setMockMethodCallHandler(apple, null);
  });

  test('Naver cancellation skips the server and Firebase', () async {
    final auth = _Firebase();
    messenger.setMockMethodCallHandler(
      naver,
      (_) async => {'status': 'loggedOut'},
    );
    expect(
      await naverWithFirebase(
        FirebaseSignInAdapter(auth),
        (_) async => fail('No credential to exchange'),
        isCurrent: () => true,
      ),
      isNull,
    );
    verifyNever(() => auth.signInWithCustomToken(any()));
  });

  void stubNaverLogin() {
    messenger.setMockMethodCallHandler(
      naver,
      (_) async => {
        'status': 'loggedIn',
        'accessToken': {
          'accessToken': 'naver-access',
          'refreshToken': 'refresh',
          'expiresAt': '2099-01-01T00:00:00Z',
          'tokenType': 'bearer',
        },
      },
    );
  }

  test('leaving while Naver is open skips the server and Firebase', () async {
    stubNaverLogin();
    final auth = _Firebase();
    var current = true;
    final result = naverWithFirebase(
      FirebaseSignInAdapter(auth),
      (_) async => fail('The attempt has ended'),
      isCurrent: () => current,
    );
    current = false;
    expect(await result, isNull);
    verifyNever(() => auth.signInWithCustomToken(any()));
  });

  test('a late token cannot replace the new account in Firebase', () async {
    stubNaverLogin();
    final auth = _Firebase();
    final started = Completer<void>();
    final token = Completer<String>();
    var currentAttempt = 1;
    final request = currentAttempt;
    when(
      () => auth.signInWithCustomToken(any()),
    ).thenAnswer((_) async => _Credential());
    final result = naverWithFirebase(FirebaseSignInAdapter(auth), (_) {
      started.complete();
      return token.future;
    }, isCurrent: () => request == currentAttempt);
    await started.future;
    currentAttempt++;
    token.complete('stale-token');
    expect(await result, isNull);
    verifyNever(() => auth.signInWithCustomToken(any()));
  });

  test('only the token issued by the server goes to Firebase', () async {
    stubNaverLogin();
    final auth = _Firebase();
    final credential = _Credential();
    when(
      () => auth.signInWithCustomToken('from-server'),
    ).thenAnswer((_) async => credential);
    final firebase = FirebaseSignInAdapter(auth);
    await expectLater(
      naverWithFirebase(
        firebase,
        (_) async => throw StateError('rejected'),
        isCurrent: () => true,
      ),
      throwsStateError,
    );
    verifyNever(() => auth.signInWithCustomToken(any()));
    final result = await naverWithFirebase(firebase, (accessToken) async {
      expect(accessToken, 'naver-access');
      return 'from-server';
    }, isCurrent: () => true);
    expect(result, same(credential));
    verify(() => auth.signInWithCustomToken('from-server')).called(1);
  });

  void stubAppleLogin({void Function(String)? onNonce}) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    messenger.setMockMethodCallHandler(apple, (call) async {
      final request = (call.arguments as List).single;
      onNonce?.call(request['nonce'] as String);
      return {
        'type': 'appleid',
        'state': request['state'],
        'identityToken': 'apple-id',
        'authorizationCode': 'code',
      };
    });
  }

  test('a superseded Apple request skips Supabase', () async {
    stubAppleLogin();
    final auth = _Supabase();
    var current = true;
    final result = appleWithSupabase(
      SupabaseSignInAdapter(auth),
      isCurrent: () => current,
    );
    current = false;
    expect(await result, isNull);
    verifyNever(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: any(named: 'idToken'),
        nonce: any(named: 'nonce'),
      ),
    );
  });

  test('Apple credential and original nonce reach Supabase together', () async {
    late String hashedNonce;
    stubAppleLogin(onNonce: (value) => hashedNonce = value);
    final auth = _Supabase();
    final session = _Session();
    when(() => session.user).thenReturn(_User());
    when(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: 'apple-id',
        nonce: any(named: 'nonce'),
      ),
    ).thenAnswer((_) async => supabase.AuthResponse(session: session));
    expect(
      await appleWithSupabase(
        SupabaseSignInAdapter(auth),
        isCurrent: () => true,
      ),
      same(session),
    );
    final rawNonce = verify(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: 'apple-id',
        nonce: captureAny(named: 'nonce'),
      ),
    ).captured.single;
    expect(rawNonce, isNotEmpty);
    expect(rawNonce, isNot(hashedNonce));
  });
}
