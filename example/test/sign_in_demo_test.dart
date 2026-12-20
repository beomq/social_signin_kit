import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:social_signin_kit/social_signin_kit.dart';
import 'package:social_signin_kit_example/demo_logo.dart';
import 'package:social_signin_kit_example/main.dart';
import 'package:social_signin_kit_example/sign_in_demo.dart';

void main() {
  Finder control(String id) => find.byKey(ValueKey('demo-$id'));
  SocialButton button(WidgetTester tester, String id) =>
      tester.widget<SocialButton>(control(id));

  Future<void> openDemo(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: DemoLogoAssetBundle(),
          child: const Scaffold(
            body: SingleChildScrollView(child: SignInDemo()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('gallery opens the offline demo without changing the catalog', (
    tester,
  ) async {
    await tester.pumpWidget(const SocialLoginExampleApp());
    await tester.pumpAndSettle();
    expect(control('google'), findsNothing);
    await tester.ensureVisible(control('expand'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('모의 로그인'));
    await tester.pumpAndSettle();
    expect(control('google'), findsOneWidget);
    expect(control('kakao'), findsOneWidget);
    expect(find.text('시도 0 · 세션 발급 0'), findsOneWidget);
  });

  testWidgets('same-frame repeats and cross taps start one request', (
    tester,
  ) async {
    await openDemo(tester);
    final google = button(tester, 'google').onPressed!;
    final kakao = button(tester, 'kakao').onPressed!;
    google();
    google();
    kakao();
    await tester.pump();
    expect(find.text('Attempts 1 · Sessions 0'), findsOneWidget);
    expect(button(tester, 'google').isLoading, isTrue);
    expect(button(tester, 'kakao').onPressed, isNull);
    await tester.tap(control('cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Attempts 1 · Sessions 0'), findsOneWidget);
    expect(button(tester, 'google').isLoading, isFalse);
    expect(button(tester, 'kakao').onPressed, isNotNull);
  });

  testWidgets(
    'server rejection permits retry, only one success ends the flow',
    (tester) async {
      await openDemo(tester);
      await tester.tap(control('kakao'));
      await tester.pump();
      final stale = tester.widget<FilledButton>(control('success')).onPressed!;
      await tester.tap(control('reject'));
      await tester.pumpAndSettle();
      expect(find.text('Attempts 1 · Sessions 0'), findsOneWidget);
      expect(button(tester, 'google').onPressed, isNotNull);
      await tester.tap(control('google'));
      await tester.pump();
      stale();
      await tester.pump();
      expect(button(tester, 'google').isLoading, isTrue);
      final complete = tester
          .widget<FilledButton>(control('success'))
          .onPressed!;
      complete();
      complete();
      await tester.pumpAndSettle();
      expect(find.text('Attempts 2 · Sessions 1'), findsOneWidget);
      expect(button(tester, 'google').onPressed, isNull);
      expect(button(tester, 'kakao').onPressed, isNull);
      await tester.tap(control('reset'));
      await tester.pumpAndSettle();
      expect(button(tester, 'google').onPressed, isNotNull);
      expect(find.text('Attempts 2 · Sessions 1'), findsOneWidget);
    },
  );

  testWidgets('leaving during a request ignores a late completion', (
    tester,
  ) async {
    await openDemo(tester);
    await tester.tap(control('google'));
    await tester.pump();
    final complete = tester.widget<FilledButton>(control('success')).onPressed!;
    await tester.pumpWidget(const SizedBox());
    complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('outcome controls wrap at phone width', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await openDemo(tester);
    await tester.tap(control('google'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(control('success'));
    await tester.pumpAndSettle();
    expect(find.text('Attempts 1 · Sessions 1'), findsOneWidget);
  });
}
