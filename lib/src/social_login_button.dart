import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'social_button_models.dart';
import 'social_login_provider.dart';

/// Shapes for the compatibility [SocialLoginButton].
enum SocialLoginButtonShape {
  /// A rounded rectangle, like [SocialButtonShape.rounded].
  rectangle,

  /// A logo-only circle, like [SocialButtonShape.circle].
  circle,
}

final _reportedAppearanceFallbacks = <(Social, SocialButtonAppearance)>{};

/// A UI-only sign-in button. The application owns the callback.
///
/// The required [logo] loads from the consuming application's asset bundle.
/// This package does not include or redistribute provider logos.
/// Explicit settings override the enclosing [SocialButtonList].
class SocialButton extends StatelessWidget {
  /// Creates a button whose [logo] is an asset path in the app bundle.
  const SocialButton({
    super.key,
    required this.social,
    required this.onPressed,
    required String this.logo,
    this.isLoading = false,
    this.logoAspectRatio = 1,
    this.shape,
    this.appearance,
    this.size,
    this.locale,
    this.label,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : logoWidget = null;

  /// Supplies an app-owned widget, including SVG or memory-backed images.
  const SocialButton.custom({
    super.key,
    required this.social,
    required this.onPressed,
    required Widget logo,
    this.isLoading = false,
    this.logoAspectRatio = 1,
    this.shape,
    this.appearance,
    this.size,
    this.locale,
    this.label,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : logo = null,
       logoWidget = logo;

  /// The provider whose label and palette the button uses.
  final Social social;

  /// Called when the button is activated. Null disables the button.
  final VoidCallback? onPressed;

  /// App asset path of the logo. Null for [SocialButton.custom].
  final String? logo;

  /// App-owned logo widget from [SocialButton.custom]. Null for asset logos.
  final Widget? logoWidget;

  /// Focus node owned by the app, for example to restore focus after sign-in.
  final FocusNode? focusNode;

  /// Whether the button requests focus when it is first built.
  final bool autofocus;

  /// App-owned progress state. Hides content, preserves size, and blocks input.
  final bool isLoading;

  /// Width divided by height of the caller-supplied logo. Circles stay square.
  /// Labelled buttons can shrink the logo proportionally in narrow layouts.
  final double logoAspectRatio;

  /// Null inherits the list shape, then defaults to [SocialButtonShape.rounded].
  final SocialButtonShape? shape;

  /// Null inherits the list appearance, then uses the provider default.
  final SocialButtonAppearance? appearance;

  /// Positive, finite minimum height, or circle diameter. Defaults to 48.
  ///
  /// Labelled buttons can grow with text scaling. Sizes below 48 retain a
  /// minimum 48 logical pixel touch target; parents must allow that space.
  final double? size;

  /// Null inherits the list locale, then Flutter's [Localizations] locale.
  /// Without localizations, English is used. Only `ko` selects Korean.
  final Locale? locale;

  /// Visible label. Null uses the provider label for the resolved locale.
  final String? label;

  /// Accessible name. Null uses the visible label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    assert(logo == null || logo!.trim().isNotEmpty, 'logo must not be blank.');
    assert(
      logoAspectRatio.isFinite && logoAspectRatio > 0,
      'logoAspectRatio must be positive and finite.',
    );
    final defaults = _SocialButtonDefaults.maybeOf(context);
    final data = socialLoginProviderData(social);
    final effectiveSize = size ?? defaults?.size ?? 48;
    final requestedShape =
        shape ?? defaults?.shape ?? SocialButtonShape.rounded;
    final effectiveShape = data.capabilities.effectiveShape(requestedShape);
    final requestedAppearance =
        appearance ??
        defaults?.appearance ??
        SocialButtonAppearance.providerDefault;
    final effectiveAppearance = data.capabilities.effectiveAppearance(
      requestedAppearance,
    );
    assert(() {
      if (requestedAppearance != effectiveAppearance &&
          _reportedAppearanceFallbacks.add((social, requestedAppearance))) {
        debugPrint(
          '[social_signin_kit] ${social.name}: '
          '${requestedAppearance.name} is not supported; '
          'using ${effectiveAppearance.name}. '
          'Available: ${data.capabilities.appearances.map((value) => value.name).join(', ')}.',
        );
      }
      return true;
    }());
    final resolvedLogo =
        logoWidget ??
        Image.asset(
          logo!,
          key: ValueKey(logo),
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          gaplessPlayback: true,
          cacheHeight: _logoDecodeHeight(context, social, effectiveSize),
          errorBuilder: (context, error, stackTrace) => _LogoAssetError(
            path: logo!,
            error: error,
            stackTrace: stackTrace,
          ),
        );
    return _SocialButton(
      provider: social,
      logo: resolvedLogo,
      focusNode: focusNode,
      autofocus: autofocus,
      onPressed: onPressed,
      isLoading: isLoading,
      shape: effectiveShape,
      appearance: effectiveAppearance,
      size: effectiveSize,
      locale: locale ?? defaults?.locale,
      label: label,
      semanticLabel: semanticLabel,
      expand: defaults?.expand ?? true,
      usesProviderLogoLayout: true,
      logoAspectRatio: logoAspectRatio,
    );
  }
}

/// Common settings for a group of buttons, without replacing explicit items.
///
/// Vertical lists stretch labelled buttons to the available width (280 when
/// unbounded). Horizontal lists keep natural widths and wrap into new runs,
/// also using 280 as their available width when the parent is unbounded.
/// An explicit circle remains square, including inside a vertical list.
/// This widget does not own scrolling.
class SocialButtonList extends StatelessWidget {
  /// Stacks [items] in a column and stretches labelled buttons to its width.
  const SocialButtonList.vertical({
    super.key,
    required this.items,
    this.shape = SocialButtonShape.rounded,
    this.appearance = SocialButtonAppearance.providerDefault,
    this.size = 48,
    this.locale,
    this.spacing = 8,
  }) : _vertical = true;

  /// Places [items] in rows that wrap. Items default to circles.
  const SocialButtonList.horizontal({
    super.key,
    required this.items,
    this.shape = SocialButtonShape.circle,
    this.appearance = SocialButtonAppearance.providerDefault,
    this.size = 48,
    this.locale,
    this.spacing = 8,
  }) : _vertical = false;

  /// Buttons to show, in order.
  final List<SocialButton> items;

  /// Shape for items that do not set [SocialButton.shape].
  final SocialButtonShape shape;

  /// Appearance for items that do not set [SocialButton.appearance].
  final SocialButtonAppearance appearance;

  /// Size for items that do not set [SocialButton.size].
  final double size;

  /// Locale for items that do not set [SocialButton.locale].
  final Locale? locale;

  /// Space between items, and between horizontal runs. Defaults to 8.
  final double spacing;
  final bool _vertical;

  @override
  Widget build(BuildContext context) {
    assert(size.isFinite && size > 0, 'size must be positive and finite.');
    assert(
      spacing.isFinite && spacing >= 0,
      'spacing must be non-negative and finite.',
    );
    return _SocialButtonDefaults(
      shape: shape,
      appearance: appearance,
      size: size,
      locale: locale,
      expand: _vertical,
      child: LimitedBox(
        maxWidth: 280,
        child: _vertical
            ? SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      if (index > 0) SizedBox(height: spacing),
                      items[index],
                    ],
                  ],
                ),
              )
            : Wrap(spacing: spacing, runSpacing: spacing, children: items),
      ),
    );
  }
}

