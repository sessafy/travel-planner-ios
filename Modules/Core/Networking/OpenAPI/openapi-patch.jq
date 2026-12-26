# 서버 명세 원본(server-openapi.json)의 결함을 생성 직전에 보정한다.
#
#   jq -f openapi-patch.jq server-openapi.json > openapi.json
#
# 원본은 고치지 않는다. Scripts/openapi-generate.sh 가 이 필터를 거친 결과로 생성한다.
# 모든 보정은 원본에 이미 있는 값을 덮어쓰지 않는다(//=, 합집합). 서버가 같은 내용을 반영하면
# 해당 블록은 자연히 아무것도 바꾸지 않는다. 예외는 원본 값이 명세상 틀린 6 과, 이름을 정하는 7 이다.

# 에러 응답 하나. 설명은 공통 규칙(info.description)의 실패 응답 모양을 가리킨다.
def error_response(description):
  {
    description: description,
    content: {"application/json": {schema: {"$ref": "#/components/schemas/ErrorResponse"}}}
  };

# operation 설명의 "실패 code" 목록(`- 409 TRIP_CONFIRMED: ...`)에서 status 별 code 를 모은다.
# 결과: {"409": "TRIP_CONFIRMED", "404": "CANDIDATE_NOT_FOUND 또는 TRIP_NOT_FOUND"}
def documented_failures:
  [(.description // "") | scan("(?m)^- (\\d{3}) ([A-Z0-9_]+)")]
  | group_by(.[0])
  | map({key: .[0][0], value: (map(.[1]) | unique | join(" 또는 "))})
  | from_entries;

# 값이 null 일 수 있는 프로퍼티인지. 3.1 표기(type 배열에 "null")와 원본의 $ref + type "null" 을 모두 본다.
def nullable:
  (.type | type) as $kind
  | ($kind == "array" and (.type | index("null")) != null) or .type == "null";

# 0. 원본에 아직 없는 operation 을 더한다.
#    GET /app/config(앱 설정 확인), POST /auth/review-login(심사용 로그인)은 서버가 문서로 알려 준 내용이다.
#    받아 둔 원본에 없어 여기에 적는다. 원본을 다시 받아 경로가 들어 있으면 원본 것을 그대로 쓴다. 그때 이 블록을 지운다.
#    아래 보정(content type, 실패 응답, required)이 함께 적용되도록 맨 앞에 둔다.
.components.schemas.AppConfigResponse //= {
    type: "object",
    properties: {
      reviewLoginEnabled: {type: "boolean", description: "true 면 로그인 화면에 심사용 로그인 버튼을 보여 준다"},
      minimumBuild: {type: "integer", format: "int32", description: "내 빌드가 이보다 낮으면 강제 업데이트 화면을 보여 준다"}
    }
  }
| .paths["/app/config"] //= {
    get: {
      tags: ["앱"],
      summary: "앱 설정 확인",
      description: "앱을 켤 때 로그인 전에 한 번 부른다. 토큰 없이 보낸다.\n\n실패 code\n- 400 BAD_REQUEST: build 가 숫자가 아님",
      operationId: "getAppConfig",
      parameters: [{
        name: "build",
        in: "query",
        required: false,
        description: "앱 빌드 번호(CFBundleVersion). 빠뜨리면 reviewLoginEnabled 가 항상 false 다",
        schema: {type: "integer", format: "int32", default: 0}
      }],
      responses: {
        "200": {
          description: "OK",
          content: {"application/json": {schema: {"$ref": "#/components/schemas/AppConfigResponse"}}}
        }
      }
    }
  }
| .components.schemas.ReviewLoginRequest //= {
    type: "object",
    required: ["loginId", "password"],
    properties: {
      loginId: {type: "string", description: "심사용 아이디"},
      password: {type: "string", description: "심사용 비밀번호"}
    }
  }
| .paths["/auth/review-login"] //= {
    post: {
      tags: ["인증"],
      summary: "심사용 로그인",
      description: "App Store 심사자만 쓴다. GET /app/config 의 reviewLoginEnabled 가 true 일 때만 버튼을 보여 준다. 응답은 소셜 로그인과 같은 모양이고 signupRequired 와 termsAgreementRequired 는 항상 false 다.\n\n실패 code\n- 400 BAD_REQUEST: 필수 값 누락\n- 401 REVIEW_LOGIN_FAILED: 아이디나 비밀번호가 틀렸거나, 심사 기간이 아님",
      operationId: "reviewLogin",
      requestBody: {
        required: true,
        content: {"application/json": {schema: {"$ref": "#/components/schemas/ReviewLoginRequest"}}}
      },
      responses: {
        "200": {
          description: "OK",
          content: {"application/json": {schema: {"$ref": "#/components/schemas/LoginResponse"}}}
        }
      }
    }
  }

# 1. servers 를 비운다.
#    원본에는 임시 IP 가 박혀 있다. base URL 은 App 이 xcconfig 에서 읽어 런타임에 주입한다.
| .servers = []

