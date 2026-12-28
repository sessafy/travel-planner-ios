#!/usr/bin/env bash
# 빌드/테스트 진입점. 시뮬레이터를 머신마다 한 번만 결정해 캐시합니다.
#
# Claude가 매 세션 `simctl list`를 돌리고 출력을 읽고 기기를 고르는 과정이
# 반복 토큰 비용입니다. 그 결정을 이 스크립트가 한 번만 하고 캐시하면,
# 이후로는 한 줄 명령과 필터링된 출력만 컨텍스트에 들어갑니다.
# destination이 고정되므로 DerivedData 캐시도 재사용됩니다.
#
#   ./.claude/scripts/xcbuild.sh build
#   ./.claude/scripts/xcbuild.sh test
#   ./.claude/scripts/xcbuild.sh test -only-testing:AppTests/PaymentTests
#   ./.claude/scripts/xcbuild.sh test-unit        # UI 테스트를 뺀 모든 테스트 (CI 의 build-test)
#   ./.claude/scripts/xcbuild.sh test-ui          # 앱 UI 테스트만 (CI 의 ui-test)
#   ./.claude/scripts/xcbuild.sh destination      # 현재 고정된 기기 확인 (사람이 읽는 형식)
#   ./.claude/scripts/xcbuild.sh udid             # UDID만 출력 (XcodeBuildMCP 등에 그대로 전달)
#   ./.claude/scripts/xcbuild.sh reset            # 캐시 삭제 후 재선택
set -euo pipefail

# ── 여기만 채우세요 ───────────────────────────────────────────────
# 워크스페이스 스킴. Tuist/ProjectDescriptionHelpers/Scheme+Workspace.swift 에서 정의한다.
# 빌드 액션에는 앱·모듈·데모 앱만, 테스트 액션에는 모든 테스트 타깃이 들어 있다.
# 그래서 `build -configuration Release` 가 테스트 타깃을 컴파일하지 않는다.
# (앱 스킴 TravelPlanner 에는 앱 테스트 TravelPlannerTests 와 UI 스모크 테스트 TravelPlannerUITests 만 있다.)
# 앱 이름을 바꾸면 "<앱 이름>-Workspace" 로 함께 바꾼다.
SCHEME="TravelPlanner-Workspace"
# .xcworkspace와 .xcodeproj가 함께 있거나 경로가 모호할 때만 채웁니다.
#   예: PROJECT_FLAGS=(-workspace App.xcworkspace)
PROJECT_FLAGS=(-workspace TravelPlanner.xcworkspace)
# 앱 스킴과 UI 테스트 타깃. 워크스페이스 스킴 이름("<앱 이름>-Workspace")에서 정해지므로 고치지 않는다.
APP_SCHEME="${SCHEME%-Workspace}"
UI_TEST_TARGET="${APP_SCHEME}UITests"
# ─────────────────────────────────────────────────────────────────

root="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cache="$root/.claude/sim.local"

die() { printf '%s\n' "$*" >&2; exit 1; }

[ "$SCHEME" != "<Scheme>" ] || die "xcbuild.sh 상단의 SCHEME을 먼저 채우세요."

# 인자를 주면 이름이 그 정규식에 맞는 기기는 뺀다.
pick_simulator() {
  local exclude="${1:-}"
  command -v jq >/dev/null 2>&1 || die "jq가 필요합니다: brew install jq"
  xcrun simctl list -j devices available | jq -r --arg exclude "$exclude" '
    [ .devices | to_entries[]
      | select(.key | test("SimRuntime\\.iOS-[0-9]+-[0-9]+"))
      | (.key | capture("iOS-(?<a>[0-9]+)-(?<b>[0-9]+)")) as $v
      | .value[]
      | select(.name | test("^iPhone"))
      | select($exclude == "" or (.name | test($exclude) | not))
      | { rank: (($v.a | tonumber) * 1000 + ($v.b | tonumber)), name, udid }
    ]
    | sort_by(.rank) | last | "\(.udid)\t\(.name)"
  '
}

resolve() {
  # 1) 환경변수 우선
  if [ -n "${IOS_SIM_UDID:-}" ]; then printf '%s\t%s\n' "$IOS_SIM_UDID" "(IOS_SIM_UDID)"; return; fi

  # 2) 캐시가 있고 그 기기가 아직 존재하면 재사용
  if [ -f "$cache" ]; then
    local udid name
    IFS=$'\t' read -r udid name < "$cache" || true
    if [ -n "${udid:-}" ] && xcrun simctl list devices available | grep -qF "$udid"; then
      printf '%s\t%s\n' "$udid" "$name"; return
    fi
  fi

  # 3) 새로 고르고 캐시
  local picked; picked=$(pick_simulator)
  [ -n "$picked" ] && [ "$picked" != "null" ] || die "사용 가능한 iPhone 시뮬레이터가 없습니다. Xcode에서 하나 추가하세요."
  printf '%s\n' "$picked" > "$cache"
  printf '%s\n' "$picked"
}