class _SocialButtonDefaults extends InheritedWidget {
  const _SocialButtonDefaults({
    required this.shape,
    required this.appearance,
    required this.size,
    required this.locale,
    required this.expand,
    required super.child,
  });

  final SocialButtonShape shape;
  final SocialButtonAppearance appearance;
  final double size;
  final Locale? locale;
  final bool expand;

  static _SocialButtonDefaults? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SocialButtonDefaults>();

  @override
  bool updateShouldNotify(_SocialButtonDefaults oldWidget) =>
      shape != oldWidget.shape ||
      appearance != oldWidget.appearance ||
      size != oldWidget.size ||
      locale != oldWidget.locale ||
      expand != oldWidget.expand;
}

/// Compatibility API accepting a caller-supplied logo widget.
class SocialLoginButton extends StatelessWidget {
  /// Creates a 48 pixel button with a caller-supplied [logo] widget.
  const SocialLoginButton({
    super.key,
    required this.provider,
    required this.logo,
    required this.onPressed,
    this.isLoading = false,
    this.shape = SocialLoginButtonShape.rectangle,
    this.appearance = SocialButtonAppearance.providerDefault,
    this.locale,
    this.label,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// The provider whose label and palette the button uses.
  final SocialLoginProvider provider;

  /// Logo widget supplied by the app.
  final Widget logo;

  /// Called when the button is activated. Null disables the button.
  final VoidCallback? onPressed;

  /// App-owned progress state. Hides content, preserves size, and blocks input.
  final bool isLoading;

  /// Focus node owned by the app, for example to restore focus after sign-in.
  final FocusNode? focusNode;

  /// Whether the button requests focus when it is first built.
  final bool autofocus;

  /// Rectangle or circle shape.
  final SocialLoginButtonShape shape;

  /// Provider color appearance.
  final SocialButtonAppearance appearance;

  /// Label locale. Null uses Flutter's [Localizations] locale, then English.
  final Locale? locale;

  /// Visible label. Null uses the provider label for the resolved locale.
  final String? label;

  /// Accessible name. Null uses the visible label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final requestedShape = shape == SocialLoginButtonShape.circle
        ? SocialButtonShape.circle
        : SocialButtonShape.rounded;
    final effectiveShape = socialLoginProviderData(provider).capabilities
        .effectiveShape(requestedShape);
    return _SocialButton(
      provider: provider,
      logo: logo,
      focusNode: focusNode,
      autofocus: autofocus,
      onPressed: onPressed,
      isLoading: isLoading,
      shape: effectiveShape,
      appearance: appearance,
      size: 48,
      locale: locale,
      label: label,
      semanticLabel: semanticLabel,
      expand: true,
      usesProviderLogoLayout: false,
    );
  }
}

class _SocialButton extends StatefulWidget {
  const _SocialButton({
    required this.provider,
    required this.logo,
    required this.onPressed,
    required this.isLoading,
    required this.focusNode,
    required this.autofocus,
    required this.shape,
    required this.appearance,
    required this.size,
    required this.locale,
    required this.label,
    required this.semanticLabel,
    required this.expand,
    required this.usesProviderLogoLayout,
    this.logoAspectRatio = 1,
  });

