import 'dart:ui';

/// Visual color mode requested for a social button.
enum SocialButtonAppearance {
  /// The provider's default colors.
  providerDefault,

  /// The light variant, where the provider defines one.
  light,

  /// The dark variant, where the provider defines one.
  dark,
}

/// Shared button geometry.
enum SocialButtonShape {
  /// A rectangle with the provider's corner radius.
  rounded,

  /// A rectangle with fully rounded ends.
  pill,

  /// A logo-only circle. The label becomes its tooltip and accessible name.
  circle,
}

/// First-party evidence status for a package appearance or shape.
enum SocialButtonSupport {
  /// First-party guidance allows this treatment.
  supported,

  /// First-party guidance limits or discourages this treatment.
  restricted,

  /// No first-party guidance was verified for this treatment.
  unverified,
}

/// A short explanation in English and Korean.
final class SocialButtonLocalizedReason {
  /// Creates a reason with English and Korean text.
  const SocialButtonLocalizedReason({required this.en, required this.ko});

  /// English text.
  final String en;

  /// Korean text.
  final String ko;

  /// The Korean text for `ko` locales, otherwise the English text.
  String forLocale(Locale locale) =>
      locale.languageCode.toLowerCase() == 'ko' ? ko : en;
}

/// Colors for one button appearance.
final class SocialButtonAppearanceStyle {
  /// Creates an appearance style.
  const SocialButtonAppearanceStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
  });

  /// Button fill color.
  final Color backgroundColor;

  /// Label and progress indicator color.
  final Color foregroundColor;

  /// Outline color, or null for no outline.
  final Color? borderColor;
}

/// What a provider preset supports, with the first-party evidence for it.
final class SocialButtonCapabilities {
  /// Creates capabilities. The collections are copied and unmodifiable.
  SocialButtonCapabilities({
    required List<SocialButtonAppearance> appearances,
    required Map<SocialButtonShape, SocialButtonSupport> shapes,
    required Map<SocialButtonShape, SocialButtonLocalizedReason> shapeReasons,
    required List<String> sources,
    this.providerDefaultShape = SocialButtonShape.rounded,
  }) : appearances = List.unmodifiable(appearances),
       shapes = Map.unmodifiable(shapes),
       shapeReasons = Map.unmodifiable(shapeReasons),
       sources = List.unmodifiable(sources);

  /// Appearances this preset supports.
  final List<SocialButtonAppearance> appearances;

  /// Evidence status for each shape.
  final Map<SocialButtonShape, SocialButtonSupport> shapes;

  /// Why each shape has its evidence status.
  final Map<SocialButtonShape, SocialButtonLocalizedReason> shapeReasons;

  /// First-party pages behind these capabilities.
  final List<String> sources;

  /// The shape the provider's own guidance shows. This is metadata only;
  /// buttons still default to [SocialButtonShape.rounded].
  final SocialButtonShape providerDefaultShape;

  /// Evidence status for [shape].
  SocialButtonSupport shapeSupport(SocialButtonShape shape) => shapes[shape]!;

  /// Resolves the runtime shape without turning evidence metadata into a ban.
  ///
  /// [shapeSupport] remains available so callers can warn when a requested
  /// custom treatment conflicts with or is absent from first-party guidance.
  SocialButtonShape effectiveShape(SocialButtonShape requestedShape) =>
      requestedShape;

  /// [requestedAppearance] when this preset supports it, otherwise
  /// [SocialButtonAppearance.providerDefault].
  SocialButtonAppearance effectiveAppearance(
    SocialButtonAppearance requestedAppearance,
  ) => appearances.contains(requestedAppearance)
      ? requestedAppearance
      : SocialButtonAppearance.providerDefault;
}
