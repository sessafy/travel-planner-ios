# 브랜치, CI, 배포

개발 규칙은 [development.md](development.md) 를 본다.

## 브랜치와 배포

| 브랜치 | 어디서 딴다 | PR 대상 | 머지 방식 |
| --- | --- | --- | --- |
| 작업 브랜치 | `develop` | `develop` | squash 가능 |
| hotfix 브랜치 | `main` | `main` | squash 가능. 머지 후 역머지 PR 이 자동으로 열린다 |
| `develop` | (기본 브랜치) | 출시할 때 `main` 으로 | **merge commit** |
| `main` | — | — | 출시 브랜치. 푸시마다 TestFlight 에 올라간다 |

브랜치 이름 규칙은 강제하지 않는다. 출시된 버전의 긴급 수정만 `main` 에서 따고, 나머지 작업은 이름과 상관없이 모두
`develop` 에서 딴다. hotfix 브랜치를 `/ios-review` 로 검토할 때는 기준을 `origin/main` 으로 넘긴다(기본값 `origin/develop` 과
비교하면 아직 역머지되지 않은 `main` 커밋이 섞인다).

`main` → `develop` 역머지 PR 도 merge commit 으로 머지한다. squash 하면 `main` 의 커밋이 `develop` 의 조상이 되지 않아
다음 `main` 푸시에서 역머지 PR 이 다시 열린다.

### 출시 절차

1. **버전 올리기**: `develop` 에서 `Configurations/Release.xcconfig` 의 `MARKETING_VERSION` 을 올리는 PR 을 머지한다.
   Staging 빌드도 같은 버전으로 보이게 하려면 `Staging.xcconfig` 도 함께 올린다.
2. **QA(선택)**: Actions > Deploy 를 `develop` 에서 Staging 으로 수동 실행해 내부 TestFlight(Release 와 같은 앱)로 확인한다.
3. **출시 PR**: `develop` → `main` PR 을 연다. 일반 CI 에 더해 서명 없는 Release 아카이브(`release-archive`)가 돈다.
   통과하면 **merge commit** 으로 머지한다.
4. **TestFlight 업로드**: `main` 푸시로 `deploy.yml` 이 Release 를 아카이브해 TestFlight 에 올리고
   `v<MARKETING_VERSION>-<빌드 번호>` 태그를 단다. 배포 시크릿이 없으면 이 단계는 건너뛴다(성공).
5. **역머지**: 출시 merge commit 은 `develop` 에 없으므로 `back-merge.yml` 이 `main` → `develop` PR 을 연다.
   **merge commit** 으로 머지한다.
6. **심사 제출**: App Store Connect 에서 올라간 빌드를 골라 사람이 제출한다.

hotfix 는 `main` 에서 딴 브랜치를 `main` 으로 PR 해 머지하면 4·5단계가 같은 방식으로 이어진다.
버전을 올려야 하면(이미 심사를 통과한 버전과 같으면 업로드가 거절된다) 그 PR 에서 `MARKETING_VERSION` 도 함께 올린다.

### 워크플로와 배포 세부

| 이벤트 | 도는 워크플로 |
| --- | --- |
| PR(모든 대상) | `ci.yml`(`lint`, `build-test`, `ui-test`, `release-build`), 경로가 맞으면 `templates.yml` |
| `main` 대상 PR(출시·hotfix) | 위에 더해 `ci.yml` 의 `release-archive`(서명 없는 Release 아카이브) |
| `develop` 푸시 | `ci.yml`, 경로가 맞으면 `templates.yml` |
| `main` 푸시 | `ci.yml`, `templates.yml`(경로), `deploy.yml`(Release → TestFlight, 태그), `back-merge.yml`(필요하면 역머지 PR) |
| 수동 실행(Actions > Deploy) | `deploy.yml`. 기본은 Staging → 내부 TestFlight. Release 는 `main` 에서만 된다 |

배포 로직은 `Scripts/release.sh`(`preflight`, `write-secrets`, `archive`, `upload`, `version`)에 있고 워크플로는 이를 부르기만 한다.
서명은 App Store Connect API 키로 하는 cloud signing(`xcodebuild -allowProvisioningUpdates`)이라 인증서·프로필을 따로 두지 않는다.
로컬에서 서명 없이 아카이브만 확인하려면 다음을 돌린다.