  final Social provider;
  final Widget logo;
  final VoidCallback? onPressed;
  final bool isLoading;
  final FocusNode? focusNode;
  final bool autofocus;
  final SocialButtonShape shape;
  final SocialButtonAppearance appearance;
  final double size;
  final Locale? locale;
  final String? label;
  final String? semanticLabel;
  final bool expand;
  final bool usesProviderLogoLayout;
  final double logoAspectRatio;

  @override
  State<_SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<_SocialButton> {
  final _states = WidgetStatesController();
  FocusNode? _ownedFocusNode;
  final _loadingFocus = FocusNode(skipTraversal: true);
  FocusAttachment? _loadingAttachment;
  bool _tapFeedback = false;
  Timer? _feedbackTimer;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _states.update(
      WidgetState.disabled,
      widget.onPressed == null || widget.isLoading,
    );
  }

  @override
  void didUpdateWidget(_SocialButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateLoadingFocus(oldWidget);
    _states.update(
      WidgetState.disabled,
      widget.onPressed == null || widget.isLoading,
    );
    if (widget.onPressed == null || widget.isLoading) {
      _states.update(WidgetState.pressed, false);
      _feedbackTimer?.cancel();
      _tapFeedback = false;
    }
  }

  @override
  void dispose() {
    _detachLoadingFocus();
    _loadingFocus.dispose();
    _ownedFocusNode?.dispose();
    _feedbackTimer?.cancel();
    _states.dispose();
    super.dispose();
  }

