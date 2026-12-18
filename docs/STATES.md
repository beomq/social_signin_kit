# 상태와 접근성

버튼은 Flutter의 버튼 상태에 따라 활성, hover, focus, pressed, disabled
스타일을 표시합니다. 이 스타일은 사용성과 일관성을 위한 패키지 선택이며
제공자 공식 인증이나 브랜드 규격을 뜻하지 않습니다.

## 상태

| 상태 | 동작 |
| --- | --- |
| 활성 | 제공자 프리셋의 배경, 전경, 테두리를 사용 |
| hover | 팔레트 명도에 맞춘 8% overlay 표시 |
| focus | 팔레트 명도에 맞춘 12% overlay와 전경색 테두리 표시 |
| pressed | 누르는 동안 팔레트 명도에 맞춘 12% overlay 표시 |
| disabled | 로고를 포함한 버튼 전체에 50% 불투명도 적용, 콜백 호출 안 함 |

제공자 메타데이터에 공식 색상 출처가 있더라도 hover, focus, pressed,
disabled 조합까지 공식 승인을 받았다는 뜻은 아닙니다. 자세한 출처는
[제공자 자산 가이드](PROVIDER_GUIDE.md)를 확인하세요.

## 비활성 표시

기본 팔레트를 바꾸지 않고 로고·문구·배경·테두리를 하나로 합성한 뒤 전체를
50% 불투명도로 표시합니다. 원래 배경과 일치하는 불투명 로고는 비활성에서도
경계가 생기지 않습니다. 애초에 다른 배경색을 가진 이미지를 자동 보정하지는
않습니다. 비활성 상태의 최종 대비는 앱 배경에 따라 달라집니다.
이 표현은 패키지 선택이며 제공자의 공식 disabled 상태 규격이 아닙니다.

LINE·Naver·VK는 활성 문구 대비 4.5:1 이상을 위해 `#111111` 글자를 사용합니다.
원래 배경·로고를 유지하되 공식 버튼의 흰색 문구와는 다릅니다.

## 비활성

`onPressed`에 `null`을 전달하면 버튼이 비활성화됩니다.

```dart
SocialButton(
  social: Social.google,
  logo: 'assets/brand/google.png',
  onPressed: canStartSignIn ? startGoogleSignIn : null,
)
```

별도의 `enabled` 인자는 필요하지 않습니다. 상태의 단일 기준을
`onPressed`로 두면 화면 표시와 실제 입력 차단이 어긋나지 않습니다.

## 로딩

0.2.0의 `isLoading: true`는 버튼의 로고와 문구 대신 진행 표시를
보여주고 입력을 차단합니다. 버튼 크기와 숨겨진 로고의 상태는 유지하며,
접근성 값으로 한국어 `로딩 중` 또는 영어 `Loading`을 알립니다.
요청 실행·완료·실패는 앱이 관리하고 `isLoading` 값을 전달합니다.
로딩 직전에 버튼에 키보드 포커스가 있었고 이후 사용자가 다른 곳으로
옮기지 않았다면, 다시 활성화될 때 같은 버튼으로 포커스가 돌아옵니다.
0.1.2에는 이 옵션이 없으므로 의존성을 0.2.0 이상으로 갱신하세요.

```dart
SocialButton(
  social: Social.notion,
  logo: 'assets/brand/notion.png',
  isLoading: isConnecting,
  onPressed: connectNotionWorkspace,
)
```

앱은 다음을 함께 관리해야 합니다.

- 요청 시작부터 완료 또는 실패까지의 로딩 상태
- 요청 중 `isLoading: true` 전달
- 오류 메시지와 재시도
- 화면 이탈 뒤 상태 정리
- 같은 요청의 중복 실행 방지

[예제의 모의 로그인](../example/lib/sign_in_demo.dart)에서 Google을 누른 뒤
서버 거절을 선택하면 두 버튼이 다시 활성화됩니다. 카카오로 재시도하고
세션 발급을 누르면 시도 2회와 세션 1회가 표시됩니다.
[실제 연동 가이드](AUTH_INTEGRATION.md)에서 SDK 취소와 서버 오류를 구분하는 방법을 확인하세요.

로딩 중에는 활성 팔레트와 불투명도를 유지합니다. 일반 `onPressed: null`은
버튼 전체를 흐리게 표시합니다. VK도 다른 제공자와 동일한 공유 overlay를
사용하므로 활성 문구를 흐리게 만들지 않습니다.

## 접근성 이름

`rounded`와 `pill`은 기본적으로 보이는 레이블을 접근성 이름으로 사용합니다.
`circle`은 레이블을 화면에서 숨기지만 tooltip과 접근성 이름은 유지합니다.
`semanticLabel`을 전달하면 접근성 이름과 tooltip만 바뀝니다.

```dart
SocialButton(
  social: Social.notion,
  logo: 'assets/brand/notion.png',
  shape: SocialButtonShape.circle,
  label: 'Notion 워크스페이스 연결',
  onPressed: connectNotionWorkspace,
)
```

앱에서 `label`을 바꿀 때는 다음을 확인하세요.

- 어떤 제공자와 동작인지 알 수 있는가
- 인증 성공을 미리 단정하지 않는가
- 번역 후에도 짧고 명확한가
- 같은 화면의 다른 원형 버튼과 구분되는가

## 키보드와 화면 읽기 도구 확인

1. Tab 또는 플랫폼의 focus 이동으로 버튼에 접근합니다.
2. focus 표시가 배경과 구분되는지 확인합니다.
3. Enter 또는 Space로 활성 버튼의 콜백이 한 번 실행되는지 확인합니다.
4. 비활성 버튼은 포인터와 키보드 입력에 반응하지 않는지 확인합니다.
5. 화면 읽기 도구가 제공자와 동작을 포함한 이름을 읽는지 확인합니다.
6. `circle` 버튼에 포인터를 올렸을 때 tooltip이 표시되는지 확인합니다.

## 크기

`size`는 버튼 높이이며 `circle`에서는 지름입니다. 기본값은 `48`입니다.
크기를 바꿀 때는 로고의 가독성뿐 아니라 터치 영역, 텍스트 배율, focus 표시를
함께 확인하세요.

```dart
SocialButton(
  social: Social.apple,
  logo: 'assets/brand/apple.png',
  size: 56,
  onPressed: startAppleSignIn,
)
```

앱의 접근성 기준이나 제공자 최소 크기와 충돌하면 더 큰 값을 사용하거나 공식
제어로 교체하세요.

`size`가 `48`보다 작아도 실제 터치 영역은 최소 48 logical pixel입니다.
레이블 버튼은 텍스트 배율에 따라 지정한 높이보다 커질 수 있으므로 큰 글자
설정에서도 확인하세요.
