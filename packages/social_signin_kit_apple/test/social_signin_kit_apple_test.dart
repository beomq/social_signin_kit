import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:social_signin_kit_apple/social_signin_kit_apple.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(
    'com.aboutyou.dart_packages.sign_in_with_apple',
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final adapter = AppleSignInAdapter();

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test(
    'Android requires a Services ID and an HTTPS callback before launch',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => fail('unexpected authorization'),
      );
      for (final options in [
        null,
        WebAuthenticationOptions(
          clientId: ' ',
          redirectUri: Uri.parse('https://example.com/return'),
        ),
        WebAuthenticationOptions(
          clientId: 'com.example.service',
          redirectUri: Uri.parse('app://return'),
        ),
      ]) {
        await expectLater(
          adapter.signIn(webAuthenticationOptions: options),
          throwsArgumentError,
        );
      }
    },
  );

  test(
    'sends new hashed nonces and matches the response to its request',
    () async {
      final requests = <Map<Object?, Object?>>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'performAuthorizationRequest');
        final request =
            (call.arguments as List).single as Map<Object?, Object?>;
        requests.add(request);
        return {
          'type': 'appleid',
          'state': request['state'],
          'identityToken': 'test-id',
          'authorizationCode': 'test-code',
        };
      });

      final first = (await adapter.signIn())!;
      final second = (await adapter.signIn(
        scopes: [AppleIDAuthorizationScopes.email],
      ))!;
      expect(first.rawNonce, isNot(second.rawNonce));
      expect(first.rawNonce, isNotEmpty);
      expect(first.idToken, 'test-id');
      expect(first.authorizationCode, 'test-code');
      expect(first.toString(), isNot(contains('test-id')));
      expect(first.toString(), isNot(contains(first.rawNonce)));
      expect(
        requests.first['nonce'],
        sha256.convert(utf8.encode(first.rawNonce)).toString(),
      );
      expect(requests.first['state'], isNot(requests.last['state']));
      expect(requests.first['scopes'], isEmpty);
      expect(requests.last['scopes'], ['email']);
    },
  );

  test('rejects stale callbacks and missing identity tokens', () async {
    for (final stale in [true, false]) {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => {
          'type': 'appleid',
          'authorizationCode': 'code',
          'state': stale ? 'other' : (call.arguments as List).single['state'],
          if (stale) 'identityToken': 'stale-id',
        },
      );
      await expectLater(adapter.signIn(), throwsStateError);
    }
  });

  test('only explicit cancellation returns null', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async =>
          throw PlatformException(code: 'authorization-error/canceled'),
    );
    expect(await adapter.signIn(), isNull);
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'authorization-error/failed'),
    );
    await expectLater(
      adapter.signIn(),
      throwsA(isA<SignInWithAppleAuthorizationException>()),
    );
  });
}