  void _detachLoadingFocus() {
    FocusManager.instance.removeListener(_handleLoadingFocusChange);
    // Detaching this leaf removes it from the scope's previous-focus history.
    _loadingAttachment?.detach();
    _loadingAttachment = null;
  }

  void _handleLoadingFocusChange() {
    if (_loadingFocus.hasPrimaryFocus) {
      // The desktop window can resume after the login has already completed.
      if (!widget.isLoading) _restoreLoadingFocus(_focusNode);
      return;
    }
    final manager = FocusManager.instance;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (manager.primaryFocus == manager.rootScope &&
        lifecycle != null &&
        lifecycle != AppLifecycleState.resumed &&
        _loadingFocus.enclosingScope?.focusedChild == _loadingFocus) {
      // Flutter temporarily focuses rootScope and remembers the parked node
      // while the window is inactive. Detaching it would cancel that restore.
      return;
    }
    _detachLoadingFocus();
  }

  void _updateLoadingFocus(_SocialButton oldWidget) {
    if (widget.focusNode != oldWidget.focusNode) {
      _detachLoadingFocus();
      return;
    }
    if (widget.isLoading == oldWidget.isLoading) return;
    final target = _focusNode;
    if (widget.isLoading) {
      if (target.hasPrimaryFocus &&
          target.enclosingScope?.focusedChild == target &&
          MediaQuery.maybeNavigationModeOf(context) !=
              NavigationMode.directional) {
        // Release the TextButton before its disabled InkWell rebuilds, then
        // park focus at the same position in the form's traversal order.
        target.canRequestFocus = false;
        _loadingAttachment = _loadingFocus.attach(context)..reparent();
        FocusManager.instance.addListener(_handleLoadingFocusChange);
        _loadingFocus.requestFocus();
      }
    } else if (_loadingFocus.hasPrimaryFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _restoreLoadingFocus(target);
      });
    }
  }

  void _restoreLoadingFocus(FocusNode target) {
    // Allow simultaneous focus requests from the host to take effect first.
    scheduleMicrotask(() {
      if (!mounted || _loadingAttachment == null || widget.isLoading) return;
      FocusManager.instance.applyFocusChangesIfNeeded();
      if (!_loadingFocus.hasPrimaryFocus) return;
      if (ModalRoute.isCurrentOf(context) == false) {
        _loadingFocus.unfocus();
      } else if (widget.onPressed != null && _focusNode == target) {
        target.requestFocus();
      } else {
        _loadingFocus.unfocus(
          disposition: UnfocusDisposition.previouslyFocusedChild,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _loadingAttachment?.reparent();
    final provider = widget.provider;
    final appearance = widget.appearance;
    final locale = widget.locale;
    final label = widget.label;
    final semanticLabel = widget.semanticLabel;
    final size = widget.size;
    final usesProviderLogoLayout = widget.usesProviderLogoLayout;
    final shape = widget.shape;
    final logo = widget.logo;
    final logoAspectRatio = widget.logoAspectRatio;
    final onPressed = widget.isLoading ? null : widget.onPressed;
    final expand = widget.expand;
    assert(_debugCheckInput());
    final data = socialLoginProviderData(provider);
    final appearanceStyle = data.appearanceStyle(appearance);
    final resolvedLocale =
        locale ?? Localizations.maybeLocaleOf(context) ?? const Locale('en');
    final visibleLabel = label ?? data.labelFor(resolvedLocale);
    final accessibilityLabel = semanticLabel ?? visibleLabel;
    final spec = _buttonSpec(
      provider,
      size: size,
      usesProviderLogoLayout: usesProviderLogoLayout,
    );
    final logoSize = spec.logoSize ?? size / 2;
    final logoSlot = _LogoSlot(
      logo: logo,
      size: logoSize,
      aspectRatio: shape == SocialButtonShape.circle ? 1 : logoAspectRatio,
    );
    final content = TextButton(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      statesController: _states,
      onPressed: onPressed == null
          ? null
          : () {
              setState(() => _tapFeedback = true);
              _feedbackTimer?.cancel();
              _feedbackTimer = Timer(kThemeChangeDuration, () {
                setState(() => _tapFeedback = false);
              });
              onPressed();
            },
      style: _buttonStyle(
        data,
        appearanceStyle,
        spec,
        _labelBaseStyle(context),
      ),
      child: Semantics(
        label: accessibilityLabel,
        value: widget.isLoading
            ? (resolvedLocale.languageCode.toLowerCase() == 'ko'
                  ? '로딩 중'
                  : 'Loading')
            : null,
        liveRegion: widget.isLoading,
        excludeSemantics: true,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Visibility(
              visible: !widget.isLoading,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: shape == SocialButtonShape.circle
                  ? logoSlot
                  : _labelledContent(spec, logoSlot, visibleLabel),
            ),
            if (widget.isLoading)
              Positioned.fill(
                child: Center(
                  child: SizedBox.square(
                    dimension: shape == SocialButtonShape.circle
                        ? (size / 2).clamp(1, 20).toDouble()
                        : 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: appearanceStyle.foregroundColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final button = ValueListenableBuilder<Set<WidgetState>>(
      valueListenable: _states,
      builder: (context, states, child) => AnimatedOpacity(
        opacity: states.contains(WidgetState.disabled)
            ? (widget.isLoading ? 1 : 0.5)
            : 1,
        duration: kThemeChangeDuration,
        child: child,
      ),
      child: content,
    );

    if (shape == SocialButtonShape.circle) {
      return Align(
        alignment: Alignment.center,
        widthFactor: 1,
        heightFactor: 1,
        child: Tooltip(
          message: accessibilityLabel,
          excludeFromSemantics: true,
          child: SizedBox.square(
            dimension: size < 48 ? 48 : size,
            child: Center(child: button),
          ),
        ),
      );
    }

    if (!expand) return button;

    return LimitedBox(
      maxWidth: spec.preferredWidth,
      child: SizedBox(width: double.infinity, child: button),
    );
  }

  Widget _labelledContent(
    _ProviderButtonSpec spec,
    _LogoSlot logoSlot,
    String label,
  ) {
    final spacing = spec.logoLabelSpacing;
    final separator = spec.separatorColor;
    return OverflowBar(
      alignment: widget.expand ? MainAxisAlignment.center : null,
      spacing: spacing,
      overflowSpacing: 4,
      overflowAlignment: OverflowBarAlignment.center,
      children: [
        if (separator == null)
          logoSlot
        else
          Stack(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(end: spacing + 1),
                child: logoSlot,
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: 1,
                child: Container(
                  key: const ValueKey('line-separator'),
                  color: separator,
                ),
              ),
            ],
          ),
        Text(label, textAlign: TextAlign.center),
      ],
    );
  }

  bool _debugCheckInput() {
    final size = widget.size;
    final label = widget.label;
    final semanticLabel = widget.semanticLabel;
    assert(size.isFinite && size > 0, 'size must be positive and finite.');
    assert(
      label == null || label.trim().isNotEmpty,
      'label must not be blank.',
    );
    assert(
      label == null || (!label.contains('\n') && !label.contains('\r')),
      'label must not contain line breaks.',
    );
    assert(
      semanticLabel == null || semanticLabel.trim().isNotEmpty,
      'semanticLabel must not be blank.',
    );
    return true;
  }

  ButtonStyle _buttonStyle(
    SocialLoginProviderData data,
    SocialButtonAppearanceStyle appearanceStyle,
    _ProviderButtonSpec spec,
    TextStyle themeTextStyle,
  ) {
    final shape = widget.shape;
    final size = widget.size;
    final isCircle = shape == SocialButtonShape.circle;
    // Disabled opacity is applied once to the complete button, including the
    // caller-owned logo. Keeping the base palette avoids opaque logo seams.
    // Choose a visible wash without reducing the tested text contrast.
    // These washes are package choices, not official interaction colors.
    final overlayBase = appearanceStyle.foregroundColor.computeLuminance() > 0.5
        ? (appearanceStyle.backgroundColor.computeLuminance() < 0.02
              ? Colors.white
              : Colors.black)
        : (appearanceStyle.backgroundColor.computeLuminance() < 0.8
              ? Colors.white
              : Colors.black);
    Color foregroundFor(Set<WidgetState> states) {
      return appearanceStyle.foregroundColor;
    }

    Color feedbackFor(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) {
        return Colors.transparent;
      }
      if (states.contains(WidgetState.pressed) || _tapFeedback) {
        return overlayBase.withValues(alpha: 0.12);
      }
      if (states.contains(WidgetState.focused)) {
        return overlayBase.withValues(alpha: 0.12);
      }
      if (states.contains(WidgetState.hovered)) {
        return overlayBase.withValues(alpha: 0.08);
      }
      return Colors.transparent;
    }

    return ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      // Ink paints below opaque caller-owned logos. Give the logo the same
      // state wash without dimming the label or adding another input owner.
      splashFactory: NoSplash.splashFactory,
      backgroundBuilder: (context, states, child) =>
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(begin: feedbackFor({}), end: feedbackFor(states)),
            duration: kThemeChangeDuration,
            builder: (context, color, child) => Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(child: ColoredBox(color: color!)),
                _LogoFeedback(color: color, child: child!),
              ],
            ),
            child: child,
          ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        return appearanceStyle.backgroundColor;
      }),
      foregroundColor: WidgetStateProperty.resolveWith(foregroundFor),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return null;
        }
        return Colors.transparent;
      }),
      side: WidgetStateProperty.resolveWith((states) {
        if (!states.contains(WidgetState.disabled) &&
            states.contains(WidgetState.focused)) {
          return BorderSide(color: appearanceStyle.foregroundColor, width: 2);
        }
        final borderColor = appearanceStyle.borderColor;
        return borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor);
      }),
      shape: WidgetStatePropertyAll(switch (shape) {
        SocialButtonShape.circle => const CircleBorder(),
        SocialButtonShape.pill => const StadiumBorder(),
        SocialButtonShape.rounded => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spec.cornerRadius),
        ),
      }),
      textStyle: WidgetStateProperty.resolveWith(
        (states) => themeTextStyle.copyWith(
          fontSize: spec.fontSize,
          height: spec.lineHeight,
          fontWeight: spec.fontWeight,
          color: foregroundFor(states),
        ),
      ),
      padding: WidgetStatePropertyAll(
        isCircle
            ? EdgeInsets.all(
                ((size - (spec.logoSize ?? size / 2)) / 2)
                    .clamp(0, size / 4)
                    .toDouble(),
              )
            : spec.padding,
      ),
      minimumSize: WidgetStatePropertyAll(
        isCircle
            ? Size.square(size)
            : Size(0, size < spec.minimumHeight ? spec.minimumHeight : size),
      ),
      fixedSize: isCircle ? WidgetStatePropertyAll(Size.square(size)) : null,
      maximumSize: const WidgetStatePropertyAll(Size.infinite),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.padded,
      alignment: Alignment.center,
    );
  }
}

