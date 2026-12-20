import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:landing_preview/preview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

void main() {
  final logo = MemoryImage(
    File('../thumbs/social/google.webp').readAsBytesSync(),
  );
  final catalog =
      jsonDecode(File('../logo-catalog.json').readAsStringSync()) as List;

  test('catalog names and labels agree with the package in both languages', () {
    for (final row in catalog) {
      final data = socialLoginProviderData(Social.values.byName(row['id']));
      for (final language in ['ko', 'en']) {
        expect(data.labelFor(Locale(language)), row['label'][language]);
      }
    }
  });

  Future<List<Rect>> render(WidgetTester tester, Preview preview) async {
    late List<Rect> bounds;
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 110,
            height: 80,
            child: ButtonPreview(
              preview: preview,
              onLayout: (value) => bounds = value,
            ),
          ),
        ),
      ),
    );
    return bounds;
  }

  Preview selection(bool horizontal) => Preview(
    revision: 1,
    locale: const Locale('ko'),
    horizontal: horizontal,
    shape: SocialButtonShape.circle,
    appearance: SocialButtonAppearance.light,
    items: [
      for (final social in [Social.kakao, Social.google, Social.apple])
        PreviewItem(social, SocialButtonAppearance.light, 1, logo),
    ],
  );

  testWidgets('borderless Apple presets contrast with the preview surface', (
    tester,
  ) async {
    for (final appearance in SocialButtonAppearance.values) {
      await render(
        tester,
        Preview(
          revision: 1,
          locale: const Locale('ko'),
          horizontal: false,
          shape: SocialButtonShape.circle,
          appearance: appearance,
          items: [PreviewItem(Social.apple, appearance, 1, logo)],
        ),
      );
      final surface = tester.widget<Material>(
        find
            .ancestor(
              of: find.byType(SocialButtonList),
              matching: find.byType(Material),
            )
            .first,
      );
      final button = tester.widget<TextButton>(find.byType(TextButton));
      final fill = button.style!.backgroundColor!.resolve({})!;
      expect(
        fill,
        appearance == SocialButtonAppearance.light
            ? Colors.white
            : Colors.black,
      );
      expect(
        ThemeData.estimateBrightnessForColor(surface.color!),
        isNot(ThemeData.estimateBrightnessForColor(fill)),
      );
    }
  });

  testWidgets('reported hit areas follow wrapped widgets in selection order', (
    tester,
  ) async {
    final bounds = await render(tester, selection(true));
    expect(bounds[0].top, bounds[1].top);
    expect(bounds[1].left, greaterThan(bounds[0].left));
    expect(bounds[2].top, greaterThan(bounds[0].bottom));
    for (final (i, name) in ['카카오 로그인', 'Google 로그인', 'Apple 로그인'].indexed) {
      final tooltip = find.byWidgetPredicate(
        (widget) => widget is Tooltip && widget.message == name,
      );
      expect(bounds[i], tester.getRect(tooltip));
    }
  });

  testWidgets('a vertical circle only claims the centered touch target', (
    tester,
  ) async {
    final bounds = await render(tester, selection(false));
    expect(bounds.first, const Rect.fromLTWH(31, 0, 48, 48));
    expect(bounds.last, const Rect.fromLTWH(31, 120, 48, 48));
  });

  testWidgets('adding a provider preserves existing buttons and their layout', (
    tester,
  ) async {
    final initial = selection(false);
    final before = await render(tester, initial);
    final button = find.byWidgetPredicate(
      (widget) => widget is SocialButton && widget.social == Social.google,
    );
    final original = tester.element(button);
    final after = await render(
      tester,
      Preview(
        revision: 2,
        locale: initial.locale,
        horizontal: initial.horizontal,
        shape: initial.shape,
        appearance: initial.appearance,
        items: [
          ...initial.items,
          PreviewItem(Social.naver, SocialButtonAppearance.dark, 1, logo),
        ],
      ),
    );
    expect(tester.element(button), same(original));
    expect(after.take(before.length), before);
    expect(after.last.top, greaterThan(before.last.bottom));
  });
}