```bash
BUILD_NUMBER=1 Scripts/release.sh archive Release --unsigned
```

- **빌드 번호**는 `github.run_number + BUILD_NUMBER_OFFSET`(저장소 변수, 기본 0)이다. 앱과 익스텐션에 같은 번호가 들어간다.
  워크플로 파일을 다시 만들거나 저장소를 옮겨 `run_number` 가 줄면 `BUILD_NUMBER_OFFSET` 을 App Store Connect 의 최신 빌드 번호 이상으로 올린다.
- **태그**: Release 업로드가 끝나면 `v<MARKETING_VERSION>-<빌드 번호>` 태그를 단다. Staging 은 태그를 달지 않는다.
  업로드는 됐는데 태그 푸시만 실패하면 재실행하지 않는다(같은 빌드 번호라 업로드에서 거절된다). 잡 요약에 나오는 명령
  `git tag v<버전>-<빌드 번호> <커밋> && git push origin v<버전>-<빌드 번호>` 로 태그만 단다.
- **`MARKETING_VERSION`** 은 출시 PR 을 열기 전에 `develop` 에서 올린다(`Configurations/Release.xcconfig`,
  Staging 은 `Staging.xcconfig`). 이미 심사를 통과한 버전으로 올리면 업로드가 거절된다.
- 심사 제출은 사람이 App Store Connect 에서 한다. Release 빌드는 외부 테스트·심사에 쓸 수 있고, Staging 빌드는 내부 테스트 전용이다.
- **시크릿이 없으면** `deploy.yml` 은 `preflight` 만 돌고 `deploy` 잡을 건너뛴다(성공, 실행 요약에 안내).
  `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` 중 일부만 있거나 Team ID 가 비어 있으면 `preflight` 가 실패한다.
  배포만 멈추려면 이 시크릿을 지운다.
- 같은 구성의 배포는 한 번에 하나만 돈다(preflight 를 포함한 워크플로 전체). 업로드 중에는 취소하지 않고, 기다리는 동안 새 `main` 푸시가 오면 대기 중이던
  실행은 새 것으로 대체된다(최신 `main` 만 올라간다). Release 는 ref 별로 줄을 서므로, `main` 밖에서 Release 를 수동 실행해
  (어차피 실패한다) `main` 의 대기 중인 배포가 밀려나지 않는다.
  Staging 수동 실행은 브랜치와 상관없이 한 줄로 선다(빌드 번호 순서). 지금은 Staging 과 Release 가 같은 앱에 올라가므로 둘을 동시에 돌리지 않는다. 대기 중인 것은 나중 실행으로
  대체되므로, 취소됐으면 다시 실행한다.
- **역머지 PR** 은 `GITHUB_TOKEN` 으로 만들어 CI 가 새로 돌지 않는다. head 가 `main` 의 커밋이라 `main` 푸시 때 돈 CI 결과가
  붙어 있다. required check 가 "대기 중"으로 남으면 Actions > CI 를 `main` 에서 수동 실행한다.
- `release-archive` 와 `release-build` 는 Firebase plist 가 있으면 PR 마다 Crashlytics 에 dSYM 을 올린다(기존 동작). 막으려면 별도 작업이 필요하다.
- **fastlane match 로 바꾸려면** 인증서·프로필을 match 저장소에 두고, `release.sh` 의 `archive`·`upload` 를
  `fastlane gym`/`pilot` 호출로 바꾼다. 워크플로의 preflight·빌드 번호·태그 스텝은 그대로 쓸 수 있다.
- **승인 게이트**(GitHub Environments 의 required reviewers)를 쓸 수 있는 플랜이면 `deploy.yml` 의 `deploy` 잡에
  `environment:` 를 더하고 시크릿을 그 Environment 로 옮긴다. 지금은 쓰지 않는다.

### GitHub 저장소 설정

- [ ] GitHub 기본 브랜치를 `develop` 으로 바꾼다.
- [ ] Settings > Actions > General 에서 "Allow GitHub Actions to create and approve pull requests" 를 켠다.
      꺼져 있으면 `main` 푸시 뒤 역머지 PR 생성(`back-merge.yml`)이 실패한다.
