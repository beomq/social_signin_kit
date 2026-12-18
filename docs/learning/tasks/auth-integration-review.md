# 소셜 로그인 버튼에서 앱 세션까지

2026-12-18 · [검토한 배포본 0.2.1](https://pub.dev/packages/social_signin_kit/versions/0.2.1) · [변경 전 소스](https://github.com/beomq/social_signin_kit/tree/0a59d784ecc01bcc93889ff7366c11ba7d186d02)

**진행 단계** — 처음에는 문서만 검토했고 후속 요청에서 Google·Apple·카카오·네이버와 Firebase·Supabase를 각각 분리했다. PR 검토 후 사용자가 README와 랜딩페이지 개선, 검사 후 머지와 워크트리 정리까지 요청했다. 머지하면 GitHub Pages 배포가 시작된다. pub.dev 게시와 버전 변경은 이번 범위에서 제외했다.

[한국어 연동 가이드](../../AUTH_INTEGRATION.md) · [모듈 설치](../../../packages/README.md) · [인증 서비스 조합 예제](../../../packages/integration_example/lib/sign_in_actions.dart)

## 어디서 막혔나

| 0.2.1에서 확인한 동작 | 이번 변경 | 확인할 결과 |
| --- | --- | --- |
| 첫 버튼의 `startNotionSignIn` 예시가 총 7개 문서에 16번 나왔다. Notion은 워크스페이스 권한 요청이다. | 첫 로그인 예시는 Google로 바꾸고 Notion은 `connectNotionWorkspace`로 분리했다. | 연결 거절 뒤에도 앱 회원이 유지된다. |
| [버튼](../../../lib/src/social_login_button.dart)은 `VoidCallback?`을 호출한다. 진행 상태는 앱이 전달한다. | [모의 로그인](../../../example/lib/sign_in_demo.dart)에서 요청 중 다른 버튼을 막고 서버 거절과 세션 발급을 구분한다. | 교차 탭도 요청 한 건으로 끝난다. 실패 후 재시도할 수 있다. |
| [선택기](../../../landing/chooser.js)는 콜백 이름과 자산 정보만 전달했다. | [체크리스트 생성기](../../../landing/integration.js)가 같은 순서와 콜백에 플랫폼별 설정과 완료 조건을 붙인다. | 복사한 YAML이 Markdown의 설정과 일치하고 JSON v2의 필드 의미는 유지된다. |
| 로고 안내에 기본 번들이 있는 것처럼 적힌 곳이 있었다. 배포본 26개 파일에는 로고와 `docs/`가 없었다. | [자산 안내](../../ASSETS.md)와 [에이전트 프롬프트](../../AGENT_SETUP.md)에서 직접 다운로드와 출처 페이지 경로를 나눴다. | `source-page`의 `null` URL을 내려받거나 미리보기 PNG로 대체하지 않는다. |

[제공자 정의](../../../lib/src/social_login_provider.dart)의 35개 항목은 인증 12개, 권한 부여 8개, 둘 다 14개, 미확인 1개다. [대조 테스트](../../../packages/integration_example/test/chooser_catalog_test.dart)가 모든 항목을 확인한다. Nintendo처럼 용도가 미확인인 경우 버튼 문구만 보고 지원한다고 판단하지 않는다.

## 왜 여섯 패키지로 나눴나

[pub의 의존성 해석](https://dart.dev/tools/pub/dependencies)은 앱이 직접 선언한 패키지와 그 패키지의 의존성까지 포함한다. 한 패키지 안에서 Dart 파일만 쪼개면 UI만 쓰는 앱도 모든 SDK의 설치 조건을 충족해야 한다. 기존 앱은 버튼과 콜백만 계속 사용하고, 새로 연결하는 앱은 필요한 SDK만 설치할 수 있게 했다.

| 확인한 버전 | Flutter 하한 | Dart 하한 |
| --- | --- | --- |
| [social_signin_kit 0.2.1](https://pub.dev/api/packages/social_signin_kit/versions/0.2.1) | 3.29.0 | 3.7.0 |
| [google_sign_in 7.2.0](https://pub.dev/api/packages/google_sign_in/versions/7.2.0) | 3.29.0 | 3.7.0 |
| [sign_in_with_apple 8.2.0](https://pub.dev/api/packages/sign_in_with_apple/versions/8.2.0) | 3.44.0 | 3.12.0 |
| [kakao_flutter_sdk_user 2.1.0](https://pub.dev/api/packages/kakao_flutter_sdk_user/versions/2.1.0) | 3.38.0 | 3.9.0 |
| [flutter_naver_login 2.2.0](https://pub.dev/api/packages/flutter_naver_login/versions/2.2.0) | 3.41.0 | 3.7.2 |
| [firebase_auth 7.2.0](https://pub.dev/api/packages/firebase_auth/versions/7.2.0) | 3.44.0 | 3.12.0 |
| [supabase_flutter 2.18.5](https://pub.dev/api/packages/supabase_flutter/versions/2.18.5) | 3.35.0 | 3.9.0 |

표는 각 버전의 배포 메타데이터다. 앱이 이미 설치한 패키지, 전이 의존성, 네이티브 설정에 따라 실제 설치 조건은 달라질 수 있다.

- **제공자 모듈**은 SDK가 반환한 자격 증명과 취소를 구분한다. 예를 들어 카카오톡에서 취소한 뒤 카카오계정 창을 자동으로 열지 않는다.
- **인증 서비스 모듈**은 Firebase 또는 Supabase에 자격 증명을 전달한다. Supabase에서 브라우저 실행은 세션 발급과 별도다. 카카오·네이버에서 Firebase로 갈 때는 검증과 커스텀 토큰 발급을 담당하는 서버가 필요하다.
- **앱**은 SDK 초기화, 요청 중복 방지, 저장·복원, 회원 연결과 화면 이동을 맡는다. 계정 선택과 세션 발급 사이에서 서버가 거절할 수 있기 때문이다.

## 검증과 남은 판단

| 검증 대상 | 실행한 검사 |
| --- | --- |
| 기존 UI와 예제 | Flutter 3.29.2에서 루트와 예제 `fvm flutter analyze`, `fvm flutter test`, 예제 웹 릴리스 빌드 |
| 여섯 모듈과 조합 예제 | Flutter 3.47.9에서 각 패키지 설치·분석·테스트, Firebase·Supabase Chrome 테스트. Google은 Flutter 3.29.2에서도 별도 점검 |
| 별도 앱에 설치 | pub.dev의 0.2.1과 Git의 여섯 모듈로 Android 디버그 APK, iOS 시뮬레이터 앱과 웹 릴리스 빌드. iOS 26.5와 Chrome에서 35개 제공자와 조합 함수 6개가 표시되는 첫 화면 확인 |
| 선택기 | `node --test landing/test/*.test.mjs` 및 Chrome 320·375·1280px에서 키보드 재정렬, 한영 전환, 선택 해제와 실제 Markdown 다운로드 확인. 구버전 카탈로그와 연동 스크립트 오류에서도 기존 내보내기 확인 |
| 모의 로그인 | 웹 갤러리에서 서버 거절 → 취소 → 성공 → 모의 로그아웃 순서로 실행. 시도 3회와 세션 발급 1회를 확인 |
| README와 설치 설정 | 공개 0.2.1을 설치한 앱에서 예제 2개의 위젯 테스트 통과. 선택기에서 복사한 Git과 로컬 YAML을 각각 별도 앱에서 설치·분석. 검색으로 가린 항목도 미리보기와 내보내기에 유지됨을 확인 |

**모듈 선택과 빌드 조건** — Google만 설치한 Flutter 3.29.2 앱은 `google_sign_in_android` 7.2.1을, 여섯 모듈을 설치한 3.47.9 앱은 7.2.20을 가져왔다. 두 앱은 Flutter 버전과 의존성 구성이 모두 다르다. 앱의 `pubspec.lock`과 플랫폼 빌드 결과를 함께 확인한다. 여섯 모듈을 넣은 Android 빌드에서는 [네이버 플러그인의 Kotlin 경고](../../../packages/social_signin_kit_naver/README.md)가 나왔다.

**늦은 응답 재현** — [네이버 조합 테스트](../../../packages/integration_example/test/sign_in_actions_test.dart)에서 서버 응답을 보류한 뒤 요청 번호를 바꿨다. 기존 예제는 늦게 받은 토큰으로 Firebase를 호출했다. 이제 `isCurrent`가 거짓이면 다음 호출을 생략한다. 이미 시작한 SDK 호출까지 취소되지는 않으므로 계정 전환과 로그인 순서는 앱에서 관리해야 한다.

**직접 확인할 내용** — `example/`에서 `fvm flutter run -d chrome`을 실행하고 **모의 로그인**을 펼친다. Google을 누르고 서버 거절을 고른 뒤 카카오로 재시도한다. 어느 시점에 세션 수가 늘어나는지, 먼저 누른 버튼의 결과가 나중 요청을 덮을 수 있는지 [위젯 테스트](../../../example/test/sign_in_demo_test.dart)와 대조한다.

**장애 확인 순서** — [콜백과 진행 상태](../../STATES.md) → 제공자 콘솔과 앱 식별자 → 복귀 주소와 딥 링크 → 서버 검증과 세션 → 화면 이동 구독자를 확인한다. 새 모듈에서 문제가 생기면 해당 콜백을 기존 앱 함수로 되돌리거나 `null`로 비활성화할 수 있다.

**미확인** — 사용자의 직접 실습과 이해, 실제 계정·실기기에서의 인증 및 계정 전환, 서버별 회원 정책, 로고 사용 허가와 제공자 검수. 테스트의 SDK 응답과 서버는 대역이다. PR 검사와 Pages 배포 결과는 GitHub Actions에서 별도로 확인한다.
