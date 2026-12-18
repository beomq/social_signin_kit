import 'dart:async';

import 'package:flutter/material.dart';
import 'package:social_signin_kit/social_signin_kit.dart';

import 'demo_logo.dart';
import 'gallery_design.dart';

enum _Outcome { cancelled, rejected, signedIn }

/// An offline exercise. The user supplies the response instead of an SDK.
class SignInDemo extends StatefulWidget {
  const SignInDemo({super.key});

  @override
  State<SignInDemo> createState() => _SignInDemoState();
}

class _SignInDemoState extends State<SignInDemo> {
  Completer<_Outcome>? _pending;
  Social? _provider;
  _Outcome? _outcome;
  int _attempts = 0;
  int _sessions = 0;

  bool get _signedIn => _outcome == _Outcome.signedIn;

  Future<void> _start(Social provider) async {
    // The old callbacks can still fire before the next frame is drawn.
    if (_pending != null || _signedIn) return;
    final request = Completer<_Outcome>();
    setState(() {
      _pending = request;
      _provider = provider;
      _outcome = null;
      _attempts++;
    });

    // In an app, await the provider AND the app's session exchange here.
    final outcome = await request.future;
    if (!mounted || _pending != request) return;
    setState(() {
      _pending = null;
      _outcome = outcome;
      if (_signedIn) _sessions++;
    });
  }

  @override
  void dispose() {
    final pending = _pending;
    if (pending != null && !pending.isCompleted) {
      pending.complete(_Outcome.cancelled);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final request = _pending;
    final name =
        _provider == null
            ? ''
            : socialLoginProviderData(_provider!).displayName;
    final status = switch (_outcome) {
      _Outcome.signedIn =>
        ko ? '$name 모의 세션을 발급했습니다.' : '$name demo session issued.',
      _Outcome.rejected =>
        ko
            ? '계정 선택 후 서버가 거절했습니다. 다시 시도하세요.'
            : 'The server rejected the selected account. Try again.',
      _Outcome.cancelled =>
        ko
            ? '인증을 취소했습니다. 다시 선택하세요.'
            : 'Sign-in cancelled. Choose a button to retry.',
      null when request != null =>
        ko ? '$name 로그인 결과를 선택하세요.' : 'Choose an outcome for $name.',
      null =>
        ko
            ? '아래 버튼으로 모의 로그인을 시작하세요.'
            : 'Choose a button to start a simulated sign-in.',
    };

    // Each action belongs to this request, even if a second tap arrives late.
    void respond(_Outcome outcome) {
      if (request != null && !request.isCompleted) request.complete(outcome);
    }

    Widget button(Social provider) => SocialButton(
      key: ValueKey('demo-${provider.name}'),
      social: provider,
      logo: demoLogoAsset,
      isLoading: request != null && _provider == provider,
      onPressed:
          _signedIn || (request != null && _provider != provider)
              ? null
              : () => _start(provider),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: GallerySpace.x3,
          runSpacing: GallerySpace.x2,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                status,
                style: GalleryTextStyles.body.copyWith(
                  color:
                      _outcome == _Outcome.rejected
                          ? GalleryColors.warning
                          : GalleryColors.ink,
                ),
              ),
            ),
            GalleryTag(
              label:
                  ko
                      ? '시도 $_attempts · 세션 발급 $_sessions'
                      : 'Attempts $_attempts · Sessions $_sessions',
            ),
          ],
        ),
        const SizedBox(height: GallerySpace.x4),
        button(Social.google),
        const SizedBox(height: GallerySpace.x2),
        button(Social.kakao),
        if (request != null || _signedIn) ...[
          const SizedBox(height: GallerySpace.x4),
          Wrap(
            spacing: GallerySpace.x2,
            runSpacing: GallerySpace.x2,
            children: [
              if (request != null) ...[
                FilledButton(
                  key: const ValueKey('demo-success'),
                  onPressed: () => respond(_Outcome.signedIn),
                  child: Text(ko ? '세션 발급' : 'Issue session'),
                ),
                OutlinedButton(
                  key: const ValueKey('demo-reject'),
                  onPressed: () => respond(_Outcome.rejected),
                  child: Text(ko ? '서버 거절' : 'Server rejects'),
                ),
                TextButton(
                  key: const ValueKey('demo-cancel'),
                  onPressed: () => respond(_Outcome.cancelled),
                  child: Text(ko ? '인증 취소' : 'Cancel sign-in'),
                ),
              ] else
                OutlinedButton(
                  key: const ValueKey('demo-reset'),
                  onPressed: () => setState(() => _outcome = null),
                  child: Text(ko ? '모의 로그아웃' : 'End demo session'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
