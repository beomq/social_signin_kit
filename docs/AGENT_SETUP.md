# 에이전트 통합 프롬프트

다음 프롬프트는 pub.dev에 게시된 패키지를 Flutter 앱에 연결할 때 사용합니다.
개발 중에는 고정한 Git ref나 로컬 clone 경로를 대신 쓸 수 있습니다. 로컬
clone은 앱의 형제 디렉터리에 둘 필요가 없습니다.

앱에 로그인 함수가 있으면 그 함수를 먼저 확인합니다. 처음 붙이는 경우
[선택기에서 받은 연동 체크리스트](https://beomq.github.io/social_signin_kit/landing/index.html?lang=ko#integration)와
[선택형 모듈](../packages/README.md)을 함께 참고합니다. 체크리스트는 별도 Markdown입니다.
키, 토큰, 인가 코드나 전체 복귀 URL을 전달문에 붙이지 마세요.

35개 제공자 가운데 사용할 항목과 순서·배치·모양을 먼저 정하려면 정식
`landing/index.html` 선택기를 사용하세요. `?lang=en`과 `?lang=ko`로 언어를
바꿔도 선택 상태와 배치 설정은 유지됩니다. 선택기가 내보내는 텍스트에는 아래
공통 규칙과 함께 선택한 로고의 취득 경로(`logo.downloadMethod`), 출처, SHA-256,
라이선스, 공식/서드파티 구분, 앱 저장 경로, `pubspec` 항목, Dart 코드가
포함됩니다. 매니페스트 schema 2는 로고마다 취득 경로가 둘 중 하나입니다.

- `direct`: `logo.downloadUrl`이 실제 파일 URL이고 `downloadSha256`이 그
  바이트와 일치해야 합니다. 에이전트는 이 URL을 내려받아 해시를 비교합니다.
- `source-page`: `logo.downloadUrl`과 `logo.catalogDownload`가 `null`입니다.
  받을 파일 URL이 없으므로 `null`을 내려받으려 하지 말고, `logo.sourcePage`를
  열어 공식 로고 팩을 직접 구합니다. 기록된 아카이브·멤버 해시는 검증 기준입니다.
  팩이 다시 묶여 아카이브 SHA-256이 달라졌더라도 선택한 멤버의
  `archive.memberSha256`이 일치하면 아카이브 해시 차이를 보고하고 검증된 멤버만
  씁니다. 팩이나 멤버가 없거나 멤버 해시까지 다르면 복사하지 말고 사용을
  중단한 뒤 앱이 승인한 로고 파일을 요청합니다.

어느 경로에서도 `previewUrl`(미리보기 PNG)을 대체 다운로드로 쓰지 않습니다.
JSON 매니페스트는 원본 형식을 그대로 기록하고, 필요한 경우 선택적
`archiveMember`·`archiveSha256`과
`rasterization { color?, width, height, preserveColors? }`도 보존합니다.
또한 `conditions`에서 식별 사용, 변형, 재배포 근거를 별도로 내보냅니다.
`official`은 파일 출처만 뜻하며 제공자 승인이나 재배포 허가를 뜻하지 않습니다.

선택기 전달문은 원본이 SVG이거나 아카이브 안에 있어도 다운로드가 PNG라고
가정하지 않습니다. 에이전트는 명시적 `rasterization`이 있는 SVG만 개발
환경의 기존 도구로 지정된 캔버스 PNG로 변환합니다. 직접 받은 PNG와 ZIP에서
추출한 PNG는 원본 바이트·크기·투명도·패딩을 그대로 보존하고 다시
리사이즈하거나 128px 캔버스에 재배치하지 않습니다. 기본값으로
`flutter_svg` 같은 런타임 의존성을 설치하지 않습니다.

```text
Integrate the Flutter package `social_signin_kit` from pub.dev into the
current app.

Package page:
https://pub.dev/packages/social_signin_kit

Requirements:
1. Read the app's project instructions, pubspec, authentication entry points,
   asset conventions, and related tests before editing.
   Identify the existing handler and who confirms the app session. Report
   missing setup and any unsupported platform before choosing an SDK.
   Distinguish sign-in, account linking and service authorization.
2. Reuse a valid existing dependency, or add this pub.dev dependency without
   changing Flutter or Dart SDK constraints:

   dependencies:
     social_signin_kit: ^0.3.0

   Version 0.3 needs Flutter 3.50 or later. If the app targets Flutter 3.29 to
   3.47, use `social_signin_kit: ^0.2.2` instead.

   For development against unreleased changes, use a pinned Git dependency
   instead, with `ref` set to a verified commit SHA or release tag:

   dependencies:
     social_signin_kit:
       git:
         url: https://github.com/beomq/social_signin_kit.git
         ref: <commit-sha-or-tag>

   Or use a local clone:

   dependencies:
     social_signin_kit:
       path: /absolute/path/to/social_signin_kit

   Substitute the actual local clone path; a sibling directory is not required.
   Run `flutter pub get` in the app directory, or `fvm flutter pub get` when the
   app pins Flutter with FVM.

3. Use the app's Flutter toolchain: `fvm flutter` and `fvm dart` when the app
   has `.fvmrc`, otherwise `flutter` and `dart`. Don't invent package versions
   or use an unverified Git URL.
4. Import:

   import 'package:social_signin_kit/social_signin_kit.dart';

5. Use the current API:

   SocialButton(
     social: Social.notion,
     logo: 'assets/brand/notion.png',
     isLoading: isConnecting,
     onPressed: connectNotionWorkspace,
   )

   `social`, `logo`, and `onPressed` are required. `onPressed: null` disables the button.
   The package doesn't own loading state and doesn't report authentication
   success.
6. The default `SocialButton` constructor requires `logo` as a String asset path
   in the consuming app. `SocialButton.custom` instead requires an app-owned
   `Widget logo` (for example, an app-provided SVG renderer); the chooser's
   generated asset steps and PNG paths apply to the String constructor:

   SocialButton(
     social: Social.google,
     logo: 'assets/brand/google.png',
     onPressed: startGoogleSignIn,
   )

   No brand logos are bundled. If a generated handoff is provided, follow each
   logo's `downloadMethod`: `direct` means download `downloadUrl` and match
   `downloadSha256`; `source-page` has a null URL, so get the pack from
   `sourcePage` and verify the selected archive member's SHA-256. Never fetch
   null or substitute `previewUrl`. If the pack or member is missing or the
   member hash differs, stop and request an app-approved asset. Register the
   app-owned image in the consuming app's pubspec. Appearance changes never replace or recolor it. Wide marks
   can supply logoAspectRatio; circle slots remain square.
7. Available shapes are:

   SocialButtonShape.rounded
   SocialButtonShape.pill
   SocialButtonShape.circle

   The standalone default is `rounded`. The default size is 48. `size` is the
   minimum labelled-button height and the circle diameter. Values below 48 keep
   a 48 logical pixel touch target. Labelled buttons can grow with text scaling.
8. Use lists for repeated buttons:

   SocialButtonList.vertical(
     spacing: 12,
     items: [
       SocialButton(
         social: Social.google,
         logo: 'assets/brand/google.png',
         onPressed: startGoogleSignIn,
       ),
       SocialButton(
         social: Social.apple,
         logo: 'assets/brand/apple.png',
         onPressed: startAppleSignIn,
       ),
     ],
   )

   Vertical lists default to `rounded` and give items equal width. Horizontal
   lists default to `circle` and wrap onto another line. Both accept `shape`,
   `size`, `locale`, and `spacing`. Spacing defaults to 8. An explicitly
   circular item stays square in a vertical list.
9. Resolve shared values in this order:

   per-button value > list value > package default

10. Let the widget read the app locale unless this screen needs an explicit
    `locale`. Korean uses the Korean package label. Other locales fall back to
    English. Pass `label` when the app owns the wording or translation. Use
    `semanticLabel` only when the accessibility name must differ from the
    visible label.
11. Don't add `easy_localization` to this package. If the app already uses it,
    keep locale setup in the app:

    MaterialApp(
      locale: context.locale,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      home: SocialButton(
        social: Social.notion,
        logo: 'assets/brand/notion.png',
        label: 'connections.connect_notion'.tr(),
        onPressed: connectNotionWorkspace,
      ),
    )

12. Keep redirect handling, session policy, loading, duplicate-request
    prevention and errors in the consuming app. Reuse existing handlers.
    For new flows, check the separate Markdown checklist and install only
    approved optional modules by Git revision or path. The core package
    renders UI and invokes `onPressed`. Never request secrets in the handoff.
    Test cancellation and server rejection, then verify the session before
    navigating. Opening an OAuth browser alone does not confirm a session.
13. Treat provider colors, rounded or pill geometry, circle buttons, and
    interactive state styles as unofficial package choices. Use a provider's
    official complete button, SDK, generator, or QR surface when required.
14. Add or update focused app tests for the rendered provider, shape, locale,
    callback, disabled state, list layout, and asset path as relevant. Don't use
    fixed sleeps.
15. Run focused tests and `flutter analyze` (through FVM when the app uses it).
    Run the affected build when the
    app provides one. Report commands and exit codes without claiming that
    provider login works unless the real authentication flow was exercised.
16. Keep changes inside the consuming app's approved scope. Don't modify,
    publish, commit, or deploy the `social_signin_kit` package.

Before finishing, report:
- files changed
- provider, shape, size, and list layout used
- the app-owned logo asset path used for each provider
- tests, analysis, and build commands with exit codes
- authentication behavior actually exercised
- app session confirmation point and missing provider or redirect setup
- remaining asset-license, provider approval, app-review, and device checks
```

## 빠른 수동 확인

1. 좁은 화면과 넓은 화면에서 실제 로그인 화면을 엽니다.
2. 세로 목록은 같은 너비인지, 가로 목록은 공간이 부족할 때 줄바꿈되는지
   확인합니다.
3. `rounded`, `pill`, `circle` 중 사용한 모양과 크기를 확인합니다.
4. 한국어와 영어에서 기본 레이블을 확인합니다.
5. 활성 버튼의 콜백이 한 번 실행되는지 확인합니다.
6. `isLoading: true`에서 진행 표시가 보이고 입력이 차단되는지 확인합니다.
7. 키보드 focus, 화면 읽기 이름, 원형 버튼 tooltip을 확인합니다.
8. 실제 인증 결과가 앱 인증 계층에서 오는지 확인합니다.

자동 테스트 통과, 사용자의 화면 확인, 제공자 승인, 운영 배포는 서로 다른
검증입니다.