final class _ProviderButtonSpec {
  const _ProviderButtonSpec({
    this.logoSize,
    this.logoLabelSpacing = 8,
    this.separatorColor,
    this.cornerRadius = 8,
    this.minimumHeight = 48,
    this.preferredWidth = 280,
    this.fontSize = 14,
    this.lineHeight,
    this.fontWeight = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final double? logoSize;
  final double logoLabelSpacing;
  final Color? separatorColor;
  final double cornerRadius;
  final double minimumHeight;
  final double preferredWidth;
  final double fontSize;
  final double? lineHeight;
  final FontWeight fontWeight;
  final EdgeInsets padding;
}

_ProviderButtonSpec _buttonSpec(
  Social provider, {
  required double size,
  required bool usesProviderLogoLayout,
}) => switch (provider) {
  Social.microsoft => _ProviderButtonSpec(
    logoSize: usesProviderLogoLayout ? 21 : null,
  ),
  Social.line =>
    usesProviderLogoLayout
        ? _ProviderButtonSpec(
            logoSize: 30,
            logoLabelSpacing: size * 4 / 11,
            separatorColor: const Color(0x14000000),
            padding: EdgeInsets.symmetric(
              horizontal: size * 4 / 11,
              vertical: size * 2 / 11,
            ),
          )
        : const _ProviderButtonSpec(separatorColor: Color(0x14000000)),
  Social.slack => const _ProviderButtonSpec(
    logoSize: 20,
    logoLabelSpacing: 12,
    minimumHeight: 44,
    preferredWidth: 256,
    fontSize: 16,
    fontWeight: FontWeight.bold,
  ),
  Social.vk => const _ProviderButtonSpec(
    logoSize: 28,
    minimumHeight: 44,
    fontSize: 16,
    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  ),
  Social.kakao => const _ProviderButtonSpec(
    logoSize: 48,
    cornerRadius: 12,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    padding: EdgeInsets.symmetric(horizontal: 16),
  ),
  Social.naver => _ProviderButtonSpec(
    logoSize: usesProviderLogoLayout ? 45 : null,
    logoLabelSpacing: 8,
    minimumHeight: 56,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
  ),
  Social.google => _ProviderButtonSpec(
    logoSize: usesProviderLogoLayout ? 20 : null,
    logoLabelSpacing: usesProviderLogoLayout ? 10 : 8,
    fontSize: 14,
    lineHeight: 20 / 14,
    fontWeight: FontWeight.w500,
    padding: usesProviderLogoLayout
        ? const EdgeInsets.fromLTRB(12, 10, 12, 10)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  ),
  Social.apple => const _ProviderButtonSpec(
    logoSize: 44,
    cornerRadius: 15,
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
  ),
  Social.spotify => const _ProviderButtonSpec(
    logoSize: 24,
    logoLabelSpacing: 12,
  ),
  _ => _ProviderButtonSpec(logoSize: usesProviderLogoLayout ? 24 : null),
};

/// Physical pixel height that covers the logo slot of an asset logo.
///
/// The slot never grows past the provider logo size, so decoding the app's
/// image at this height keeps it sharp without holding the source resolution.
int _logoDecodeHeight(BuildContext context, Social social, double size) {
  final extent =
      _buttonSpec(social, size: size, usesProviderLogoLayout: true).logoSize ??
      size / 2;
  final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
  return (extent * pixelRatio).ceil();
}

/// Label typography from the enclosing `material_ui` [Theme].
///
/// Apps that still use `package:flutter/material.dart`, Cupertino, or plain
/// widgets provide a different theme class that this package cannot read.
/// Their ambient [DefaultTextStyle] carries the app font, so follow it.
TextStyle _labelBaseStyle(BuildContext context) {
  final themed = Theme.of(context).textTheme.labelLarge!;
  if (context.findAncestorWidgetOfExactType<Theme>() != null) return themed;
  final ambient = DefaultTextStyle.of(context).style;
  // MaterialApp marks text outside any Material surface with a monospace,
  // double-underlined warning style. Keep the package typography in that case.
  final isMaterialWarning =
      ambient.fontFamily == 'monospace' &&
      ambient.decorationStyle == TextDecorationStyle.double;
  if (ambient.fontFamily == null || isMaterialWarning) return themed;
  return themed.copyWith(
    fontFamily: ambient.fontFamily,
    fontFamilyFallback: ambient.fontFamilyFallback,
  );
}

class _LogoFeedback extends InheritedWidget {
  const _LogoFeedback({required this.color, required super.child});

  final Color color;

  @override
  bool updateShouldNotify(_LogoFeedback oldWidget) => color != oldWidget.color;
}

class _LogoSlot extends StatelessWidget {
  const _LogoSlot({
    required this.logo,
    required this.size,
    this.aspectRatio = 1,
  });

  final Widget logo;
  final double size;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final feedback = context
        .dependOnInheritedWidgetOfExactType<_LogoFeedback>()!;
    return SizedBox(
      width: size * aspectRatio,
      height: size,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ExcludeSemantics(
            child: _LogoWash(color: feedback.color, child: logo),
          ),
        ),
      ),
    );
  }
}

