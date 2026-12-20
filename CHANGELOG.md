# Changelog

## 0.3.0 (unreleased)

- Require Flutter 3.50 and Dart 3.14. The buttons now use the standalone
  `material_ui` package instead of the deprecated
  `package:flutter/material.dart`. Apps on Flutter 3.29 to 3.47 keep
  resolving 0.2.x.
- Labels follow the app font in apps that still use
  `package:flutter/material.dart`, and in Cupertino or plain widget apps,
  instead of falling back to the default Material font.
- Idle buttons no longer composite a color filter layer for each logo. The
  logo wash is applied only while hover, focus, or press feedback shows.
- Asset logos decode at the displayed size instead of the source resolution
  and keep the previous frame while a new size loads. Tests that read the
  logo provider now find the `AssetImage` inside a `ResizeImage`.
- Document every public API member.
- The public API is unchanged.

## 0.2.2

- Try sign-in, cancellation, server rejection and retry in the example app
  without a provider account.
- Follow the new README quick start and preview English and Korean buttons.
- Generate setup checklists and Git or local dependencies for six optional
  sign-in modules in the web selector. The modules remain separate from the
  Flutter UI package.
- The public API, runtime dependencies and minimum SDK versions are unchanged.

## 0.2.1

- Support buttons and button lists in dialogs that measure intrinsic size.
- Keep labels readable and wide logos proportional in narrow layouts.
- Restore keyboard focus after loading, including when a macOS app returns
  from an external sign-in window. Preserve any field the app has focused.
- Preserve wide logo ratios in Dart exported by the web selector and use
  provider source pages for logos with temporary download URLs.
- Export logo ZIP member checksums and distinguish direct downloads from
  source pages in version 2 of the selector manifest.

## 0.2.0

- Preserve stateful logos through press, hover, focus, and disabled transitions.
- Show feedback for quick taps without delaying activation callbacks.
- Use a shared contrast-preserving wash for LINE and VK interactions.
- Use dark labels for LINE, Naver, and VK to meet 4.5:1 active text contrast.
- Fade the complete disabled button uniformly, preserving opaque logo edges.
- Add `SocialButton.custom` for widget logos and `focusNode`/`autofocus` to both
  button APIs. `SocialButton.logo` is now nullable for the custom constructor.
- Add app-controlled `isLoading` to both button APIs, retaining size and logo
  state while replacing content with progress and blocking activation.
- Correct installation instructions, required-logo examples, and shape guidance.

## 0.1.2

- Keep opaque logo backgrounds in sync with button press, hover, and focus
  feedback, including intermediate animation frames.
- Replace ink ripples with a shared animated feedback wash while preserving
  label contrast, original logo assets, and button input semantics.
- Add pixel regression coverage for circular and rectangular logo backgrounds.

## 0.1.1

- Rewrote the public README in English with ASCII-only text for pub.dev validation.
- Corrected list examples to use `SocialButtonList.vertical`,
  `SocialButtonList.horizontal`, and `items` from the current public API.
- No runtime or public API changes.

## 0.1.0

- Public package contains UI code only; applications provide a required logo asset path.
- Removed package logo assets and automatic appearance-specific logo selection.
- Added caller-selected logo aspect ratio for complete wide marks.

Initial public code-only release.

- 35 provider style presets with Korean/English labels and caller-supplied logos.
- `SocialButton`, vertical/horizontal `SocialButtonList`, rounded/pill/circle shapes.
- Provider-default/light/dark palette presets where supported.
- Unsupported appearances retain the provider default and report once per provider/request in debug mode.
- Explicit app logo paths and per-item appearance overrides take precedence over list settings.
- Provider palette and capability metadata with first-party reference links.
- Original package code and documentation licensed under MIT; no third-party logos ship.

This package renders UI and invokes app callbacks. It does not implement
authentication, tokens, network requests, or provider approval. Public asset
redistribution remains subject to the recorded provider terms.
