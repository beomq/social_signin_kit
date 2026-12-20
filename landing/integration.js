// Keep setup advice out of the v2 asset manifest. A provider's purpose is
// independent of whether this repository has an SDK adapter for a given app.
window.signInIntegration = function ({ providers, platform, backend, locale, source }) {
  if (!providers.length) return { rows: [], markdown: "", yaml: "" };

  const t = (en, ko) => locale === "ko" ? ko : en;
  const web = platform === "web";
  const ios = platform === "ios";
  const firebase = backend === "firebase";
  const platformName = { android: "Android", ios: "iOS", web: "Web" }[platform];
  const backendName = {
    undecided: t("Undecided", "미정"),
    custom: t("App server", "자체 서버"),
    firebase: "Firebase Auth",
    supabase: "Supabase Auth",
  }[backend];
  const purposes = {
    authentication: t("Sign-in", "로그인"),
    authorization: t("Service connection", "서비스 연결"),
    authenticationAndAuthorization: t("Sign-in or API access", "로그인 또는 API 접근"),
    unverified: t("Unverified", "미확인"),
  };
  const repository = "https://github.com/beomq/social_signin_kit";
  const firebaseDocs = "https://firebase.google.com/docs/auth/flutter/federated-auth";
  const appleDocs = "https://pub.dev/packages/sign_in_with_apple";
  const serverSession = t(
    "Verify the credential on the server and wait for an app session before navigating.",
    "서버에서 인증 결과를 검증하고, 앱 세션이 발급된 뒤에 이동하세요.",
  );
  const firebaseSession = t(
    "Confirm the Firebase user for this attempt. Navigate from just one auth listener or callback.",
    "이번 요청의 Firebase 사용자를 확인하세요. 세션 구독자와 콜백 중 한 곳에서만 이동하세요.",
  );

  function route(provider) {
    const { id, purpose } = provider;
    const reference = provider.capabilities?.sources?.[0] || provider.asset.source;
    const plan = (summary, modules, steps, source = reference) => ({
      summary, modules, steps, source,
    });
    if (purpose === "unverified") {
      return plan(t("Unverified. Keep the action disabled.", "용도를 확인하지 못했습니다. 버튼은 비활성화하세요."), [], [
        t("Check access eligibility and official documentation before wiring a callback.",
          "공식 문서에서 이용 자격과 지원 범위를 확인한 뒤 콜백을 연결하세요."),
      ]);
    }
    if (purpose === "authorization") {
      return plan(t("Connect a service to the current member.", "현재 회원에게 서비스를 연결합니다."), [], [
        id === "notion"
          ? t("Ask for workspace access, check state and exchange the code on the server. Confirm the member and workspace.",
              "워크스페이스 권한을 요청하고, 서버에서 state 대조와 코드 교환을 거치세요. 회원과 워크스페이스도 함께 확인하세요.")
          : t("No adapter guide yet. Check consent scopes and the connection callback with the provider.",
              "전용 가이드는 아직 없습니다. 제공자의 동의 범위와 연결 콜백을 확인하세요."),
        t("Keep the current app session on approval or denial.", "동의하든 거절하든 기존 앱 세션은 유지하세요."),
      ], id === "notion" ? "https://developers.notion.com/guides/authorization/overview" : reference);
    }
    if (!["google", "apple", "kakao", "naver"].includes(id)) {
      return plan(t("No adapter guide for this combination yet.", "이 조합은 연동 가이드가 아직 없습니다."), [], [
        t("Confirm official SDK support, redirect requirements and the app's session owner.",
          "공식 SDK 지원 범위, 복귀 주소와 앱 세션을 관리하는 곳을 확인하세요."),
      ]);
    }
    if (backend === "undecided") {
      const pick = (onWeb, onIos, onAndroid) => web ? onWeb : ios ? onIos : onAndroid;
      const [summary, step] = {
        google: [
          t("Check the Google client setup.", "Google 클라이언트 설정을 확인합니다."),
          pick(
            t("Register the web client and origin. The web button uses renderButton().",
              "웹 클라이언트와 출처를 등록하세요. 웹 버튼은 renderButton()으로 표시합니다."),
            t("Set the iOS client ID and REVERSED_CLIENT_ID URL scheme.",
              "iOS 클라이언트 ID와 REVERSED_CLIENT_ID URL 스킴을 설정하세요."),
            t("Check the Android package, signing SHA and web OAuth client ID.",
              "Android 패키지명, 서명 SHA와 웹 OAuth 클라이언트 ID를 확인하세요."),
          ),
        ],
        apple: [
          t("Check the Apple credential setup.", "Apple 인증 정보 설정을 확인합니다."),
          pick(
            t("Register a Services ID, domain and return URL. Keep the ID token and raw nonce together.",
              "Services ID, 도메인과 반환 URL을 등록하세요. ID 토큰과 원본 nonce는 함께 전달하세요."),
            t("Enable Sign in with Apple for the App ID and Xcode target. Keep the ID token and raw nonce together.",
              "App ID와 Xcode 타깃에서 Sign in with Apple을 켜세요. ID 토큰과 원본 nonce는 함께 전달하세요."),
            t("Register a Services ID, domain and return URL. Keep the ID token and raw nonce together.",
              "Services ID, 도메인과 반환 URL을 등록하세요. ID 토큰과 원본 nonce는 함께 전달하세요."),
          ),
        ],
        kakao: [
          t("Check the Kakao app registration.", "카카오 앱 등록 정보를 확인합니다."),
          pick(
            t("Kakao web sign-in needs its own handler. The mobile adapter does not cover it.",
              "카카오 웹 로그인에는 별도 구현이 필요합니다. 모바일 모듈은 이 경로를 지원하지 않습니다."),
            t("Register the bundle ID and Kakao callback scheme.", "번들 ID와 카카오 복귀 스킴을 등록하세요."),
            t("Register the package, key hash and Kakao callback scheme.", "패키지명, 키 해시와 카카오 복귀 스킴을 등록하세요."),
          ),
        ],
        naver: [
          t("Check the Naver app setup.", "네이버 앱 설정을 확인합니다."),
          pick(
            t("Naver web sign-in needs its own handler. The mobile adapter does not cover it.",
              "네이버 웹 로그인에는 별도 구현이 필요합니다. 모바일 모듈은 이 경로를 지원하지 않습니다."),
            t("Check iOS 15+, the bundle ID and callback scheme.", "iOS 15 이상, 번들 ID와 복귀 스킴을 확인하세요."),
            t("Register the Android app package and configure the Naver SDK.", "Android 패키지명을 등록하고 네이버 SDK를 설정하세요."),
          ),
        ],
      }[id];
      return plan(summary, [], [step]);
    }

    if (backend === "supabase") {
      if (id === "naver") {
        return plan(t("No built-in Naver route in this adapter.", "네이버 전용 Supabase 경로는 제공하지 않습니다."), [], [
          t("Design and verify a server integration before enabling the button.",
            "서버에서 네이버 검증 결과를 앱 세션으로 연결할 경로를 설계하고, 그 뒤에 활성화하세요."),
        ], "https://supabase.com/docs/guides/auth/social-login");
      }
      return plan(t("Open Supabase OAuth and wait for a session.", "Supabase OAuth를 열고 세션을 확인합니다."), ["supabase"], [
        t("Enable the provider and register the Supabase callback in its console.",
          "공급자를 켜고, 해당 개발자 콘솔에 Supabase 콜백 주소를 등록하세요."),
        web ? t("Allow the web return URL and restore the session after redirect.",
                "웹 복귀 주소를 허용하고, 리다이렉트 후 세션을 복원하세요.")
            : t("Allow the app redirectTo URL in Supabase and configure the app deep link.",
                "Supabase에서 앱의 redirectTo 주소를 허용하고, 앱 딥 링크를 설정하세요."),
        t("Subscribe to signedInSessions with onError before launchOAuth(OAuthProvider." + id + ", redirectTo: uri).",
          "onError와 함께 signedInSessions를 먼저 구독한 뒤 launchOAuth(OAuthProvider." + id + ", redirectTo: uri)를 실행하세요."),
        t("Opening the browser proves nothing about login. Reconcile the active session, handle dismissal and cancel the subscription.",
          "브라우저를 연 것만으로는 로그인이 끝나지 않습니다. 실제 앱 세션을 대조하고, 창만 닫은 경우도 처리한 뒤 구독을 해제하세요."),
      ], "https://supabase.com/docs/guides/auth/social-sign-in/auth-" + id);
    }

    if (id === "google" && web) {
      return firebase
        ? plan(t("Use the Firebase web popup.", "Firebase 웹 팝업을 사용합니다."), ["firebase"], [
            t("Enable Google, allow your domain and call signInWithGooglePopup() from the user gesture.",
              "Google 로그인을 켜고 도메인을 허용하세요. 사용자가 누를 때 signInWithGooglePopup()을 실행하세요."),
            firebaseSession,
          ], firebaseDocs)
        : plan(t("Place the Google SDK button outside SocialButtonList.", "Google SDK 버튼을 SocialButtonList 밖에 배치합니다."), [], [
            t("Register the web client and origin. Replace the placeholder with renderButton() and listen to authenticationEvents.",
              "웹 클라이언트와 출처를 등록하세요. 예제 버튼을 renderButton()으로 교체하고 authenticationEvents를 구독하세요."),
            serverSession,
          ], "https://pub.dev/packages/google_sign_in_web");
    }
    if (id === "google") {
      return plan(t("Get a Google ID token.", "Google ID 토큰을 받습니다."), firebase ? [id, "firebase"] : [id], [
        ios ? t("Set the iOS client ID and REVERSED_CLIENT_ID URL scheme.",
                "iOS 클라이언트 ID와 REVERSED_CLIENT_ID URL 스킴을 설정하세요.")
            : t("Check the Android package, signing SHA and web OAuth client ID.",
                "Android 패키지명, 서명 SHA와 웹 OAuth 클라이언트 ID를 확인하세요."),
        t("Await GoogleSignIn.instance.initialize() once. Use GoogleSignInAdapter().signIn() when supportsButton is true.",
          "GoogleSignIn.instance.initialize()를 한 번 완료하세요. supportsButton이 참이면 GoogleSignInAdapter().signIn()을 호출하세요."),
        firebase ? t("Enable Google and call signInWithGoogleIdToken(result.idToken). ",
                     "Google을 활성화하고 signInWithGoogleIdToken(result.idToken)을 호출하세요. ") + firebaseSession
                 : serverSession,
      ], firebase ? firebaseDocs : "https://pub.dev/packages/google_sign_in");
    }
    if (id === "apple") {
      const setup = ios
        ? t("Enable Sign in with Apple for the App ID and Xcode target.", "App ID와 Xcode 타깃에서 Sign in with Apple을 켜세요.")
        : t("Register a Services ID, domain and return URL.", "Services ID, 도메인과 반환 URL을 등록하세요.");
      if (firebase) {
        return plan(t("Let Firebase manage Apple sign-in.", "Firebase에서 Apple 로그인을 처리합니다."), ["firebase"], [
          setup, t("Enable Apple and call signInWithApple() once.", "Apple을 활성화하고 signInWithApple()을 한 번 호출하세요."), firebaseSession,
        ], firebaseDocs);
      }
      return plan(t("Keep the Apple ID token and raw nonce together.", "Apple ID 토큰과 원본 nonce를 함께 전달합니다."), [id], [
        setup, ios ? t("Call AppleSignInAdapter().signIn().", "AppleSignInAdapter().signIn()을 호출하세요.")
                   : t("Configure WebAuthenticationOptions for AppleSignInAdapter().signIn() and test the return handler.",
                       "AppleSignInAdapter().signIn()의 WebAuthenticationOptions와 복귀 처리를 설정하세요."),
        serverSession,
      ], appleDocs);
    }

    const kakao = id === "kakao";
    const docs = kakao ? "https://developers.kakao.com/docs/ko/kakaologin/flutter"
                       : "https://developers.naver.com/docs/login/devguide/devguide.md";
    if (web) {
      return plan(t("Web integration needs a separate handler.", "웹 연동에는 별도 구현이 필요합니다."), [], [
        t("Use the provider's web flow and verify its response on the server. The mobile adapter does not cover this path.",
          "제공자의 웹 인증 경로를 사용하고, 서버에서 응답을 검증하세요. 모바일 모듈은 이 경로를 지원하지 않습니다."),
      ], kakao ? "https://developers.kakao.com/docs/ko/kakaologin/js" : docs);
    }
    const setup = kakao
      ? (ios ? t("Register the bundle ID and Kakao callback scheme.", "번들 ID와 카카오 복귀 스킴을 등록하세요.")
             : t("Register the package, key hash and Kakao callback scheme.", "패키지명, 키 해시와 카카오 복귀 스킴을 등록하세요."))
      : (ios ? t("Check iOS 15+, the bundle ID and callback scheme.", "iOS 15 이상, 번들 ID와 복귀 스킴을 확인하세요.")
             : t("Register the Android app package and configure the Naver SDK.", "Android 패키지명을 등록하고 네이버 SDK를 설정하세요."));
    return plan(firebase ? t("A server must issue a Firebase custom token.", "서버에서 Firebase 커스텀 토큰을 발급해야 합니다.")
                         : t("Verify the access token on your server.", "서버에서 액세스 토큰을 검증합니다."),
      firebase ? [id, "firebase"] : [id], [
        setup,
        kakao ? t("Initialize KakaoSdk once. Use KakaoSignInAdapter().signIn() and stop on cancellation.",
                  "KakaoSdk를 한 번 초기화하세요. KakaoSignInAdapter().signIn()에서 취소하면 종료하세요.")
              : t("Use NaverSignInAdapter().signIn() and check the result.", "NaverSignInAdapter().signIn() 결과를 확인하세요."),
        firebase ? t("Verify the provider on the server. Pass only the server-issued Firebase token to signInWithCustomToken(). ",
                     "서버에서 제공자 인증을 검증하세요. 서버가 발급한 Firebase 토큰만 signInWithCustomToken()에 전달하세요. ") + firebaseSession
                 : serverSession,
      ], docs);
  }

  const rows = providers.map(provider => {
    const { id, name, callback, purpose } = provider;
    if (typeof purpose !== "string" || !Object.hasOwn(purposes, purpose)) {
      return {
        id, name, callback,
        purpose: t("Setup unavailable", "연동 정보 없음"),
        summary: t("Refresh the catalog to check this provider’s purpose.",
                   "카탈로그를 새로 불러와 제공자의 용도를 확인하세요."),
        modules: [],
        steps: [t("Confirm whether this action signs in or connects a service before choosing an SDK.",
                  "로그인과 서비스 연결 중 어떤 작업인지 확인한 뒤 SDK를 선택하세요.")],
        source: provider.asset.source,
      };
    }
    return { id, name, callback, purpose: purposes[purpose], ...route(provider) };
  });
  const lines = [
    "# " + t("Sign-in integration checklist", "로그인 연동 체크리스트"),
    "", platformName + " · " + backendName,
    "", t("Reuse working app handlers. Install only the optional Git or path modules you need.",
          "기존 앱 함수를 우선 사용하세요. 필요한 선택형 모듈만 Git 또는 로컬 경로로 설치하세요."),
    "", "[" + t("Setup and examples", "설치와 예제") + "](" + repository + "/tree/main/packages)",
    " · [" + t("Integration guide", "연동 가이드") + "](" + repository + "/blob/main/docs/AUTH_INTEGRATION.md)",
  ];
  const modules = new Set(rows.flatMap(row => row.modules));
  let yaml = "";
  let installNote = "";
  if (modules.size) {
    // Pin the six modules to one revision tested with the published UI.
    const revision = "6672cda2d187c1ad94ff5a92c61aa3f202a3643c";
    const git = source === "git";
    const dependencies = ["dependencies:", "  social_signin_kit: ^0.3.0"];
    for (const id of modules) {
      const name = "social_signin_kit_" + id;
      dependencies.push("  " + name + ":");
      if (git) {
        dependencies.push("    git:", "      url: " + repository + ".git",
          "      ref: " + revision, "      path: packages/" + name);
      } else {
        dependencies.push("    path: ../social_signin_kit/packages/" + name);
      }
    }
    yaml = dependencies.join("\n");
    installNote = git
      ? t("Add missing entries to pubspec.yaml. The UI comes from pub.dev. Each optional module uses the same Git commit.",
          "pubspec.yaml에 필요한 항목만 추가하세요. 버튼은 pub.dev에서, 선택한 모듈은 같은 Git 커밋에서 가져옵니다.")
      : t("This assumes a social_signin_kit checkout next to the app. Adjust the paths in pubspec.yaml to match your folders.",
          "앱 옆에 social_signin_kit 폴더로 저장소를 받은 예시입니다. pubspec.yaml의 경로를 실제 위치에 맞추세요.");
    lines.push("", "## " + (git ? t("Install from Git", "Git으로 설치") : t("Local checkout", "로컬 모듈 설치")),
      "", installNote, "", "```yaml", yaml, "```", "", t("Run `flutter pub get` (`fvm flutter pub get` in FVM projects) in the app and initialize each SDK once.",
      "앱에서 `flutter pub get`(FVM 프로젝트는 `fvm flutter pub get`)을 실행하고, 사용하는 SDK를 한 번씩 초기화하세요."));
  }
  for (const row of rows) {
    lines.push("", "## " + row.name + " · " + row.purpose, "", "`" + row.callback + "` — " + row.summary);
    if (row.modules.length) {
      lines.push("", row.modules.map(id => "`social_signin_kit_" + id + "`").join(" + "));
    }
    lines.push("", ...row.steps.map(step => "- [ ] " + step),
      "", "[" + t("Provider reference", "공식 자료") + "](" + row.source + ")");
  }
  lines.push("", "## " + t("Before release", "출시 전 확인"), "",
    "- [ ] " + t("Choose sign-in or service access explicitly. Request only required permissions.",
                  "로그인과 서비스 연결을 구분하고, 필요한 권한만 요청하세요."),
    "- [ ] " + t("Guard against a second tap before awaiting. Set isLoading on the active button and disable other sign-in actions.",
                  "첫 비동기 호출 전에 중복 요청을 막으세요. 해당 버튼에 isLoading을 켜고, 다른 로그인 버튼은 비활성화하세요."),
    "- [ ] " + t("Test cancellation, denial, redirect, retry and disposal on target devices. Ignore stale results.",
                  "대상 기기에서 취소, 거절, 복귀, 재시도와 화면 이탈을 확인하세요. 이전 요청의 뒤늦은 결과는 무시하세요."),
    "- [ ] " + t("Keep tokens, codes, secrets and callback URLs out of logs and handoffs.",
                  "토큰, 인가 코드, 비밀키와 전체 콜백 URL은 로그나 전달문에 남기지 마세요."), "");
  return { rows, markdown: lines.join("\n"), yaml, installNote };
};