/// Tints the logo's opaque pixels with the interaction wash.
///
/// Unlike [ColorFiltered], it composites only while the wash is visible, so
/// idle buttons paint their logos without an offscreen layer.
class _LogoWash extends SingleChildRenderObjectWidget {
  const _LogoWash({required this.color, super.child});

  final Color color;

  @override
  _RenderLogoWash createRenderObject(BuildContext context) =>
      _RenderLogoWash(color);

  @override
  void updateRenderObject(BuildContext context, _RenderLogoWash renderObject) {
    renderObject.color = color;
  }
}

class _RenderLogoWash extends RenderProxyBox {
  _RenderLogoWash(this._color);

  Color _color;

  set color(Color value) {
    if (value == _color) return;
    final wasVisible = _color.a > 0;
    _color = value;
    if (wasVisible != value.a > 0) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _color.a > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || _color.a == 0) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushColorFilter(
      offset,
      ColorFilter.mode(_color, BlendMode.srcATop),
      super.paint,
      oldLayer: layer as ColorFilterLayer?,
    );
  }
}

// Report each failed image once, while keeping the visual failure inside the
// logo slot. Throwing in Image.errorBuilder would render a raw ErrorWidget and
// repeat diagnostics whenever the surrounding button rebuilds.
class _LogoAssetError extends StatefulWidget {
  const _LogoAssetError({
    required this.path,
    required this.error,
    required this.stackTrace,
  });

  final String path;
  final Object error;
  final StackTrace? stackTrace;

  @override
  State<_LogoAssetError> createState() => _LogoAssetErrorState();
}

class _LogoAssetErrorState extends State<_LogoAssetError> {
  @override
  void initState() {
    super.initState();
    _report();
  }

  @override
  void didUpdateWidget(_LogoAssetError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path || widget.error != oldWidget.error) {
      _report();
    }
  }

  void _report() => FlutterError.reportError(
    FlutterErrorDetails(
      exception: FlutterError.fromParts([
        ErrorSummary(
          'Unable to load SocialButton logo asset: "${widget.path}".',
        ),
        ErrorDescription(
          'Expected an image at "${widget.path}" in the application asset '
          'bundle. Add and declare it under flutter/assets in '
          'pubspec.yaml, or pass a different logo path.',
        ),
        DiagnosticsProperty<Object>('Asset error', widget.error),
      ]),
      stack: widget.stackTrace,
      library: 'social_signin_kit',
    ),
  );

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Missing logo asset: "${widget.path}"',
    excludeFromSemantics: true,
    child: const SizedBox.expand(
      child: FittedBox(child: Icon(Icons.broken_image_outlined, size: 24)),
    ),
  );
}
