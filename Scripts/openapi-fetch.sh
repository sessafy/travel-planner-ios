#!/usr/bin/env bash
# 서버 OpenAPI 명세 원본을 받아 Networking 모듈에 저장한다.
#
#   Scripts/openapi-fetch.sh <spec-url>    # 예: http://<host>/v3/api-docs
#
# 원본은 고치지 않고 그대로 커밋한다. 결함 보정은 openapi-patch.jq 가 생성 직전에 한다.
# 서버가 키 순서만 바꿔도 diff 가 생기지 않도록 jq -S 로 키를 정렬해 저장한다.
# 받은 뒤에는 Scripts/openapi-generate.sh 로 생성물을 갱신한다.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
spec="$root/Modules/Core/Networking/OpenAPI/server-openapi.json"

die() { printf '%s\n' "$*" >&2; exit 1; }

[[ $# -eq 1 && -n "$1" ]] || die "사용법: $0 <spec-url>"
url="$1"

command -v curl >/dev/null || die "curl 이 없습니다."
command -v jq >/dev/null || die "jq 가 없습니다."

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsS "$url" -o "$tmp/raw.json" || die "명세를 받지 못했습니다: $url"
jq -S . "$tmp/raw.json" >"$tmp/sorted.json" || die "받은 내용이 JSON 이 아닙니다: $url"
mv "$tmp/sorted.json" "$spec"
echo "저장 완료: ${spec#"$root"/}"
