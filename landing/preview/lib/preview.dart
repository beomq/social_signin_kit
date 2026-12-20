import 'package:material_ui/material_ui.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

class PreviewItem {
  const PreviewItem(this.provider, this.appearance, this.ratio, this.logo);

  final Social provider;
  final SocialButtonAppearance appearance;
  final double ratio;
  final ImageProvider logo;
}

class Preview {
  const Preview({
    required this.revision,
    required this.locale,
    required this.horizontal,
    required this.shape,
    required this.appearance,
    required this.items,
  });

  final int revision;
  final Locale locale;
  final bool horizontal;
  final SocialButtonShape shape;
  final SocialButtonAppearance appearance;
  final List<PreviewItem> items;
  bool get lightApple => items.any(
    (item) =>
        item.provider == Social.apple &&
        item.appearance == SocialButtonAppearance.light,
  );

  factory Preview.fromJson(Map<String, dynamic> data) {
    final items = <PreviewItem>[];
    for (final row in data['items'] as List) {
      final path = row['logo'] as String;
      final logo = Uri.base.resolve('../$path');
      final root = Uri.base.resolve('../thumbs/');
      if (!logo.toString().startsWith(root.toString())) {
        throw const FormatException('Expected a local preview thumbnail.');
      }
      items.add(
        PreviewItem(
          Social.values.byName(row['id']),
          SocialButtonAppearance.values.byName(row['appearance']),
          (row['ratio'] as num).toDouble(),
          NetworkImage(logo.toString()),
        ),
      );
    }
    return Preview(
      revision: data['revision'],
      locale: Locale(data['locale']),
      horizontal: data['direction'] == 'horizontal',
      shape: SocialButtonShape.values.byName(data['shape']),
      appearance: SocialButtonAppearance.values.byName(data['appearance']),
      items: items,
    );
  }
}

class ButtonPreview extends StatefulWidget {
  const ButtonPreview({
    super.key,
    required this.preview,
    required this.onLayout,
  });

  final Preview preview;
  final ValueChanged<List<Rect>> onLayout;

  @override
  State<ButtonPreview> createState() => _ButtonPreviewState();
}

class _ButtonPreviewState extends State<ButtonPreview> {
  // A measurement key belongs to the provider, not its index or this frame.
  final _keys = <Social, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final onLayout = widget.onLayout;
    // The host owns drag, keyboard focus and scrolling. Report the actual
    // hit rectangles, including wrapped rows and provider-specific heights.
    final keys = [
      for (final item in preview.items) _keys[item.provider] ??= GlobalKey(),
    ];
    final items = [
      for (final (i, item) in preview.items.indexed)
        SocialButton.custom(
          key: keys[i],
          social: item.provider,
          appearance: item.appearance,
          logoAspectRatio: item.ratio,
          logo: Image(image: item.logo, fit: BoxFit.contain),
          onPressed: () {},
        ),
    ];
    final list = preview.horizontal
        ? SocialButtonList.horizontal
        : SocialButtonList.vertical;
    return LayoutBuilder(
      builder: (context, constraints) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final bounds = <Rect>[];
          for (final key in keys) {
            final box = key.currentContext?.findRenderObject();
            if (box is! RenderBox || !box.hasSize) return;
            final rect = box.localToGlobal(Offset.zero) & box.size;
            bounds.add(
              preview.shape == SocialButtonShape.circle
                  ? Rect.fromCenter(center: rect.center, width: 48, height: 48)
                  : rect,
            );
          }
          onLayout(bounds);
        });
        return Material(
          animationDuration: Duration.zero,
          color: preview.lightApple
              ? const Color(0xff343833)
              : const Color(0xfffffdf7),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Center(
              child: list(
                items: items,
                shape: preview.shape,
                appearance: preview.appearance,
                locale: preview.locale,
                spacing: preview.horizontal ? 8 : 12,
              ),
            ),
          ),
        );
      },
    );
  }
}