run_xcodebuild() {
  local action="$1"; shift
  local udid name
  IFS=$'\t' read -r udid name <<< "$(resolve)"
  # PROJECT_FLAGS 의 워크스페이스/프로젝트 경로는 루트 기준 상대 경로다.
  # 하위 디렉터리에서 호출해도 같은 결과가 나오도록 여기서 루트로 옮긴다.
  cd "$root"
  if command -v xcbeautify >/dev/null 2>&1; then
    # --disable-logging: 매 실행마다 찍히는 5줄짜리 버전 배너를 없앤다.
    # --disable-colored-output: ANSI 이스케이프는 터미널 밖(= 모델 컨텍스트)에서 순수 낭비다.
    # 성공 빌드 출력이 90바이트에서 16바이트로 줄어든다. 실패 시에는 에러 줄마다 붙던 색상 코드가 빠진다.
    local beautify_flags=(--disable-logging --disable-colored-output)
    # UI 테스트는 CI 에서 10분 넘게 걸린다. --quiet 면 그동안 로그가 멈춘 것처럼 보여 CI 의 UI 테스트에서만 뺀다.
    if [ "${GITHUB_ACTIONS:-}" != "true" ] || [ "$SCHEME" != "$APP_SCHEME" ]; then
      beautify_flags+=(--quiet)
    else
      # 파이프로 넘기면 xcodebuild 가 테스트 출력을 모았다가 끝날 때 한꺼번에 낸다. 바로 내보내게 한다.
      export NSUnbufferedIO=YES
    fi
    # GitHub Actions 에서는 빌드 에러·경고를 PR 파일 뷰의 인라인 주석(::error/::warning)으로 바꾼다.
    # (테스트 실패는 Swift Testing 이 파일 이름만 내보내 실행 요약의 Annotations 에만 뜬다.)
    # xcbeautify 는 러너 이미지의 것을 쓰므로, --renderer 를 모르는 버전이면 붙이지 않는다(모르는 옵션이면 즉시 종료해 빌드가 실패한다).
    if [ "${GITHUB_ACTIONS:-}" = "true" ] && xcbeautify --help 2>/dev/null | grep -- '--renderer' >/dev/null; then
      beautify_flags+=(--renderer github-actions)
    fi
    xcodebuild "$action" -scheme "$SCHEME" "${PROJECT_FLAGS[@]+"${PROJECT_FLAGS[@]}"}" \
      -destination "id=$udid" "$@" 2>&1 \
      | xcbeautify "${beautify_flags[@]}"
  else
    xcodebuild "$action" -scheme "$SCHEME" "${PROJECT_FLAGS[@]+"${PROJECT_FLAGS[@]}"}" \
      -destination "id=$udid" "$@"
  fi
}

case "${1:-}" in
  build) shift; run_xcodebuild build "$@" ;;
  test)  shift; run_xcodebuild test  "$@" ;;
  test-unit) shift; run_xcodebuild test -skip-testing:"$UI_TEST_TARGET" "$@" ;;
  # 앱 스킴으로 돌려 데모 앱과 다른 모듈의 테스트 타깃은 빌드하지 않는다.
  test-ui)
    shift
    SCHEME="$APP_SCHEME"
    # iPhone Duo 시뮬레이터는 CI 에서 앱 실행이 시간 초과되는 일이 있어 UI 테스트에는 다른 iPhone 을 쓴다.
    # 고정된 기기(sim.local)는 바꾸지 않는다. IOS_SIM_UDID 를 주면 그 기기를 그대로 쓴다.
    if [ -z "${IOS_SIM_UDID:-}" ]; then
      picked=$(pick_simulator "Duo")
      [ -n "$picked" ] && [ "${picked%%$'\t'*}" != "null" ] || die "UI 테스트에 쓸 iPhone 시뮬레이터(Duo 제외)가 없습니다."
      IFS=$'\t' read -r IOS_SIM_UDID ui_device <<< "$picked"
      echo "UI 테스트 기기: $ui_device"
    fi
    run_xcodebuild test -only-testing:"$UI_TEST_TARGET" "$@"
    ;;
  destination) IFS=$'\t' read -r udid name <<< "$(resolve)"; printf '%s  (%s)\n' "$name" "$udid" ;;
  udid) IFS=$'\t' read -r udid name <<< "$(resolve)"; printf '%s\n' "$udid" ;;
  reset) rm -f "$cache"; echo "시뮬레이터 캐시를 지웠습니다. 다음 실행에서 다시 선택합니다." ;;
  *) die "사용법: xcbuild.sh {build|test|test-unit|test-ui|destination|udid|reset} [xcodebuild 추가 인자]" ;;
esac