# 2. 응답 content type "*/*" 를 "application/json" 으로 바꾼다.
#    생성기는 application/json 만 Codable 로 만들고 "*/*" 는 원시 HTTPBody 로 넘긴다.
#    application/json 이 이미 있으면 그것을 두고 "*/*" 만 지운다.
| .paths |= map_values(map_values(
    if type == "object" and has("responses") then
      .responses |= map_values(
        if (.content // {}) | has("*/*") then
          .content["application/json"] //= .content["*/*"]
          | .content |= del(.["*/*"])
        else . end
      )
    else . end
  ))

# 3. 실패 응답 스키마를 더한다.
#    공통 규칙상 실패 응답은 항상 { code, message } 인데 원본에 스키마가 없다.
| .components.schemas.ErrorResponse //= {
    type: "object",
    required: ["code", "message"],
    properties: {
      code: {type: "string", description: "실패 원인 코드(예: TOKEN_EXPIRED)"},
      message: {type: "string", description: "개발용 실패 설명. 화면에 그대로 쓰지 않는다"}
    }
  }

# 4. operation 별 실패 응답을 더한다.
#    원본은 실패 status 를 설명에만 적어 두어 4xx 가 모두 .undocumented 로 떨어진다.
#    - 설명의 "실패 code" 목록에 있는 status 를 더한다.
#    - 보호된 operation(security 있음)에는 401 을 더한다. 미들웨어가 토큰을 갱신하고 다시 보낸 뒤에도
#      401 이면 Repository 에 닿는다.
#    default 는 쓰지 않는다. default 를 쓰면 프록시의 HTML 502 같은 응답도 JSON 디코딩을 시도하다 던진다.
#    나머지 status 는 .undocumented 로 둔다.
| .paths |= map_values(map_values(
    if type == "object" and has("responses") then
      ((if has("security") then {"401": "TOKEN_EXPIRED 또는 INVALID_TOKEN"} else {} end)
        # refresh 의 400(본문 누락 등)도 서버의 거절이다. 설명에 없지만 세션 만료로 다뤄야 해서 남긴다.
        + (if .operationId == "refresh" then {"400": "BAD_REQUEST"} else {} end)
        + documented_failures) as $failures
      | reduce ($failures | to_entries[]) as $entry (.;
          .responses[$entry.key] //= error_response($entry.value))
    else . end
  ))

# 5. 응답 스키마의 required 를 채운다.
#    원본 응답 스키마(*Response)에 required 가 없어 생성 프로퍼티가 모두 Optional 이 된다.
#    null 이 올 수 있는 프로퍼티는 빼고 채운다. 서버가 필드를 빼면 디코딩이 실패하고
#    Repository 가 .unavailable 로 올린다(조용히 nil 이 되지 않는다).
| .components.schemas |= with_entries(
    if (.key | endswith("Response")) and .value.properties then
      .value.required = (
        (.value.required // [])
        + [.value.properties | to_entries[] | select(.value | nullable | not) | .key]
        | unique)
    else . end
  )
#    요청 스키마 Agreement.agreed 도 required 로 맞춘다. 앱은 항상 보낸다.
| .components.schemas.Agreement.required = ((.components.schemas.Agreement.required // []) + ["agreed"] | unique)

# 6. $ref 옆에 "type": "null" 이 붙은 프로퍼티(예: CandidateResponse.suggester)를 고친다.
#    서버 생성기가 "null 일 수 있는 참조" 를 이렇게 내보내는데, 3.1 에서 이 둘은 함께 성립할 수 없다(null 만 허용).
#    type 을 지워 참조만 남긴다. 5 에서 required 로 넣지 않았으므로 Optional 이 되고 null 은 nil 로 읽힌다.
| .components.schemas |= map_values(
    if .properties then
      .properties |= map_values(if has("$ref") and .type == "null" then del(.type) else . end)
    else . end
  )

# 7. 생성 메서드 이름이 될 operationId 를 바꾼다.
#    서버는 이름이 겹치면 `create_1` 처럼 번호를 붙인다. 번호는 서버 코드 순서에 따라 바뀔 수 있고
#    `delete`, `cancel` 같은 이름은 무엇을 지우는지 알 수 없다. 메서드·경로로 찾아 이름을 정한다.
#    런타임 operationID(로그, PublicOperation)도 이 이름이 된다.
| reduce ([
    ["get", "/app/config", "getAppConfig"],
    ["post", "/auth/review-login", "reviewLogin"],
    ["post", "/trips", "createTrip"],
    ["put", "/trips/{tripId}", "updateTrip"],
    ["delete", "/trips/{tripId}", "deleteTrip"],
    ["delete", "/trips/{tripId}/members/me", "leaveTrip"],
    ["post", "/trips/{tripId}/candidates", "createCandidate"],
    ["put", "/trips/{tripId}/candidates/{candidateId}", "updateCandidate"],
    ["delete", "/trips/{tripId}/candidates/{candidateId}", "deleteCandidate"],
    ["put", "/trips/{tripId}/candidates/{candidateId}/reaction", "react"],
    ["delete", "/trips/{tripId}/candidates/{candidateId}/reaction", "cancelReaction"],
    ["get", "/trips/{tripId}/reactions", "getReactionStatus"],
    ["post", "/trips/{tripId}/confirmation", "confirmTrip"],
    ["delete", "/trips/{tripId}/confirmation", "cancelConfirmation"],
    ["post", "/trips/{tripId}/schedule/days/{day}/items", "addScheduleItems"],
    ["put", "/trips/{tripId}/schedule/days/{day}/order", "reorderScheduleItems"],
    ["delete", "/trips/{tripId}/schedule/items/{scheduleItemId}", "removeScheduleItem"],
    ["get", "/invitations/{inviteCode}", "previewInvitation"],
    ["post", "/invitations/{inviteCode}/join", "joinTrip"]
  ][]) as [$method, $path, $id] (.;
    if .paths[$path][$method] then .paths[$path][$method].operationId = $id else . end)