- [ ] Settings > Rules 에서 rulesets 를 만든다.
  - `main`·`develop`: PR 필수, required checks(`lint`, `build-test`, `ui-test`, `release-build`, `release-archive`)
  - `main`·`develop`: merge commit 허용(출시 PR 은 `main`, 역머지 PR 은 `develop` 대상이고 둘 다 merge commit 이어야 한다).
    Settings > General 의 "Allow merge commits" 도 켜져 있어야 한다. 기능 PR 의 squash 는 함께 허용해도 된다.
  - 태그 `v*`: 삭제·갱신 금지
- [ ] [Renovate GitHub App](https://github.com/apps/renovate) 을 저장소에 설치한다(SPM·mise 도구 업데이트). Actions 업데이트는 Dependabot 이 설치 없이 한다.
- [ ] (선택) Xcode 27 GA 러너가 나오거나 자체 러너를 쓰면 저장소 변수 `MACOS_RUNNER` 에 라벨을 적는다. 기본은 `xcode-27`(preview)이다.

### 배포를 켜기 전

순서대로 한다. 끝나기 전까지 `deploy.yml` 은 배포를 건너뛰고(성공) CI 는 그대로 돈다.

- [ ] 위 **GitHub 저장소 설정**을 마친다.
- [ ] App Store Connect 에 Release 번들 ID 로 앱을 만든다(Staging 도 이 앱을 쓴다). App ID 의 Push Notifications 기능을 확인한다.
- [ ] App Store Connect > 사용자 및 액세스 > 통합 에서 API 키를 발급한다. 역할은 Admin 을 권장한다(cloud signing 에 필요한 최소 역할은 확인하지 않았다).
- [ ] 저장소 시크릿을 등록한다: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`(내려받은 .p8 파일 원문), `CLIENT_KEYS_XCCONFIG`(선택. `ClientKeys.xcconfig` 내용. 없으면 경고 후 키 없이 빌드), `GOOGLE_SERVICE_INFO_PLIST`(선택. 없으면 경고 후 Firebase 없이 빌드).
      세 ASC 시크릿 중 일부만 있으면 `preflight` 가 실패한다.
- [ ] 저장소 변수 `BUILD_NUMBER_OFFSET` 을 등록한다(선택. 이미 출시한 앱이면 App Store Connect 의 최신 빌드 번호 이상).
- [ ] Actions > Deploy 를 Staging 으로 수동 실행해 첫 업로드를 확인한다. 그다음 `develop` → `main` 출시 PR 을 연다.

### App Store 에 제출하기 전

- [ ] `App/Resources/PrivacyInfo.xcprivacy` 가 앱과 맞는지 확인한다. 앱·모듈 코드가 Required Reason API(UserDefaults,
      파일 타임스탬프, `systemUptime` 등)를 쓰면 사유 코드와 함께 적고, 앱이 직접 수집해 서버로 보내는 데이터를 선언한다.
      Archive 후 Organizer 의 "Generate Privacy Report" 로 SDK 까지 합친 결과를 확인한다.
- [ ] App Store Connect 의 개인정보 라벨(App Privacy)을 위 리포트와 맞춰 작성한다.
- [ ] `Configurations/Release.xcconfig` 의 `MARKETING_VERSION` 을 확인한다.

## CI

`ci.yml` 과 `templates.yml` 은 자동으로 돈다. `deploy.yml`(TestFlight 배포)과 `back-merge.yml`(역머지 PR)은 자동 트리거를 꺼 두어
수동으로만 돈다. 켜려면 각 파일 위쪽의 `[초기 세팅]` 주석을 따른다.

`.github/workflows/ci.yml` 이 PR 과 `main`·`develop` 푸시마다 네 잡을 병렬로 돌린다. `main` 대상 PR 에서는 `release-archive` 가 더 돈다.
빌드하는 잡들의 공통 셋업(mise → SPM 캐시 → `tuist install` → `tuist generate`)은 `.github/actions/setup` 한 곳에 있다.
Tuist 계정·시크릿·저장소 변수가 없어도 그대로 동작한다.

| 잡 | 검사 |
| --- | --- |
| `lint` | swiftformat 포맷, SwiftLint(error 만 실패), OpenAPI 생성물이 명세와 일치하는지 |
| `build-test` | 셋업 → UI 테스트를 뺀 앱·모듈 테스트(`xcbuild.sh test-unit`, Debug, 커버리지 수집) → 잡 요약에 커버리지 표 |
| `ui-test` | 셋업 → 앱 UI 테스트(`xcbuild.sh test-ui`). 느려서 따로 돌리고, 기기는 iPhone Duo 가 아닌 iPhone 을 쓴다 |
| `release-build` | 셋업 → 의존성 검사(`tuist inspect dependencies`: 암묵적·중복 의존) → Release 빌드. Release 에서만 나는 컴파일 에러(`#if DEBUG` 분기 등)를 잡는다. Staging 은 컴파일 조건이 같아 따로 빌드하지 않는다 |
| `release-archive` | `main` 대상 PR 에서만. 셋업 → 서명 없는 Release 아카이브(`Scripts/release.sh archive Release --unsigned`). 아카이브·스킴 문제를 머지 전에 잡는다. 다른 PR 에서는 건너뛴다(skipped) |

로컬에서 같은 검사를 재현하려면 저장소 루트에서 다음을 돌린다.

```bash
mise exec -- swiftformat --lint .
mise exec -- swiftlint lint --quiet
Scripts/openapi-generate.sh --check
./.claude/scripts/xcbuild.sh test
tuist inspect dependencies
./.claude/scripts/xcbuild.sh build -configuration Release
```

- **의존성 검사**는 두 겹이다. `Tuist.swift` 의 `enforceExplicitDependencies` 는 `tuist generate` 시점에 빠진 의존을 막고,
  `tuist inspect dependencies` 는 CI 에서 import 하지만 명시하지 않은 의존(implicit)과 명시했지만 import 하지 않는
  의존(redundant)을 함께 잡는다. 계정이 필요 없다. 실패하면 출력에 나온 타깃의 `dependencies`/`testDependencies` 를 고친다.

- **테스트가 실패하면** 실행 요약 페이지의 Artifacts 에 `TestResults.xcresult`(UI 테스트는 `UITestResults.xcresult`)가 올라간다(7일 보관).
  내려받아 Xcode 로 열면 실패 원인과 첨부를 볼 수 있다. 실패 시 상세 진단(sysdiagnose 비슷한 것)은 모으지 않는다.
  러너에서 10분씩 걸리기 때문이다. 테스트별 타임아웃(xcodebuild, 기본 10분)으로 끊긴 실패에도 멈춘 지점의
  스택(Spindump)은 번들에 남는다(로컬 실측). 스텝 타임아웃(45분)으로 끊기면 번들이 불완전할 수 있다.
  그 밖의 시뮬레이터 진단이 필요하면 로컬에서 재현한다.
  스냅샷 테스트가 깨졌으면 실제 렌더가 번들의 첨부로 들어가고, `SnapshotFailures` 아티팩트에도 PNG 로 올라간다.
- **컴파일 캐시**는 쓰지 않는다. Xcode 컴파일 캐시(`COMPILATION_CACHE_ENABLE_CACHING=YES`)의 CAS 를 `actions/cache` 로
  보존해 봤지만(2026-09-23), 캐시를 복원한 실행이 오히려 느렸다(`build-test` 6분 36초 → 9분 59초). 측정값과 판단은
  `docs/plans/2026-09-23-ci-speed-coverage.md` 의 측정 기록에 있다. DerivedData 전체 캐시도 쓰지 않는다.
- **커버리지**: 테스트가 통과하면 실행 요약 페이지(잡 요약)에 앱과 모듈의 라인 커버리지 표가 뜬다. 대상은 워크스페이스
  스킴의 `codeCoverageTargets` 이고, 로컬 `xcbuild.sh test` 는 커버리지를 모으지 않는다. 게이트(최소치)는 없다.
  로컬에서 보려면 다음을 돌린다.

  ```bash
  out="$(mktemp -d)/R.xcresult"
  ./.claude/scripts/xcbuild.sh test -resultBundlePath "$out" -enableCodeCoverage YES
  Scripts/coverage-summary.sh "$out"
  ```

- **Tuist 캐시·선택적 테스트**(`tuist cache`, `tuist test --selective-testing`)는 Tuist 계정과 `TUIST_TOKEN` 이 필요해서
  도입하지 않았다. 도입하면 `release-build` 의 `tuist generate` 에 `--cache-profile none` 이 필요하다.
- **컴파일 에러·경고**는 PR 파일 뷰에 인라인 주석으로도 달린다. **테스트 실패**는 실행 요약 페이지의
  Annotations 에만 보인다. Swift Testing 이 경로 없이 파일 이름만 내보내서 PR 의 파일에 붙지 않는다.
  (러너 이미지의 xcbeautify 를 쓴다. 이미지에 없거나 `--renderer` 를 모르는 버전이면 주석만 빠지고 잡은 그대로 돈다.)
- **러너**는 기본 `xcode-27`(Xcode 27 을 주는 유일한 GitHub 호스티드 러너, preview)이다.
  저장소 변수 `MACOS_RUNNER` 를 만들면 코드 수정 없이 다른 라벨(GA 라벨, 자체 호스팅 등)로 바꿀 수 있다.
- **Xcode 메이저를 올릴 때**는 `Tuist.swift` 의 `compatibleXcodeVersions` 와 `ci.yml` 의 기본 러너 라벨
  (또는 `MACOS_RUNNER`)을 함께 바꾼다. 둘이 어긋나면 `tuist generate` 가 멈춘다.
- **브랜치 보호**에서 `lint`, `build-test`, `ui-test`, `release-build`, `release-archive` 를 required status check 로 거는 것을 권장한다.
  이미 `lint`, `build-test` 만 걸어 두었다면 나머지를 추가한다. 빠져 있으면 Release 에서만 깨지는 PR 이 머지된다.
  `release-archive` 는 `main` 대상이 아닌 PR 에서 건너뛰는데, 건너뛴 잡은 required check 를 만족한다.
  워크플로를 지우거나 잡 이름을 바꾸기 전에는 이 설정을 먼저 풀어야 PR 이 막히지 않는다.
- 공개 저장소라 GitHub 호스티드 표준 러너(macOS 포함)는 무료다. 비공개로 돌리면 macOS 러너 비용이 커진다. 같은 PR 에 새 커밋이 오면 이전 실행은 취소된다.
  `main`·`develop` 푸시는 커밋마다 따로 돌아 연달아 머지해도 모든 커밋에 결과가 남는다.
- 외부 액션은 커밋 SHA 로 고정돼 있다(뒤에 버전 주석). Dependabot(`.github/dependabot.yml`)이 월 1회
  모든 액션을 PR 하나로 묶어 SHA 와 주석을 함께 올린다. 손으로 올릴 때도 둘을 함께 바꾼다.
- **템플릿 검증**: `.github/workflows/templates.yml` 이 `Tuist/**`, `Scripts/new-module.sh`, `mise.toml` 등이 바뀐 PR 에서만
  `Scripts/verify-templates.sh` 를 돌린다(스캐폴드가 쓰는 DesignSystem·Navigation API 가 바뀐 PR 포함). 작업 트리 사본에 core·feature 모듈을 모든 옵션으로, 또 옵션 없이 만들어 포맷·린트, generate,
  의존성 검사, 빌드, 새 모듈 테스트까지 한다. 경로 필터 때문에 관련 없는 PR 에서는 잡이 생기지 않으므로 required check 로 걸지 않는다.
- **SPM·도구 업데이트**는 Renovate(`renovate.json`)가 맡는다. 매월 1일 새벽(서울 시간)에 `Tuist/Package.swift` 의
  패키지와 `mise.toml` 의 도구(tuist, swiftformat, swiftlint, OpenAPI 생성기)를 PR 하나로 묶어 올린다.
  firebase-ios-sdk 의 메이저 업데이트(13)는 따로 검토하기로 해서 막아 두었다. Actions 는 위 Dependabot 이 계속 맡는다.
  - 동작하려면 저장소 관리자가 [Renovate GitHub App](https://github.com/apps/renovate)을 이 저장소에 설치해야 한다.
    설치하면 온보딩 PR 과 Dependency Dashboard 이슈가 생긴다.
  - Renovate 가 `Tuist/Package.resolved` 를 갱신하지 않은 PR 이면, 그 브랜치에서 `tuist install --update` 를 돌려
    `Package.resolved` 를 커밋한다. 커밋하지 않으면 팀원과 CI 는 이전 버전을 계속 받는다.
  - tuist 버전이 오르면 `Tuist.swift` 의 `compatibleXcodeVersions` 와 CI 러너가 맞는지 PR 의 CI 로 확인한다.
- PR 본문은 `.github/pull_request_template.md` 가 기본값으로 채운다.
- CODEOWNERS 는 두지 않았다. 기여자가 둘 이상이 되고 모듈별 리뷰어가 생기면 추가한다.
