# 작업 방식

- 이 저장소는 개인 프로젝트다. Jira 번호 없이 `feat/<설명>`, `fix/<설명>`,
  `chore/<설명>` 등의 작업 브랜치를 사용한다.
- `main`에 직접 푸시하지 않는다. `origin/main`에서 작업 브랜치와 worktree를
  만들고 변경을 커밋한 뒤 `gh pr create`로 `main` 대상 PR을 생성한다.
- 커밋 메시지와 PR 본문은 한글로 작성한다. `Co-Authored-By`는 추가하지 않는다.
- 초안 PR은 CodeRabbit 자동 리뷰 대상이 아니다. 리뷰 준비가 되면 Ready로 전환한다.
- PR에서 CodeRabbit 지적을 실제 코드와 테스트로 확인한다. 제안을 무조건
  적용하지 않으며, 해결한 리뷰 대화를 정리한다.
- 필수 검사 `test (floor)`, `test (current)`, `CodeRabbit`이 통과하고 리뷰 대화가 해결된 후
  사용자에게 결과를 보고한다. 머지는 사용자의 명시적 지시가 있을 때만 실행한다.
- 규칙 우회, 직접 main 푸시, 강제 푸시로 검증을 생략하지 않는다.
- 머지 후에는 미커밋 파일이 없는지 확인한 뒤 작업 worktree와 로컬 브랜치를
  정리한다. 원격 작업 브랜치는 GitHub가 머지 시 자동 삭제한다.

# 검증과 배포

- Flutter 명령은 `fvm flutter`, Dart 명령은 `fvm dart`를 사용한다. `.fvmrc`
  기본값은 최소 지원 버전(floor)이고 `current` flavor는 CI가 검증하는 최신
  stable이다.
- 루트와 `example/`에서 `fvm flutter analyze`와 `fvm flutter test`를 실행한 뒤
  `fvm flavor current analyze`와 `fvm flavor current test`로 최신 stable도
  확인한다. 포맷은 `fvm dart format`으로 맞추고 `pubspec.lock`은 floor로 갱신한다.
- CI `test (floor)`와 `test (current)`는 분석, 테스트, 예제 웹 빌드, 게시 사전
  검사를 수행한다. floor는 포맷을, current는 pana 점수 160점을 확인한다.
  어댑터는 각 pubspec의 최소 Flutter와 current에서 검사하고, 주간 canary가
  최신 stable과 beta를 확인한다.
- 최신 stable을 올릴 때는 `.fvmrc`의 `current`와 `ci.yml`의 current를 같은
  PR에서 바꾼다. 최소 버전을 올릴 때는 `pubspec.yaml`, `.fvmrc`, `ci.yml`의
  floor를 함께 바꾸고 CHANGELOG에 적는다.
- 공개 패키지는 코드 전용이다. 브랜드 이미지 번들링을 추가하지 않는다.
- `main` 머지는 기존 workflow에 따라 랜딩 GitHub Pages 배포를 시작한다.
  `main`의 커밋에 `v<버전>` 태그를 푸시하면 `publish.yml`이 검사 뒤 루트 패키지를
  pub.dev에 게시한다. 태그는 명시적 게시 지시가 있을 때만 만든다.
