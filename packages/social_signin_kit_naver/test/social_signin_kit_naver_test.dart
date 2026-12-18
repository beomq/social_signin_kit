import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_signin_kit_naver/social_signin_kit_naver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_naver_login');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final adapter = NaverSignInAdapter();
  const token = {
    'accessToken': 'test-access',
    'refreshToken': 'test-refresh',
    'expiresAt': '2099-01-01T00:00:00Z',
    'tokenType': 'bearer',
  };

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'uses the returned access token without exposing the refresh token',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'logIn');
        return {'status': 'loggedIn', 'accessToken': token};
      });
      final result = await adapter.signIn();
      expect(result?.accessToken, 'test-access');
      expect(result.toString(), isNot(contains('test-')));
    },
  );

  test('fetches the current token only after a tokenless success', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return {
        'status': 'loggedIn',
        if (call.method != 'logIn') 'accessToken': token,
      };
    });
    expect((await adapter.signIn())?.accessToken, 'test-access');
    expect(calls, ['logIn', 'getCurrentAccessToken']);
  });

  test('logged out and plugin errors never reuse an old token', () async {
    for (final status in ['loggedOut', 'error']) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'logIn');
        return {
          'status': status,
          'accessToken': token,
          'errorMessage': 'sensitive',
        };
      });
      if (status == 'loggedOut') {
        expect(await adapter.signIn(), isNull);
      } else {
        await expectLater(
          adapter.signIn(),
          throwsA(
            isA<StateError>().having(
              (e) => e.toString(),
              'message',
              isNot(contains('sensitive')),
            ),
          ),
        );
      }
    }
  });

  test('rejects expired, missing and empty tokens', () async {
    for (final invalid in [
      {...token, 'expiresAt': '2000-01-01T00:00:00Z'},
      {...token, 'accessToken': ''},
      <String, String>{},
    ]) {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => {'status': 'loggedIn', 'accessToken': invalid},
      );
      await expectLater(adapter.signIn(), throwsStateError);
    }
  });
}
