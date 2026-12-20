# 버튼을 실제 로그인에 연결하기

[선택기](https://beomq.github.io/social_signin_kit/landing/index.html?lang=ko)에서 받은 `handleGooglePressed` 자리에 무엇을 넣을까?
이미 Google 로그인이 되는 앱이라면 **기존 로그인 함수**를 연결한다. 새로 붙인다면 먼저 **어디에서 우리 앱의 로그인 상태를 확정할지** 정한다.
Google 계정을 골라도 Firebase나 우리 서버가 인증을 거절하면 로그인 화면에 머물러야 한다.

[`social_signin_kit`](https://pub.dev/packages/social_signin_kit)의 `onPressed`는 앱 함수를 호출한다. 비동기 함수가 끝날 때까지 기다리거나 결과를 받아 로딩을 바꾸지 않는다. SDK 호출, 예외 처리, 세션 저장은 앱이 맡는다.

[모듈 고르기](#모듈-고르기) · [기존 앱에 연결](#기존-로그인-화면에-붙이는-순서) · [Google](#google) · [카카오](#카카오) · [Supabase](#supabase) · [Apple](#apple) · [네이버](#네이버) · [Notion](#notion-연결) · [문제 해결](#실패했을-때-확인-순서)

## 모듈 고르기

기존 로그인 함수를 재사용하는 앱은 버튼의 `onPressed`에 해당 함수를 연결하면 된다. 새로 연동한다면 [버튼 선택기](https://beomq.github.io/social_signin_kit/landing/index.html?lang=ko)에서 다음 순서로 설치 설정을 만든다.

1. **버튼 선택**에서 서비스를 검색해 추가하고 미리보기에서 순서를 바꾼다. 검색은 목록만 좁힌다. 내보낼 서비스는 **선택한 항목만**으로 확인한다.
2. **Dart 코드**에서 위젯 코드를 복사한다. 로고 파일은 사용 권한을 확인하고 앱에 직접 등록한다.
3. **[SDK 연동](https://beomq.github.io/social_signin_kit/landing/index.html?lang=ko#integration)**에서 플랫폼과 인증 방식을 고른다. 필요한 모듈이 있으면 Git 커밋 고정과 로컬 경로 중 하나를 선택해 YAML을 복사한다. 기존 `dependencies` 아래에 빠진 항목만 추가한다.

`social-login-integration.md`에는 화면에서 복사한 것과 같은 설정과 서비스별 확인 순서가 들어 있다. 인증 방식이 미정이거나 해당 조합을 지원하는 모듈이 없으면 설치 예시를 생략한다.

| 원하는 경로 | 설치할 모듈 | 앱에서 호출할 함수 |
| --- | --- | --- |
| Android·iOS Google → Firebase | [Google](../packages/social_signin_kit_google/README.md) + [Firebase](../packages/social_signin_kit_firebase/README.md) | `googleWithFirebase` |
| 웹 Google 또는 Firebase가 관리하는 Apple | Firebase | `signInWithGooglePopup` 또는 `signInWithApple` |
| iOS Apple → 앱에서 자격 증명 수신 | [Apple](../packages/social_signin_kit_apple/README.md) + Firebase 또는 Supabase | `appleWithFirebase` 또는 `appleWithSupabase` |
| 모바일 카카오·네이버 → 자체 서버 → Firebase | [카카오](../packages/social_signin_kit_kakao/README.md) 또는 [네이버](../packages/social_signin_kit_naver/README.md) + Firebase | `kakaoWithFirebase` 또는 `naverWithFirebase`에 앱의 서버 요청 함수를 전달 |
| Google·Apple·카카오 → 브라우저 인증 | [Supabase](../packages/social_signin_kit_supabase/README.md) | `launchOAuth` 후 세션 확인 |
| 모바일 Google → Supabase | Google + Supabase | `googleWithSupabase` |

`…WithFirebase`와 `…WithSupabase`는 [조합 예제](../packages/integration_example/lib/sign_in_actions.dart)에 들어 있는 앱 함수다. 필요한 함수만 앱의 인증 서비스로 가져온다. 네이버를 Supabase에 직접 연결하는 경로나 카카오·네이버용 서버는 제공하지 않는다.

**설치 예시** — Flutter 앱 옆에 이 저장소를 `social_signin_kit`이라는 이름으로 받았다면 다음처럼 필요한 모듈만 앱의 `pubspec.yaml`에 넣는다. 버튼 패키지와 여섯 모듈의 설치 조건은 서로 다르다. 버튼 패키지 0.3은 Flutter 3.50 이상이 필요하다. Flutter 3.29~3.47 앱은 `^0.2.2`를 쓴다.

```yaml
dependencies:
  social_signin_kit: ^0.3.0
  social_signin_kit_google:
    path: ../social_signin_kit/packages/social_signin_kit_google
  social_signin_kit_firebase:
    path: ../social_signin_kit/packages/social_signin_kit_firebase
```

모듈은 pub.dev에 게시하지 않았다. [Git 고정 설치와 전체 버튼 예제](../packages/README.md)도 참고한다. 앱에서 `flutter pub get`을 실행하고 각 모듈의 공개 파일만 가져온다.

**앱의 빌드 설정도 확인한다.** 여섯 모듈을 함께 설치한 Flutter 3.47.9 앱은 Android `minSdk 24`·`compileSdk 36`, iOS 배포 대상 15.0에서 빌드했다. 선택한 모듈과 `pubspec.lock`에 확정된 플러그인 버전에 따라 필요한 조건이 달라진다. 예를 들어 Google만 설치한 Flutter 3.29.2 앱과 여섯 모듈을 쓴 앱은 서로 다른 버전의 Android용 Google 플러그인을 가져왔다.

다음은 모바일 앱에서 Firebase와 Google을 초기화한 뒤 호출할 함수다.

```dart
import 'package:social_signin_kit_google/social_signin_kit_google.dart';
import 'package:social_signin_kit_firebase/social_signin_kit_firebase.dart';

Future<UserCredential?> googleWithFirebase(
  FirebaseSignInAdapter firebase, {
  required bool Function() isCurrent,
}) async {
  final result = await GoogleSignInAdapter().signIn();
  if (result == null || !isCurrent()) return null;
  return firebase.signInWithGoogleIdToken(result.idToken);
}
```

앱에서 버튼을 누를 때 요청 번호를 저장하고 `isCurrent: () => mounted && attempt == activeAttempt`를 넘긴다. 여기서 `attempt`는 이번 요청 번호이고 `activeAttempt`는 로그인 화면이나 인증 서비스가 관리하는 최신 번호다. 취소·로그아웃·계정 전환 때도 최신 번호를 바꾼다. 조합 예제는 제공자 응답을 받은 직후와 카카오·네이버용 서버가 커스텀 토큰을 돌려준 직후에 이 조건을 확인한다. 더 이상 유효하지 않은 요청은 다음 단계를 실행하지 않고 `null`을 반환한다.

이미 호출한 Firebase·Supabase 로그인은 이 검사로 취소할 수 없다. 인증 서비스에서 세션을 바꾸는 작업을 한 번에 하나씩 실행하고, 완료 후에도 현재 계정과 요청을 확인한 뒤 이동한다.

모바일 제공자 모듈은 SDK에서 취소 또는 로그아웃을 명시하면 `null`을 반환한다. 네이버 iOS와 Apple 웹처럼 창 닫기가 오류로 전달될 수도 있다. 오류 메시지 문자열로 취소를 추측하지 않는다. Firebase와 Supabase의 예외는 앱에서 처리한다. 토큰과 개인정보는 화면, 오류 보고서, 로그에 남기지 않는다.

## 무엇을 연결하려는가

| 사용자 행동 | 콜백이 시작할 작업 | 화면이 바뀌어도 되는 시점 |
| --- | --- | --- |
| 로그아웃 상태에서 Google로 로그인 | 앱이 쓰는 인증 서비스로 로그인 | 현재 요청의 앱 세션이 확인되면 홈으로 이동 |
| 로그인한 회원이 Google 로그인 수단 추가 | 현재 회원에 새 인증 수단 연결 | 기존 회원 ID가 유지되고 새 수단이 등록되면 설정 갱신 |
| 로그인한 회원이 Notion 페이지 공유 | 워크스페이스 접근 권한 요청 | 선택한 워크스페이스가 현재 회원에 연결되면 연결 상태만 갱신 |

같은 Google 버튼이라도 두 번째 작업에서 다시 로그인하면 계정이 바뀔 수 있다. Firebase에서는 현재 사용자의 [`linkWithCredential`](https://firebase.google.com/docs/auth/flutter/account-linking)을 검토한다.
이미 다른 회원에게 연결된 인증 수단은 자동으로 합치지 않는다.

## 기존 로그인 화면에 붙이는 순서

1. **기존 흐름을 찾는다.** 현재 로그인 버튼의 처리 함수, 진행 상태, 로그인 후 이동을 담당하는 곳을 찾는다. 이미 동작하면 버튼만 교체하고 SDK를 한 번 더 호출하지 않는다.
2. **선택기 결과를 연결한다.** `social`은 표시할 제공자다. `logo` 경로는 앱의 `pubspec.yaml`에 등록한다. `onPressed`에는 내보낸 이름 대신 앱 함수를 전달한다. 준비되지 않은 동작은 `null`로 둔다. [API](API.md) · [로고 준비](LANDING_ASSETS.md)
3. **첫 비동기 호출 전에 요청을 기록한다.** 로그인 화면에서 한 번에 한 건만 허용한다면, 이미 진행 중인 요청이 있을 때는 바로 반환한다. 버튼이 다시 그려지기 전에 두 번째 입력이 들어올 수 있다.
4. **앱이 결과를 처리한다.** 취소와 실패를 구분하고, 앱 세션이 확정되면 콜백과 세션 구독자 중 한 곳에서만 화면을 전환한다. 비동기 작업 후에는 [화면이 여전히 유효한지](https://api.flutter.dev/flutter/widgets/BuildContext/mounted.html)와 현재 요청이 맞는지 모두 확인한다.

예를 들어 Google과 카카오 중 하나로 로그인하는 화면이라면 다음처럼 동작시킬 수 있다. [`isLoading`은 각 버튼에만 적용된다.](STATES.md)

| 상황 | Google 버튼 | 카카오 버튼 | 앱이 할 일 |
| --- | --- | --- | --- |
| 대기 | 활성 | 활성 | 준비된 수단만 표시 |
| Google 인증 또는 세션 확인 중 | `isLoading: true` | `onPressed: null` | 연타·교차 탭을 무시하고 첫 요청 유지 |
| 사용자가 취소 | 다시 활성 | 다시 활성 | 현재 화면 유지, 자동 재시도 없음 |
| 세션 발급 실패 | 다시 활성 | 다시 활성 | 오류와 재시도 방법 표시 |
| 앱 세션 확인 | 입력 차단 | 입력 차단 | 홈으로 한 번만 이동 |

브라우저가 열린 직후에는 결과를 기다린다. 리다이렉트로 앱이 다시 시작되면 인증 서비스의 복귀 처리와 세션 복원부터 확인한다. 브라우저만 닫혀 결과가 오지 않으면 세션을 다시 조회한 뒤 사용자가 취소하거나 재시도할 수 있게 한다. 이전 요청의 늦은 응답이 새 요청의 로딩을 해제하지 않도록 한다.

## Google

**Android·iOS에서 Firebase Auth를 쓰는 경우**

1. [Firebase 초기화](https://firebase.google.com/docs/auth/flutter/start)를 마치고 Firebase 콘솔에서 Google 로그인을 켠다. [Android](https://pub.dev/packages/google_sign_in_android)는 패키지명, 빌드별 서명 SHA, 웹 OAuth 클라이언트를 확인한다. [iOS](https://pub.dev/packages/google_sign_in_ios)는 클라이언트 ID와 `REVERSED_CLIENT_ID`에 해당하는 URL 스킴을 확인한다.
2. [`google_sign_in` 7.x](https://pub.dev/packages/google_sign_in)는 앱에서 [`GoogleSignIn.instance.initialize()`](https://pub.dev/documentation/google_sign_in/latest/google_sign_in/GoogleSignIn/initialize.html)를 한 번 호출하고 완료를 기다린다. 버튼을 누를 때마다 초기화하지 않는다.
3. Google 모듈의 `supportsButton`을 확인하고 `handleGooglePressed`에서 위의 `googleWithFirebase`를 호출한다. 이 경로는 내부에서 SDK의 `authenticate()`로 계정을 선택하고 ID 토큰을 Firebase의 [`signInWithCredential`](https://firebase.google.com/docs/auth/flutter/federated-auth)에 전달한다. 같은 콜백에서 SDK를 다시 호출하지 않는다.
4. [`authStateChanges()`](https://firebase.google.com/docs/auth/flutter/start)를 이미 구독한다면 그곳에서 화면을 전환한다. 구독 직후에도 현재 상태가 전달되므로 첫 이벤트만으로 이번 시도의 성공을 판단하지 않는다.

**자체 서버를 쓰는 경우**에는 서버가 [Google ID 토큰의 서명, 대상, 발급자, 만료](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token)를 검증하고 `sub`로 사용자를 식별한 뒤 앱 세션을 발급한다. Firebase로 로그인한 뒤 별도 API 서버에 인증하는 구조라면 서버가 검증할 대상은 [Firebase ID 토큰](https://firebase.google.com/docs/auth/admin/verify-id-tokens)이다.

**웹에서는 사용 중인 SDK를 먼저 확인한다.**

- [`google_sign_in_web`](https://pub.dev/packages/google_sign_in_web) 경로는 SDK의 `renderButton()`과 `authenticationEvents`를 사용한다. `SocialButton`에서 `authenticate()`를 호출하면 실패한다. 이때 SDK 버튼은 `SocialButtonList` 바깥의 일반 Flutter 레이아웃에 배치한다. `SocialButton.custom`은 로고만 교체한다.
- [Firebase Auth 웹](https://firebase.google.com/docs/auth/flutter/federated-auth)은 `GoogleAuthProvider`와 `signInWithPopup` 또는 `signInWithRedirect` 경로를 제공한다. 이 경로와 앞의 SDK 버튼을 동시에 실행하지 않는다. 버튼 외형은 [Google 지침](https://developers.google.com/identity/branding-guidelines)을 따로 확인한다.

## 카카오

**카카오톡을 열어 로그인하는 모바일 앱**

1. [카카오 플랫폼 키](https://developers.kakao.com/docs/ko/app-setting/app)에 Android 패키지명·키 해시와 iOS 번들 ID를 등록한다. 카카오 로그인을 켜고 동의항목을 정한다. [Flutter 설정](https://developers.kakao.com/docs/ko/flutter/getting-started)에 따라 `await KakaoSdk.init(nativeAppKey: nativeAppKey)`을 한 번 완료하고 `kakao{네이티브 앱 키}://oauth` 복귀 경로를 설정한다. 중괄호 부분은 실제 키로 치환한다.
2. `KakaoSignInAdapter().signIn()`은 [카카오 로그인 Flutter 가이드](https://developers.kakao.com/docs/ko/kakaologin/flutter)에 따라 카카오톡 설치 여부를 확인한다. 설치되어 있으면 `loginWithKakaoTalk()`, 미설치면 `loginWithKakaoAccount()`를 사용한다. 취소하면 다른 창을 자동으로 열지 않는다. 별도 카카오계정 버튼에서는 `signIn(useAccount: true)`를 호출할 수 있다.
3. 자체 서버는 [액세스 토큰의 발급 앱과 회원번호](https://developers.kakao.com/docs/ko/kakaologin/rest-api)를 확인하거나, OpenID Connect를 켰다면 [ID 토큰 검증 절차](https://developers.kakao.com/docs/ko/kakaologin/utilize)를 따른다. 이후 우리 서비스 회원을 확인하고 세션을 발급한다.
4. Firebase가 세션을 관리한다면 한 가지 방법은 서버에서 카카오 인증 결과를 검증하고 [Firebase 커스텀 토큰을 발급](https://firebase.google.com/docs/auth/admin/create-custom-tokens)하는 것이다. 앱은 **서버에서 받은 Firebase 커스텀 토큰**을 [`signInWithCustomToken`](https://firebase.google.com/docs/auth/flutter/custom-auth)에 전달한다. 카카오 액세스 토큰을 그대로 넣으면 안 된다.

## Supabase

Supabase Auth의 브라우저 방식으로 Google이나 카카오를 연결한다면 해당 제공자의 네이티브 SDK를 따로 호출할 필요가 없다. 복귀 주소가 두 개라는 점이 중요하다.

| 구간 | 등록 위치와 확인할 값 |
| --- | --- |
| Google·카카오 → Supabase | [Google](https://supabase.com/docs/guides/auth/social-sign-in/auth-google) 또는 [카카오](https://supabase.com/docs/guides/auth/social-sign-in/auth-kakao) 개발자 콘솔에 Supabase가 표시한 콜백 URL을 등록한다. 제공자 설정은 Supabase에서 켠다. |
| Supabase → 앱 | [Supabase의 허용 URL과 앱의 딥 링크 설정](https://supabase.com/docs/guides/auth/native-mobile-deep-linking)을 `redirectTo`에 사용할 주소와 맞춘다. |

[`signInWithOAuth`](https://pub.dev/documentation/supabase_flutter/latest/supabase_flutter/GoTrueClientSignInProvider/signInWithOAuth.html)의 반환값은 인증 화면 실행 여부를 알려 준다. [`onAuthStateChange`](https://supabase.com/docs/reference/dart/auth-onauthstatechange)에서 로그인 이벤트와 유효한 세션을 확인하고 스트림 오류와 구독 해제도 처리한다.

`SupabaseSignInAdapter.signedInSessions`는 클라이언트 전체의 `signedIn` 이벤트 중 세션이 있는 경우만 전달한다. `launchOAuth` 전에 구독하고 `onError`를 지정한다. 다른 요청의 이벤트나 중복 전달 가능성이 있으므로 현재 계정과 진행 중인 작업을 대조한다. 리다이렉트 후 앱이 재시작되면 기존 세션 복원 경로도 확인한다.

[네이티브 토큰 교환](https://supabase.com/docs/reference/dart/auth-signinwithidtoken)에서는 Google의 ID 토큰과 같은 요청에서 받은 액세스 토큰이 필요하다. Apple은 ID 토큰과 해시 전 원본 nonce를 넘긴다. [Apple OAuth](https://supabase.com/docs/guides/auth/social-sign-in/auth-apple)를 쓴다면 서버에서 사용하는 클라이언트 시크릿의 만료와 갱신 일정도 관리한다.

## Apple

1. iOS에서는 [App ID와 Xcode의 Sign in with Apple 기능](https://developer.apple.com/help/account/capabilities/about-sign-in-with-apple/)을 확인한다. [웹 인증](https://developer.apple.com/help/account/capabilities/configure-sign-in-with-apple-for-the-web/)은 Services ID, 도메인, 반환 URL도 맞춘다.
2. Firebase가 로그인을 관리한다면 Apple을 활성화한 뒤 `handleApplePressed`에서 `FirebaseSignInAdapter().signInWithApple()`을 호출한다. [Firebase의 Apple 절](https://firebase.google.com/docs/auth/flutter/federated-auth)에 따라 Android·iOS에서는 `signInWithProvider`, 웹에서는 `signInWithPopup`을 사용한다.
3. 앱이 Apple 자격 증명을 직접 받아 Firebase에 넘기는 별도 경로라면 [요청마다 새로 만드는 난수인 nonce의 검증 절차](https://firebase.google.com/docs/auth/ios/apple)를 확인한다. 두 방식을 한 번에 실행하지 않는다.
4. [Apple 모듈](../packages/social_signin_kit_apple/README.md)은 요청마다 새 state와 nonce를 만든다. Android·웹은 `WebAuthenticationOptions`에 Services ID와 HTTPS 반환 주소를 지정해야 한다. Android는 서버에서 앱으로 돌아오는 처리, 웹은 Apple JS SDK 로딩까지 확인한다.

## 네이버

1. [네이버 개발 가이드](https://developers.naver.com/docs/login/devguide/devguide.md)에서 서비스 환경, 제공 정보와 검수 조건을 확인한다. 네이버 네이티브 SDK와 이를 감싸는 Flutter 플러그인의 지원 범위를 따로 확인한다.
2. [`flutter_naver_login` 2.2.0](https://pub.dev/packages/flutter_naver_login/versions/2.2.0)은 플러그인을 등록할 때 Android 매니페스트와 iOS `Info.plist`에서 설정을 읽는다. [필수 키와 Kotlin 빌드 경고](../packages/social_signin_kit_naver/README.md)를 확인한다. iOS 15 이상에서 `NidUrlScheme`과 앱·개발자 콘솔의 복귀 스킴을 일치시킨다.
3. `handleNaverPressed`에서 `NaverSignInAdapter().signIn()`을 호출한다. 플러그인의 `loggedIn`은 네이버 측 결과다. 서버가 네이버에서 확인한 이용자 식별자로 앱 회원을 찾고 세션을 발급하는 단계까지 점검한다. 사용자가 이메일 제공에 동의하지 않은 경우도 확인한다.

## Notion 연결

`handleNotionPressed`는 이미 로그인한 회원의 설정 화면에 두는 편이 자연스럽다. [Notion OAuth 문서](https://developers.notion.com/guides/authorization/overview)에 따라 페이지 선택과 권한 동의를 받고, 서버가 요청할 때 저장한 `state`와 돌아온 값을 대조한 뒤 임시 코드를 교환한다. 연결 대상 회원과 워크스페이스를 확인한 다음 **Notion 연결됨**으로 표시한다. 거절하면 기존 앱 세션과 연결 상태를 유지한다.

## 실패했을 때 확인 순서

| 증상 | 먼저 볼 곳 |
| --- | --- |
| 아무 반응이 없음 | `onPressed`가 `null`인지, `isLoading`이 남았는지, 실제 함수에 진입하는지 확인한다. |
| Google에서 계정 선택 직후 매번 취소됨 | [Android 플러그인 문제 해결](https://pub.dev/packages/google_sign_in_android) 순서로 서명 SHA, 패키지명, `serverClientId`를 확인한다. 일부 설정 오류도 취소로 보고된다. |
| 인증 창에서 앱으로 돌아오지 않음 | 제공자에 등록한 반환 주소 → 인증 서비스의 허용 주소 → 기기에서 링크를 받는 앱 설정 순으로 확인한다. |
| 앱에 돌아왔는데 계속 로딩 | 복귀 이벤트 수신 → 서버 검증·세션 발급 → 현재 요청의 종료 처리 → 화면 갱신 순으로 확인한다. |
| 화면이 두 번 이동함 | 콜백과 세션 구독자가 모두 이동시키는지, 구독이 중복됐는지 확인한다. |

직접 OAuth를 구성하는 네이티브 공개 클라이언트는 [외부 브라우저와 PKCE](https://www.rfc-editor.org/rfc/rfc8252.html)를 사용한다. 요청과 복귀를 안전하게 연결하는 [OAuth 보안 지침](https://www.rfc-editor.org/rfc/rfc9700.html)을 따른다. 서버 전용 비밀키는 서버에 둔다. [로그](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)와 에이전트 전달문에는 토큰·인가 코드·전체 콜백 URL을 넣지 않는다.

## 실제 앱에서 확인할 항목

- [ ] Google을 누른 직후 카카오를 눌러도 인증 요청은 한 건이다. 취소하면 두 버튼이 다시 동작한다.
- [ ] 제공자 인증은 성공했지만 앱 세션 발급이 실패하면 홈으로 이동하지 않는다. 재시도 성공 시 한 번만 이동한다.
- [ ] 외부 인증 도중 화면을 닫거나 다른 계정으로 전환해도 이전 요청이 새 화면의 상태를 덮지 않는다.
- [ ] 새 로그인과 기존 회원의 로그인 수단 추가를 각각 확인한다. Notion 연결·거절 전후에는 앱 회원 ID가 같다.
- [ ] [예제 갤러리](../example/lib/main.dart)에서 **모의 로그인**을 펼친다. Google → 서버 거절 → 카카오 → 세션 발급 순서로 누르면 시도 2회, 세션 발급 1회가 된다. 이 예제는 외부 인증을 호출하지 않는다.
- [ ] 앱의 실제 대상 기기와 웹에서 성공·취소·복귀를 각각 확인한다. 제공자 계정, 서버가 확인한 회원과 앱 세션이 맞는지 대조한다.
