# 서버 명세 원본(server-openapi.json)의 결함을 생성 직전에 보정한다.
#
#   jq -f openapi-patch.jq server-openapi.json > openapi.json
#
# 원본은 고치지 않는다. Scripts/openapi-generate.sh 가 이 필터를 거친 결과로 생성한다.
# 모든 보정은 원본에 이미 있는 값을 덮어쓰지 않는다(//=, 합집합). 서버가 같은 내용을 반영하면
# 해당 블록은 자연히 아무것도 바꾸지 않는다.

# 에러 응답 하나. 설명은 공통 규칙(info.description)의 실패 응답 모양을 가리킨다.
def error_response(description):
  {
    description: description,
    content: {"application/json": {schema: {"$ref": "#/components/schemas/ErrorResponse"}}}
  };

# operationId 로 operation 을 찾아 응답을 status 별로 더한다. 이미 있는 status 는 그대로 둔다.
def add_error_responses(operation_id; responses):
  .paths |= map_values(
    map_values(
      if type == "object" and .operationId == operation_id then
        reduce (responses | to_entries[]) as $entry (.;
          .responses[$entry.key] //= error_response($entry.value))
      else . end
    )
  );

# 스키마의 required 에 이름을 더한다(기존 값과 합집합).
def require_properties(schema; names):
  .components.schemas[schema].required = ((.components.schemas[schema].required // []) + names | unique);

# 1. servers 를 비운다.
#    원본에는 임시 IP 가 박혀 있다. base URL 은 App 이 xcconfig 에서 읽어 런타임에 주입한다.
.servers = []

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
      message: {type: "string", description: "사람이 읽는 실패 설명"}
    }
  }

# 4. operation 별 실패 응답을 더한다.
#    원본은 실패 status 를 설명에만 적어 두어 4xx 가 모두 .undocumented 로 떨어진다.
#    설명에 적힌 status 만 더하고 default 는 쓰지 않는다. default 를 쓰면 프록시의 HTML 502 같은 응답도
#    JSON 디코딩을 시도하다 던진다. 나머지 status 는 .undocumented 로 둔다.
#    보호된 operation 의 401 은 미들웨어가 토큰을 갱신하고 다시 보낸 뒤에도 401 일 때 Repository 에 닿는다.
#    403 TERMS_NOT_AGREED 는 동작이 확인된 getMe·updateNickname 에만 넣는다.
| add_error_responses("login"; {"400": "BAD_REQUEST", "401": "SOCIAL_AUTH_FAILED"})
| add_error_responses("refresh"; {"400": "BAD_REQUEST", "401": "INVALID_TOKEN"})
| add_error_responses("getMe"; {"401": "TOKEN_EXPIRED 또는 INVALID_TOKEN", "403": "TERMS_NOT_AGREED"})
| add_error_responses("updateNickname"; {
    "400": "BAD_REQUEST(빈 닉네임 등)",
    "401": "TOKEN_EXPIRED 또는 INVALID_TOKEN",
    "403": "TERMS_NOT_AGREED",
    "409": "DUPLICATE_NICKNAME"
  })
| add_error_responses("logout"; {"401": "TOKEN_EXPIRED 또는 INVALID_TOKEN"})
| add_error_responses("withdraw"; {"401": "TOKEN_EXPIRED 또는 INVALID_TOKEN"})
| add_error_responses("agree"; {"400": "REQUIRED_TERMS_NOT_AGREED", "401": "TOKEN_EXPIRED 또는 INVALID_TOKEN"})

# 5. 응답 스키마의 required 를 채운다.
#    원본 응답 스키마에 required 가 없어 생성 프로퍼티가 모두 Optional 이 된다.
#    서버가 실제로 필드를 빼면 디코딩이 실패하고 Repository 가 .unavailable 로 올린다(조용히 nil 이 되지 않는다).
| reduce ("TokenResponse", "LoginResponse", "MemberResponse", "TermsResponse") as $schema (.;
    require_properties($schema; .components.schemas[$schema].properties | keys))
#    요청 스키마 Agreement.agreed 도 required 로 맞춘다. 앱은 항상 보낸다.
| require_properties("Agreement"; ["agreed"])
