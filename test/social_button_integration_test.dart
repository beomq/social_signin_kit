import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

void main() {
  const button = SocialButton.custom(
    social: Social.google,
    logo: Icon(Icons.login),
    onPressed: _noop,
  );

  testWidgets('buttons and both lists size inside an AlertDialog', (
    tester,
  ) async {
    for (final content in [
      button,
      const SocialLoginButton(
        provider: Social.google,
        logo: Icon(Icons.login),
        onPressed: _noop,
      ),
      const SocialButtonList.vertical(items: [button]),
      const SocialButtonList.horizontal(items: [button]),
    ]) {
      await tester.pumpWidget(MaterialApp(home: AlertDialog(content: content)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(TextButton)).width,
        greaterThanOrEqualTo(48),
      );
    }
  });

  testWidgets('horizontal labelled buttons wrap only when needed', (
    tester,
  ) async {
    const spacing = 12.0;
    Future<void> pumpList(double width) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: width,
            child: const SocialButtonList.horizontal(
              shape: SocialButtonShape.rounded,
              spacing: spacing,
              items: [
                SocialButton.custom(
                  social: Social.google,
                  logo: Icon(Icons.login),
                  label: 'A',
                  onPressed: _noop,
                ),
                SocialButton.custom(
                  social: Social.apple,
                  logo: Icon(Icons.login),
                  label: 'B',
                  onPressed: _noop,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await pumpList(650);
    final buttons = find.byType(TextButton);
    final first = tester.getRect(buttons.first);
    final second = tester.getRect(buttons.last);
    expect(second.top, first.top);
    expect(second.left - first.right, closeTo(spacing, 0.01));

    await pumpList(first.width + second.width + spacing - 1);
    final wrappedFirst = tester.getRect(buttons.first);
    final wrappedSecond = tester.getRect(buttons.last);
    expect(wrappedSecond.left, wrappedFirst.left);
    expect(wrappedSecond.top - wrappedFirst.bottom, closeTo(spacing, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide LINE logo and its label fit a narrow button', (
    tester,
  ) async {
    const logoKey = ValueKey('wide-logo');
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              child: SocialButton.custom(
                social: Social.line,
                logo: ColoredBox(key: logoKey, color: Colors.white),
                logoAspectRatio: 3.5,
                onPressed: _noop,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final buttonRect = tester.getRect(find.byType(TextButton));
    final logoRect = tester.getRect(find.byKey(logoKey));
    final labelRect = tester.getRect(find.byType(Text));
    expect(logoRect.width / logoRect.height, closeTo(3.5, 0.01));
    expect(logoRect.left, greaterThanOrEqualTo(buttonRect.left));
    expect(logoRect.right, lessThanOrEqualTo(buttonRect.right));
    expect(labelRect.top, greaterThanOrEqualTo(logoRect.bottom));
    expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
  });

  testWidgets('large text can show the complete default label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: const Center(
                    child: SizedBox(
                      width: 280,
                      child: SocialButton.custom(
                        social: Social.facebook,
                        logo: Icon(Icons.login),
                        onPressed: _noop,
                      ),
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    const label = 'Continue with Facebook';
    final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
    expect(
      paragraph.getBoxesForSelection(
        TextSelection(baseOffset: label.length - 1, extentOffset: label.length),
      ),
      isNotEmpty,
    );
    expect(tester.getSize(find.byType(TextButton)).height, greaterThan(48));
  });

  for (final useAppFocusNode in [false, true]) {
    testWidgets(
      'loading permits keyboard retry (app focus node: $useAppFocusNode)',
      (tester) async {
        final firstFocus = FocusNode();
        final buttonFocus = useAppFocusNode ? FocusNode() : null;
        addTearDown(firstFocus.dispose);
        if (buttonFocus != null) addTearDown(buttonFocus.dispose);
        late StateSetter update;
        var loading = false;
        var calls = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return Column(
                    children: [
                      TextButton(
                        focusNode: firstFocus,
                        onPressed: _noop,
                        child: const Text('First'),
                      ),
                      SocialButton.custom(
                        social: Social.google,
                        logo: const Icon(Icons.login),
                        focusNode: buttonFocus,
                        isLoading: loading,
                        onPressed: () => calls++,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        firstFocus.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(calls, 1);

        update(() => loading = true);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(calls, 1);

        update(() => loading = false);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(calls, 2);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final finishWhileInactive in [false, true]) {
    for (final moveToField in [false, true]) {
      testWidgets(
        'macOS login preserves keyboard focus across app suspension '
        '(finish while inactive: $finishWhileInactive, host moves focus: $moveToField)',
        (tester) async {
          final buttonFocus = FocusNode();
          final fieldFocus = FocusNode();
          addTearDown(buttonFocus.dispose);
          addTearDown(fieldFocus.dispose);
          final loading = ValueNotifier(false);
          addTearDown(loading.dispose);
          var calls = 0;
          final binding = tester.binding;
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          addTearDown(
            () => binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: loading,
                      builder:
                          (context, isLoading, child) => SocialButton.custom(
                            social: Social.google,
                            logo: const Icon(Icons.login),
                            focusNode: buttonFocus,
                            isLoading: isLoading,
                            onPressed: () => calls++,
                          ),
                    ),
                    TextField(focusNode: fieldFocus),
                  ],
                ),
              ),
            ),
          );

          buttonFocus.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          expect(calls, 1);
          loading.value = true;
          await tester.pump();
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await tester.pump();
          expect(FocusManager.instance.rootScope.hasPrimaryFocus, isTrue);
          if (finishWhileInactive) {
            loading.value = false;
            await tester.pump();
          }
          if (moveToField) {
            fieldFocus.requestFocus();
            await tester.pump();
          }

          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await tester.pump();
          if (!finishWhileInactive) {
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            expect(calls, 1);
            loading.value = false;
          }
          await tester.pumpAndSettle();
          expect(
            (moveToField ? fieldFocus : buttonFocus).hasPrimaryFocus,
            isTrue,
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          expect(calls, moveToField ? 1 : 2);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      );
    }
  }

  for (final moveToOtherField in [false, true]) {
    testWidgets(
      'unfocus after loading returns to the previous field '
      '(host moved focus: $moveToOtherField)',
      (tester) async {
        final previous = FocusNode();
        final button = FocusNode();
        final other = FocusNode();
        addTearDown(previous.dispose);
        addTearDown(button.dispose);
        addTearDown(other.dispose);
        var loading = false;
        late StateSetter update;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return Column(
                    children: [
                      TextField(focusNode: previous),
                      SocialButton.custom(
                        social: Social.google,
                        logo: const Icon(Icons.login),
                        focusNode: button,
                        isLoading: loading,
                        onPressed: _noop,
                      ),
                      TextField(focusNode: other),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        previous.requestFocus();
        await tester.pump();
        button.requestFocus();
        await tester.pump();
        update(() => loading = true);
        await tester.pump();
        if (moveToOtherField) {
          other.requestFocus();
          await tester.pump();
          other.unfocus(disposition: UnfocusDisposition.previouslyFocusedChild);
          await tester.pump();
          expect(previous.hasPrimaryFocus, isTrue);
          other.requestFocus();
          await tester.pump();
        }
        update(() => loading = false);
        await tester.pumpAndSettle();

        final active = moveToOtherField ? other : button;
        expect(active.hasPrimaryFocus, isTrue);
        active.unfocus(disposition: UnfocusDisposition.previouslyFocusedChild);
        await tester.pump();
        expect(previous.hasPrimaryFocus, isTrue);
      },
    );
  }

  testWidgets('loading honors a host request for the previous field', (
    tester,
  ) async {
    final field = FocusNode();
    final button = FocusNode();
    addTearDown(field.dispose);
    addTearDown(button.dispose);
    var loading = false;
    var focusFieldDuringBuild = false;
    var calls = 0;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              if (focusFieldDuringBuild) {
                focusFieldDuringBuild = false;
                field.requestFocus();
              }
              return Column(
                children: [
                  TextField(focusNode: field),
                  SocialButton.custom(
                    social: Social.google,
                    logo: const Icon(Icons.login),
                    focusNode: button,
                    isLoading: loading,
                    onPressed: () => calls++,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    field.requestFocus();
    await tester.pump();
    button.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(calls, 1);

    update(() => loading = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => field.requestFocus());
    await tester.pump();
    await tester.pump();
    expect(field.hasPrimaryFocus, isTrue);

    update(() => loading = false);
    await tester.pump();
    await tester.pump();
    expect(field.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(calls, 1);

    // The parent may also request focus before the loading button rebuilds.
    button.requestFocus();
    await tester.pump();
    expect(button.hasPrimaryFocus, isTrue);
    update(() {
      focusFieldDuringBuild = true;
      loading = true;
    });
    await tester.pump();
    await tester.pump();
    expect(field.hasPrimaryFocus, isTrue);

    update(() => loading = false);
    await tester.pump();
    await tester.pump();
    expect(field.hasPrimaryFocus, isTrue);
  });

  testWidgets('loading respects explicit focus changes and route navigation', (
    tester,
  ) async {
    final buttonFocus = FocusNode();
    final firstFocus = FocusNode();
    final otherFocus = FocusNode();
    addTearDown(buttonFocus.dispose);
    addTearDown(firstFocus.dispose);
    addTearDown(otherFocus.dispose);
    late StateSetter update;
    var loading = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Column(
                children: [
                  TextButton(
                    focusNode: firstFocus,
                    onPressed: _noop,
                    child: const Text('First'),
                  ),
                  SocialButton.custom(
                    social: Social.google,
                    logo: const Icon(Icons.login),
                    focusNode: buttonFocus,
                    isLoading: loading,
                    onPressed: _noop,
                  ),
                  TextButton(
                    focusNode: otherFocus,
                    onPressed: _noop,
                    child: const Text('Other'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    Future<void> focusButton() async {
      firstFocus.requestFocus();
      await tester.pump();
      buttonFocus.requestFocus();
      await tester.pump();
    }

    await focusButton();
    update(() => loading = true);
    await tester.pump();

    otherFocus.requestFocus();
    await tester.pump();
    firstFocus.requestFocus();
    await tester.pump();
    update(() => loading = false);
    await tester.pumpAndSettle();
    expect(firstFocus.hasPrimaryFocus, isTrue);

    // A form can focus its next field in the same frame as either transition.
    for (final moveOnStart in [true, false]) {
      await focusButton();
      update(() => loading = true);
      if (moveOnStart) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => otherFocus.requestFocus(),
        );
      }
      await tester.pump();
      update(() => loading = false);
      if (!moveOnStart) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => otherFocus.requestFocus(),
        );
      }
      await tester.pumpAndSettle();
      expect(
        otherFocus.hasPrimaryFocus,
        isTrue,
        reason: 'moveOnStart=$moveOnStart',
      );
    }

    await focusButton();
    update(() => loading = true);
    await tester.pump();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push<void>(
      MaterialPageRoute<void>(
        requestFocus: false,
        builder: (context) => const Scaffold(body: Text('Next screen')),
      ),
    );
    update(() => loading = false);
    await tester.pumpAndSettle();
    expect(find.text('Next screen'), findsOneWidget);
    expect(buttonFocus.hasPrimaryFocus, isFalse);
  });
}

void _noop() {}
