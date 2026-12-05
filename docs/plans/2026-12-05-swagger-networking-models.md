# Swagger 기반 네트워크 레이어·모델

## 목표

- 서버 Swagger(인증·회원·약관, operation 8개)에서 생성한 클라이언트로 아래가 동작한다.
  - 소셜 로그인 → 토큰 보관, 약관 동의 필요 여부 반환
  - 토큰 재발급(기존 401 갱신 흐름 유지)
  - 로그아웃(서버 무효화 + 로컬 삭제)
  - 회원 탈퇴
  - 내 정보 조회
  - 닉네임 수정
  - 약관 목록 조회
  - 약관 동의
- 서버 명세 원본은 그대로 커밋하고, 결함 보정은 생성 직전 전처리(`jq`)로만 한다. `Scripts/openapi-generate.sh --check` 가 통과한다.
- Domain 에 회원·약관 모델과 Repository 프로토콜, 도메인 에러가 있고, Data 에 구현이 있으며, App 이 조립한다.
- 앱이 임시 서버 `http://3.106.197.202:8080` 으로 요청할 수 있다(ATS 예외 포함).
- `./.claude/scripts/xcbuild.sh build` 와 `test` 가 통과한다.

## 범위 밖

- 카카오·네이버·Apple 로그인 SDK 연동. 이번 작업은 SDK가 준 토큰을 받는 데서 시작한다.
- 로그인·약관 동의·마이페이지 화면과 UseCase. 아직 쓰는 Feature 가 없다.
- 템플릿 items 코드 정리: Domain `Item*`, Persistence `ItemCache`, `CachedItemRepository`, Home, UI 테스트 스텁. 이번에는 네트워크 부분(`RemoteItemRepository`)만 걷어낸다.
- 운영 서버 주소와 HTTPS 전환. 그때 ATS 예외를 되돌린다.
- CI 재개(현재 일시 중지).

## 전제

구현 세션은 이 문서만 읽는다.

### 서버 명세(원본 사실)

- 주소: `http://3.106.197.202:8080/v3/api-docs` (OpenAPI 3.1.0). **임시 주소이며 바뀐다.**
- 공통 규칙(명세 `info.description`):
  - 성공 응답은 래퍼 없이 데이터를 그대로 준다.
  - 실패 응답은 항상 `{ "code": String, "message": String }` 모양이다.
  - 보호된 API는 `Authorization: Bearer {accessToken}` 이 필요하다.

| operationId | 메서드·경로 | 인증 | 요청 | 성공 | 명세 설명에만 있는 실패 code |
|---|---|---|---|---|---|
| `login` | POST /auth/login | 공개 | `LoginRequest` | 200 `LoginResponse` | 400 BAD_REQUEST, 401 SOCIAL_AUTH_FAILED |
| `refresh` | POST /auth/refresh | 공개 | `TokenRefreshRequest` | 200 `TokenResponse` | 401 INVALID_TOKEN → 로그인 화면 |
| `logout` | POST /auth/logout | 보호 | `LogoutRequest` | 204 | (없음) |
| `getMe` | GET /members/me | 보호 | – | 200 `MemberResponse` | 401 TOKEN_EXPIRED(→refresh), 401 INVALID_TOKEN, 403 TERMS_NOT_AGREED |
| `updateNickname` | PATCH /members/me | 보호 | `NicknameUpdateRequest` | 200 `MemberResponse` | 400 BAD_REQUEST(빈 닉네임), 409 DUPLICATE_NICKNAME |
| `withdraw` | DELETE /members/me | 보호 | – | 204 | (없음). 성공하면 앱은 토큰을 지우고 로그인 화면으로 |
| `getTerms` | GET /terms | 공개 | – | 200 `[TermsResponse]` | (없음) |
| `agree` | POST /terms/agreements | 보호 | `TermsAgreementRequest` | 204 | 400 REQUIRED_TERMS_NOT_AGREED |

- `getTerms` 가 공개인지는 원본 명세의 `security` 표기로 판단했다. 원본에 `security` 가 없는 operation 은 `login`, `refresh`, `getTerms` 이다. 구현 중 실제 요청으로 확인한다.
- 스키마(10개):
  - `LoginRequest{provider: KAKAO|NAVER|APPLE, token, authorizationCode: string|null}`. `authorizationCode` 는 Apple 일 때만 보내고, 카카오·네이버는 null 이다.
  - `LoginResponse{accessToken, refreshToken, termsAgreementRequired: bool}`
  - `TokenRefreshRequest{refreshToken}`, `TokenResponse{accessToken, refreshToken}`. refreshToken 은 매번 새로 바뀌므로 저장값을 항상 교체한다.
  - `LogoutRequest{refreshToken}`
  - `MemberResponse{memberId: int64, nickname, provider}`
  - `NicknameUpdateRequest{nickname}`. 길이와 쓸 수 있는 문자는 서버에서도 미정이다.
  - `TermsResponse{termsId: int64, type: SERVICE|PRIVACY|AGE_14|MARKETING, title, version: int32, required: bool, contentUrl: string}`
  - `TermsAgreementRequest{agreements: [Agreement] (minItems 1)}`, `Agreement{termsId (required), agreed: bool}`
- **명세 결함**(전처리 대상):
  1. 200 응답 content type이 `*/*` 다. 생성기는 `application/json` 만 Codable로 만들고, 나머지는 원시 `HTTPBody` 로 넘긴다.
  2. 에러 응답과 `ErrorResponse` 스키마가 없다. 4xx 가 모두 `.undocumented` 로 떨어진다.
  3. 응답 스키마(`TokenResponse`, `LoginResponse`, `MemberResponse`, `TermsResponse`)에 `required` 가 없어서 생성 프로퍼티가 모두 Optional 이 된다.
  4. `servers` 에 IP 가 박혀 있다. base URL 은 런타임 주입이 기존 규칙이다.
  5. `Agreement.agreed` 가 required 가 아니다. 요청 스키마라 그대로 둬도 동작하지만, 함께 required 로 맞춘다.

### 저장소(기존 구조, 이게 기준)

- 생성 경로:
  - `Scripts/openapi-generate.sh`(명세 경로는 14행 `spec=`)가 `Modules/Core/Networking/Sources/Generated/*.generated.swift` 를 만든다.
  - `--check` 는 커밋된 생성물과 명세가 같은지 비교한다.
  - 생성기 1.13.1 은 `mise.toml` 에 고정돼 있다. 설정 파일은 `OpenAPI/openapi-generator-config.yaml`(types+client, `accessModifier: public`, `namingStrategy: idiomatic`)이다.
  - 생성물은 손으로 고치지 않는다(CLAUDE.md 금지 사항).
- 지금의 `Modules/Core/Networking/OpenAPI/openapi.yaml`(120줄)은 템플릿 가정이다(`listItems`, 이메일 `login`, `refreshToken`). 통째로 대체한다.
- `jq` 는 `/usr/bin/jq` 에 있다(macOS 기본 제공). 생성기 입력은 JSON 도 된다(YAML 파서가 JSON 을 읽는다). 구현 중 확인한다.
- 미들웨어 순서는 RequestID → Logging → Retry → Auth → transport 다(`APIClientFactory.swift:13`).
  - `AuthMiddleware` 는 보호된 operation 에 Bearer 를 붙인다. 401 이면 `AuthSession.refreshedAccessToken` 으로 한 번 갱신하고 한 번 다시 보낸다.
  - 공개 operation 은 `PublicOperation.ids`(`Networking/Sources/Middleware/PublicOperation.swift:12`, 지금 `login`, `refreshToken`)로 거른다.
  - 동시 refresh 병합과 세대 관리는 `AuthSession`(actor)이 이미 한다.
- `APIClientFactory.refreshTokens(using:refreshToken:)`(`APIClientFactory.swift:75-89`)는 `client.refreshToken` 과 응답 case 에 고정돼 있다.
  - 400/401 → `AuthenticationError.sessionExpired`(토큰 삭제)
  - 그 밖 → `refreshFailed`(토큰 유지)
  - 이 동작은 `APIClientFactoryTests` 가 고정하고 있으며, 그대로 유지한다.
- `RemoteAuthRepository`(`Data/Sources/RemoteAuthRepository.swift:28-69`)
  - `signIn(email:password:)` 이 `client.login` 을 부른다.
  - `signOut()` 은 서버 호출 없이 `session.signOut()` 만 한다.
  - 보고 규칙: 생성 클라이언트 호출의 `catch` 에서만 `reporter.reportNetworkFailure(error)` 를 부른다. 서버가 돌려준 응답(`.undocumented` 포함)은 보고하지 않는다.
  - 새 Repository 도 이 규칙을 따른다.
- Domain
  - `AuthRepository`(`Domain/Sources/AuthRepository.swift:11-19`)
  - `AuthError{invalidCredentials, unavailable}`(`AuthError.swift:10-15`)
  - `SessionStatus`
  - 스텁은 `Domain/Testing/Sources/StubAuthRepository.swift` 에 있다.
  - Domain 은 Foundation 만 쓴다. 생성 타입(`Components.Schemas.*`)은 Data 밖으로 올리지 않는다(견본: `Components.Schemas.Item+Domain.swift`).
- Auth
  - `SessionManaging`(`Auth/Sources/SessionManaging.swift:9-14`): `signIn(with:)`, `signOut()`, `states()`
  - `AuthSession.signOut()`(`AuthSession.swift:140`)은 서버를 부르지 않는다.
  - 지금은 refresh token 을 바깥에서 읽을 방법이 없다. 로그아웃 요청 body 에 필요하다.
- `APIProtocol` 을 채택한 스텁이 두 곳에 있다. 명세가 바뀌면 컴파일이 깨지므로 operation 8개 메서드를 모두 갖춰야 한다.
  - `Data/Tests/StubAPI.swift`
  - `Networking/Tests/APIClientFactoryTests.swift:77-95`(`StubRefreshAPI`)
- `AuthMiddlewareTests.swift:68` 은 공개 operation 인자로 `["login", "refreshToken"]` 을 쓴다. `LoggingMiddlewareTests` 와 `AuthMiddlewareTests` 의 `"listItems"` 는 임의 문자열이라 그대로 둬도 된다.
- 조립:
  - `App/Sources/DI/AppContainer.swift:85-94` 에서 `CachedItemRepository(remote: RemoteItemRepository(...))` 와 `RemoteAuthRepository` 를 만든다.
  - `startClearingItemCache` 가 세션 상태 스트림으로 항목 캐시를 비운다. 이 흐름은 유지한다.
- 환경:
  - `API_BASE_URL` 은 `Configurations/{Debug,Staging,Release}.xcconfig`(41/41/37행, `https:/$()/…example.com`)에서 Info.plist(`Settings+Common.swift:84`)를 거쳐 `AppConfiguration`(`App/Sources/DI/AppConfiguration.swift`)으로 들어간다.
  - Info.plist 추가 키는 `App/Project.swift:76` `additionalInfoPlist` 에 넣는다. 앱 타깃에만 들어가고, 구성별로 나누는 방법은 없다.
- 규약: `.claude/rules/swift.md`
  - `!` 금지, 리터럴은 `enum` 네임스페이스로 모은다, `@unchecked Sendable` 금지, 도메인별 typed throws, 타입당 한 파일.
- 규약: `.claude/rules/tests.md`
  - Swift Testing, 이름은 `동작_조건_기대결과`, 네트워크 의존 금지.

### 쓰기로 한 API

- 이미 있는 `swift-openapi-runtime` 1.12.1, `swift-openapi-urlsession` 1.3.1, 생성기 1.13.1. 새 의존성은 없다. 모두 iOS 17 최소 지원 버전을 충족하므로 폴백은 필요 없다.
- ATS:
  - `NSAppTransportSecurity > NSExceptionDomains > "3.106.197.202" > NSExceptionAllowsInsecureHTTPLoads = true` 를 쓴다.
  - 플랫폼 조사에 따르면 IP 키는 iOS 17부터 지원한다(https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsexceptiondomains).
  - 구현 중 실제 요청으로 확인한다. 안 되면 임시로 `NSAllowsArbitraryLoads = true` 로 바꾼다(사용자 결정: 임시이므로 범위 무관).

### 알려진 함정

- 생성기는 OpenAPI `security` 를 해석하지 않는다. 공개 여부는 `PublicOperation.ids` 가 유일한 근거다. 빠뜨리면 로그인 실패(401)가 토큰 갱신을 일으킨다.
- 로그아웃은 보호된 operation 이다. access token 이 만료돼 있으면 미들웨어가 refresh 를 하는데, 이때 refresh token 이 새로 바뀐다(rotation). 그러면 이미 만들어 둔 body 의 refresh token 은 옛 값이 된다. 그래서 로그아웃 서버 호출은 최선을 다하는 시도로만 취급하고, 로컬 삭제는 결과와 관계없이 한다.
- 응답에 `required` 를 넣었는데 서버가 실제로 필드를 빼면 디코딩이 실패한다. 생성 코드는 이를 `ClientError` 로 던지고, `catch` 에서 `.unavailable` 과 보고로 처리된다. 조용히 nil 이 되지는 않는다.
- 서버가 enum 에 새 값을 보내면 그 응답 전체의 디코딩이 실패한다. 예: 약관 `type` 에 새 종류가 추가된 경우. 위험 요소 표 참고.
- 4xx 를 명세에 넣으면 그 status 는 `.undocumented` 대신 이름 있는 case 로 온다. 이름은 `idiomatic` 이름 전략을 따르며, 예상은 `.badRequest`, `.unauthorized`, `.forbidden`, `.conflict` 다. 정확한 case 이름은 생성 후 확인한다.

## 결정 사항

| 결정 | 선택 | 이유 |
|---|---|---|
| 접근법 | 기존 swift-openapi-generator 생성 클라이언트 + 미들웨어 유지 | 인증·재시도·refresh 병합·로깅이 이미 구현·테스트돼 있다. 손으로 짠 URLSession 은 서버와 어긋날 위험만 늘린다 |
| 템플릿 예시 | 명세는 새 Swagger 로 완전 대체한다. items 는 네트워크 부분(`RemoteItemRepository`, 매핑, 테스트)만 지운다 | 사용자 결정. Home 과 캐시는 여행 기능을 만들 때 정리한다 |
| Home 의 데이터 출처 | App 에 `PlaceholderItemRepository`(빈 배열 반환)를 두고 `CachedItemRepository` 의 remote 로 넣는다 | 캐시 비우기 연결과 UI 테스트 스텁(`-UITestStubItems`)을 건드리지 않고 컴파일과 동작을 유지한다 |
| 명세 결함 | 우리 쪽 전처리. 원본 `server-openapi.json` 을 커밋하고 `openapi-patch.jq` 를 생성 직전에 적용한다 | 사용자 결정. 원본과 보정을 나눠 두면 서버 명세 갱신이 "다시 받기 → 생성" 한 번으로 끝나고, 보정 내역이 한 파일에 보인다 |
| 전처리 도구 | `jq`(시스템 기본) | JSON 원본을 그대로 다룬다. yq·Python 의존성을 늘리지 않는다 |
| 에러 응답 표기 | 설명에 적힌 status 만 operation 별로 `ErrorResponse` 와 함께 추가한다. `default` 는 쓰지 않는다 | `default` 를 쓰면 프록시의 HTML 502 같은 응답도 JSON 디코딩을 시도하다 던진다. 명시한 status 만 이름 있는 case 로 받고 나머지는 `.undocumented` 로 둔다 |
| 403 TERMS_NOT_AGREED 를 넣을 operation | `getMe`, `updateNickname` | 명세가 "다른 API가 막힌다"고만 한다. logout·withdraw·agree 의 동작은 확인되지 않았으므로 넣지 않는다(→ `.undocumented` → `.unavailable`) |
| 에러 분기 기준 | HTTP status. `code` 는 디코딩만 하고 분기에 쓰지 않는다 | 지금 명세는 status 하나에 code 하나다. 401 의 TOKEN_EXPIRED 와 INVALID_TOKEN 은 미들웨어가 같은 방식(갱신 시도)으로 다룬다. status 하나에 code 가 여럿이 되면 그때 code 분기를 더한다 |
| refresh 실패 매핑 | 400/401 → `sessionExpired`, 그 외 → `refreshFailed`. 기존 동작 유지 | 기존 테스트가 고정한 계약이다. 전처리에서 refresh 에 400·401 을 둘 다 넣는다 |
| 로그인 입력 모델 | Domain `SocialCredential` enum: `.kakao(accessToken:)`, `.naver(accessToken:)`, `.apple(identityToken:authorizationCode:)` | "Apple 만 authorizationCode" 라는 규칙을 타입으로 강제한다 |
| 로그인 결과 | `signIn(with:) async throws(AuthError) -> SignInResult`. `SignInResult` 는 `.completed`, `.termsAgreementRequired` | 서버의 `termsAgreementRequired` 를 화면 분기에 그대로 쓴다 |
| 탈퇴 위치 | `AuthRepository.withdraw()` | 세션(`SessionManaging`)을 끝내야 하므로 세션을 가진 쪽에 둔다. `MemberRepository` 는 세션을 모르게 둔다 |
| 로그아웃 실패 처리 | 서버 호출 결과와 관계없이 로컬 세션을 삭제한다. 전송 실패는 보고한다 | 사용자가 로그아웃을 눌렀는데 남아 있으면 안 된다. 서버 토큰은 만료로 정리된다 |
| 탈퇴 실패 처리 | 서버가 성공(204)해야 로컬을 삭제한다. 실패하면 `.unavailable` 을 던지고 세션을 유지한다 | 계정이 남아 있는데 로그아웃만 되면 사용자가 탈퇴된 줄 안다 |
| refresh token 읽기 | `SessionManaging` 에 `currentRefreshToken() async throws -> String?` 를 추가한다 | 로그아웃 body 에 필요하다. 토큰 저장과 세대 관리는 `AuthSession` 밖으로 내지 않는다 |
| UseCase | 만들지 않는다. Repository 프로토콜까지만 | 쓰는 Feature 가 아직 없다 |
| 서버 주소 | 세 xcconfig 의 `API_BASE_URL` 을 모두 임시 주소로 바꾼다 | 지금 값(example.com)은 동작하지 않는 자리표시자다. 서버가 하나뿐이고 임시다 |
| ATS 예외 | `additionalInfoPlist` 에 IP 예외 하나를 둔다(모든 구성) | 사용자 결정(임시, 되돌릴 예정). 구성별 분기 장치가 없다 |

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고, 커밋 하나 분량이다. 브랜치는 `develop` 에서 딴다(예: `feature/swagger-networking`).

### 1. 템플릿 items 의 네트워크 부분 걷어내기

- 파일:
  - 삭제: `Modules/Core/Data/Sources/RemoteItemRepository.swift`, `Modules/Core/Data/Sources/Components.Schemas.Item+Domain.swift`, `Modules/Core/Data/Tests/RemoteItemRepositoryTests.swift`
  - 추가: `App/Sources/DI/PlaceholderItemRepository.swift`
  - 수정: `App/Sources/DI/AppContainer.swift`
- 변경:
  - `PlaceholderItemRepository: ItemRepository` 는 `[]` 를 돌려주며, 모든 빌드에 들어간다. 문서 주석에 "여행 API 가 생기면 교체" 를 남긴다.
  - `AppContainer` 의 `remote:` 를 이것으로 바꾼다. 타입 목록 주석(19행)에서 `RemoteItemRepository` 를 뺀다.
  - `StubAPI` 의 `listItems` 결과 주입은 다음 단계에서 명세와 함께 바뀌므로 이번에는 그대로 둔다. 컴파일에 필요하면 남긴다.
  - 주석에서 `RemoteItemRepository` 를 가리키는 곳을 고친다: `RemoteAuthRepository.swift:16`, `CachedItemRepository.swift:10`, `ItemRepository.swift:8`. 보고 규칙의 견본은 `RemoteAuthRepository` 로 바꾼다.
- 검증:
  - `xcbuild.sh build` 와 `test` 통과
  - `grep -rn RemoteItemRepository --include='*.swift' App Modules` 결과가 비어 있다.

### 2. 서버 명세 스냅샷과 전처리 도입

- 파일:
  - 추가: `Scripts/openapi-fetch.sh`, `Modules/Core/Networking/OpenAPI/server-openapi.json`, `Modules/Core/Networking/OpenAPI/openapi-patch.jq`
- 변경:
  - `openapi-fetch.sh <spec-url>`
    - URL 은 인자로 받는다. 임시 주소를 스크립트에 박지 않는다.
    - `curl -fsS` 로 받아 `jq -S .` 로 키를 정렬해 `server-openapi.json` 에 저장한다. 서버가 키 순서만 바꾼 경우의 diff 를 줄인다.
  - `openapi-patch.jq` 는 순서대로 다음을 한다. 각 블록에 무엇을 왜 고치는지 주석을 단다.
    1. `.servers = []`
    2. 모든 `responses.*.content` 의 `"*/*"` 키를 `"application/json"` 으로 바꾼다.
    3. `components.schemas.ErrorResponse = {type: object, required: [code, message], properties: {code: string, message: string}}` 를 추가한다.
    4. operation 별 에러 응답(`description` + `application/json` `ErrorResponse`)을 추가한다.
       - `login`: 400, 401
       - `refresh`: 400, 401
       - `getMe`: 401, 403
       - `updateNickname`: 400, 401, 403, 409
       - `logout`: 401
       - `withdraw`: 401
       - `agree`: 400, 401
       - 보호된 operation 의 401 은 미들웨어가 갱신한 뒤에도 401 일 때 Repository 에 도달한다.
    5. `TokenResponse`, `LoginResponse`, `MemberResponse`, `TermsResponse` 의 `required` 를 모든 프로퍼티로 채운다. `Agreement.required` 에 `agreed` 를 더한다.
    6. 원본에 이미 있는 키는 덮어쓰지 않도록 `+=`·`//` 를 쓴다. 서버가 보정을 반영하면 자연히 무해해진다.
  - 이 단계에서는 생성 입력을 아직 바꾸지 않는다. 생성물은 그대로다.
- 검증:
  - `jq -f openapi-patch.jq server-openapi.json` 출력에 `*/*` 가 없다.
  - 위 operation 별 status 가 있다.
  - 네 응답 스키마에 `required` 가 있다.
  - 출력을 임시 폴더에서 `mise exec -- swift-openapi-generator generate` 에 넣어 에러 없이 생성되는지 본다(커밋하지 않음).
  - `type: ["string","null"]`(`authorizationCode`)이 Optional `String` 으로 생성되는지 확인한다.

### 3. 생성 입력 교체 + 소셜 로그인·토큰 재발급 이관

명세를 바꾸면 기존 operation(`listItems`, `login(email,password)`, `refreshToken`)이 한꺼번에 사라진다. 그래서 컴파일을 되살리는 최소 변경을 한 커밋에 묶는다.

- 파일:
  - `Scripts/openapi-generate.sh`
  - 삭제: `Modules/Core/Networking/OpenAPI/openapi.yaml`
  - `Modules/Core/Networking/Sources/Generated/*`(스크립트로 재생성)
  - `Networking/Sources/Middleware/PublicOperation.swift`, `Networking/Sources/APIClientFactory.swift`
  - `Networking/Tests/APIClientFactoryTests.swift`, `Networking/Tests/AuthMiddlewareTests.swift`
  - Domain: `AuthRepository.swift`, `AuthError.swift`. 신규 `SocialCredential.swift`, `SocialProvider.swift`, `SignInResult.swift`
  - `Domain/Testing/Sources/StubAuthRepository.swift`
  - Data: `RemoteAuthRepository.swift`, 신규 `SocialCredential+LoginRequest.swift`
  - `Data/Tests/StubAPI.swift`, `Data/Tests/RemoteAuthRepositoryTests.swift`
- 변경:
  - `openapi-generate.sh`
    - `spec=` 을 `server-openapi.json` 으로 바꾸고 `patch=` 를 추가한다.
    - `jq -f "$patch" "$spec" > "$tmp/openapi.json"` 을 만든 뒤 그 파일로 생성한다. `--check` 도 같은 경로를 탄다.
    - `jq` 가 없으면 `die` 한다.
  - 생성기 설정 주석과 README 의 "임시 명세" 문구를 고친다.
  - `PublicOperation.ids = ["login", "refresh", "getTerms"]`. 파일 주석의 명세 경로도 고친다.
  - `refreshTokens`: `client.refresh(body: .json(.init(refreshToken:)))`
    - `.ok` → `AuthTokens`
    - `.unauthorized`, `.badRequest` → `sessionExpired`
    - `.undocumented` → `refreshFailed`
  - Domain
    - `SocialProvider{kakao, naver, apple}`
    - `SocialCredential`(결정 사항의 enum)
    - `SignInResult{completed, termsAgreementRequired}`
    - `AuthError`: `invalidCredentials` 를 `socialAuthenticationFailed`(401 SOCIAL_AUTH_FAILED)로 바꾼다. `unavailable` 은 유지한다.
    - `AuthRepository.signIn(with: SocialCredential) async throws(AuthError) -> SignInResult`
  - Data `RemoteAuthRepository.signIn`
    - `client.login(body: .json(credential.loginRequest))`
    - `.ok` → 토큰 보관 → `termsAgreementRequired` 로 결과를 정한다.
    - `.unauthorized` → `.socialAuthenticationFailed`
    - `.badRequest`, `.undocumented` → `.unavailable`
    - `catch` → 보고 + `.unavailable`
    - provider 값 매핑은 `SocialCredential+LoginRequest.swift` 의 `extension` 에 둔다.
  - `StubAPI`·`StubRefreshAPI` 는 새 `APIProtocol` 의 8개 메서드를 갖춘다. 기존처럼 결과를 주입하지 않은 operation 은 `Issue.record` 후 throw 한다. `StubAuthRepository` 는 새 시그니처를 따른다.
- 검증:
  - `Scripts/openapi-generate.sh --check` 통과
  - `xcbuild.sh build`·`test` 통과
  - `grep -rn "openapi.yaml\|refreshToken(\|signIn(email" App Modules Scripts README.md` 결과가 비어 있다. `refreshToken:` 라벨은 제외한다.

### 4. 로그아웃(서버 무효화)과 회원 탈퇴

- 파일:
  - Auth: `SessionManaging.swift`, `AuthSession.swift`, `Auth/Tests/*`(AuthSession 테스트 파일)
  - Domain: `AuthRepository.swift`. `StubAuthRepository.swift`
  - Data: `RemoteAuthRepository.swift`, `RemoteAuthRepositoryTests.swift`, `StubAPI.swift`
- 변경:
  - `SessionManaging.currentRefreshToken() async throws -> String?`
    - `AuthSession` 구현은 `currentAccessToken()` 과 같은 경로(`unsaved` 우선 → 저장소)로 읽는다.
    - 로그아웃 중이거나 만료 후면 `nil` 이다.
  - `RemoteAuthRepository.signOut()`
    1. refresh token 을 읽는다. 읽기에 실패하거나 nil 이면 서버 호출을 건너뛴다.
    2. `client.logout(body:)` 를 호출한다. 전송 실패는 보고만 하고, 응답 status 는 무시한다. 무시해도 되는 이유를 주석으로 남긴다.
    3. 결과와 관계없이 `session.signOut()` 을 호출한다. 이 실패만 `.unavailable` 로 던진다(기존과 같음).
  - `AuthRepository.withdraw() async throws(AuthError)`
    - `.noContent` → `session.signOut()` → 성공
    - `.unauthorized`·`.undocumented` → `.unavailable`
    - `catch` → 보고 + `.unavailable`
    - 실패 시 세션은 유지한다.
  - `AuthRepository` 문서 주석의 "서버 호출은 없다" 를 고친다.
- 검증:
  - 추가 테스트 통과(테스트 전략 참고)
  - `AppContainerItemCacheInvalidationTests` 가 그대로 통과한다. 로그아웃·탈퇴는 모두 `session.signOut()` 을 거치므로 `.signedOut` 이 방송된다.

### 5. 회원(내 정보·닉네임)

- 파일:
  - Domain 신규: `Member.swift`, `MemberError.swift`, `MemberRepository.swift`
  - DomainTesting 신규: `StubMemberRepository.swift`, `Member+Fixtures.swift`
  - Data 신규: `RemoteMemberRepository.swift`, `Components.Schemas.MemberResponse+Domain.swift`, `Components.Schemas.MemberResponse.ProviderPayload+Domain.swift`(생성 타입 이름은 구현 중 확인)
  - `StubAPI.swift`, 신규 `RemoteMemberRepositoryTests.swift`
  - App: `AppContainer.swift`
- 변경:
  - `Member{id: Int64, nickname: String, provider: SocialProvider}`
  - `MemberError{termsNotAgreed, duplicateNickname, invalidNickname, unavailable}`
  - `MemberRepository`: `fetchMe() async throws(MemberError) -> Member`, `updateNickname(_:) async throws(MemberError) -> Member`
  - 매핑
    - `getMe`: `.ok` → `Member`, `.forbidden` → `.termsNotAgreed`, `.unauthorized`·`.undocumented` → `.unavailable`
    - `updateNickname`: 위에 더해 `.conflict` → `.duplicateNickname`, `.badRequest` → `.invalidNickname`
    - `catch` → 보고 + `.unavailable`
  - `AppContainer` 에 `let memberRepository: any MemberRepository` 를 추가한다.
- 검증: 추가 테스트 통과, `build`·`test` 통과

### 6. 약관(목록·동의)

- 파일:
  - Domain 신규: `Terms.swift`, `TermsKind.swift`, `TermsAgreement.swift`, `TermsError.swift`, `TermsRepository.swift`
  - DomainTesting 신규: `StubTermsRepository.swift`, `Terms+Fixtures.swift`
  - Data 신규: `RemoteTermsRepository.swift`, `Components.Schemas.TermsResponse+Domain.swift`, `RemoteTermsRepositoryTests.swift`
  - `StubAPI.swift`, `AppContainer.swift`
- 변경:
  - `Terms{id: Int64, kind: TermsKind, title: String, version: Int, isRequired: Bool, contentURL: URL}`
  - `TermsKind{service, privacy, age14, marketing}`
  - `TermsAgreement{termsID: Int64, agreed: Bool}`
  - `TermsError{requiredTermsNotAgreed, invalidData, unavailable}`
  - `TermsRepository`: `fetchTerms() async throws(TermsError) -> [Terms]`, `agree(_ agreements: [TermsAgreement]) async throws(TermsError)`
  - 매핑
    - `getTerms`: `.ok` → 변환
      - `contentUrl` 이 http(s) 스킴과 host 가 있는 절대 주소가 아니면 `.invalidData` 를 던진다(`URL(string:)` 만으로는 상대 경로 등이 통과한다. 결정 기록 D3 참고). 조용히 빼지 않는다. 필수 약관을 숨기면 동의 흐름이 깨진다.
      - `.undocumented` → `.unavailable`
    - `agree`: `.noContent` → 성공, `.badRequest` → `.requiredTermsNotAgreed`, `.unauthorized`·`.undocumented` → `.unavailable`
    - 빈 배열 입력은 서버 `minItems 1` 위반이다. 호출 전에 `preconditionFailure` 를 쓰지 않고 그대로 보낸다. 서버의 400 이 `.requiredTermsNotAgreed` 로 온다(구현 중 확인).
  - `AppContainer` 에 `let termsRepository: any TermsRepository` 를 추가한다.
- 검증: 추가 테스트 통과, `build`·`test` 통과

### 7. 임시 서버 주소와 ATS 예외

- 파일: `Configurations/Debug.xcconfig:41`, `Staging.xcconfig:41`, `Release.xcconfig:37`, `App/Project.swift:76`
- 변경:
  - `API_BASE_URL = http:/$()/3.106.197.202:8080`(세 곳)
  - `additionalInfoPlist` 에 `NSAppTransportSecurity: [NSExceptionDomains: ["3.106.197.202": [NSExceptionAllowsInsecureHTTPLoads: true]]]` 를 추가한다.
  - 주석 "임시 서버. 도메인·HTTPS 가 정해지면 이 키와 xcconfig 값을 되돌린다" 를 남긴다.
  - `tuist generate` 가 필요하면 실행한다.
- 검증:
  - `build` 후 빌드된 앱의 Info.plist 를 `plutil -p` 로 열어 `NSAppTransportSecurity` 와 `API_BASE_URL` 을 확인한다.
  - 공개 API(`getTerms`)가 실제로 성공하는지는 호출하는 화면이 없으므로 구현 중 확인한다. 예: 시뮬레이터 앱 시작 시 DEBUG 전용 임시 호출로 로그를 확인하고 커밋하지 않는다. 확인하지 못하면 결과 보고에 남긴다.

### 8. 문서 정리

- 파일: `Modules/Core/Networking/README.md`, `README.md`(102·162·251·350·367-372행 부근), `Modules/Core/Diagnostics/README.md`(47·131행)
- 변경:
  - 명세 갱신 절차를 고친다: `openapi-fetch.sh <url>` → `openapi-generate.sh` → `tuist generate` → `PublicOperation` 갱신 → Data 매핑 → 원본·생성물 함께 커밋.
  - 보정 규칙(`openapi-patch.jq`)이 무엇을 왜 고치는지 적는다.
  - 견본을 `RemoteItemRepository` 에서 `RemoteMemberRepository` 로 바꾼다.
  - 임시 서버와 ATS 예외를 되돌리는 위치를 적는다.
- 검증: `grep -rn "RemoteItemRepository\|openapi.yaml" --include='*.md' . | grep -v docs/plans` 결과가 비어 있다.

## 테스트 전략

새 테스트는 Swift Testing 으로 쓴다. 모두 `StubAPI`·스텁 세션으로 돌리고 네트워크를 쓰지 않는다.

- `APIClientFactoryTests`(수정): 새 `refresh` operation 으로 기존 케이스를 그대로 옮긴다.
  - ok → 토큰
  - 400·401 → `sessionExpired`
  - undocumented → `refreshFailed`
- `AuthMiddlewareTests`(수정): 공개 operation 인자를 `["login", "refresh", "getTerms"]` 로 바꾼다.
- `RemoteAuthRepositoryTests`(수정·추가)
  - `signIn_ok_termsRequired_returnsTermsAgreementRequired` / `signIn_ok_termsNotRequired_returnsCompleted`
  - `signIn_ok_storesTokensInSession`
  - `signIn_unauthorized_throwsSocialAuthenticationFailed`
  - `signIn_badRequestOrUndocumented_throwsUnavailable`
  - `signIn_transportFailure_reportsAndThrowsUnavailable`
  - `signIn_apple_sendsAuthorizationCode` / `signIn_kakao_sendsNilAuthorizationCode`: 요청 body 를 기록하는 스텁으로 확인한다.
  - `signOut_serverSucceeds_clearsSession`
  - `signOut_serverFails_stillClearsSession`
  - `signOut_noRefreshToken_skipsServerAndClearsSession`
  - `signOut_transportFailure_reports`
  - `withdraw_noContent_clearsSession`
  - `withdraw_failure_keepsSessionAndThrowsUnavailable`
- `AuthSession` 테스트(추가)
  - `currentRefreshToken_signedIn_returnsStoredToken`
  - `currentRefreshToken_afterSignOut_returnsNil`
  - `currentRefreshToken_unsavedRefresh_returnsUnsavedToken`
- `RemoteMemberRepositoryTests`(신규)
  - getMe: ok 매핑, forbidden → termsNotAgreed, unauthorized → unavailable, 전송 실패 → 보고 + unavailable
  - updateNickname: conflict → duplicateNickname, badRequest → invalidNickname
- `RemoteTermsRepositoryTests`(신규)
  - getTerms: 매핑(종류 4개, URL), 잘못된 URL → invalidData, undocumented → unavailable
  - agree: noContent → 성공, badRequest → requiredTermsNotAgreed, 전송 실패 → 보고 + unavailable
- 삭제: `RemoteItemRepositoryTests`. 보고 규칙 검증은 위 새 Repository 테스트의 "전송 실패 → 보고" 케이스가 이어받는다. 삭제 전에 원본의 보고 관련 케이스(취소는 보고하지 않음 등)를 확인하고 같은 분기를 새 테스트 하나 이상에 옮긴다.
- 그대로 통과해야 하는 것: `AppContainerItemCacheInvalidationTests`, `AppContainerItemRepositoryTests`, `CachedItemRepositoryTests`, `HomeViewModelTests`, UI 테스트(`-UITestStubItems`).

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 생성기가 OpenAPI 3.1 `type: [string, null]` 이나 JSON 입력을 예상과 다르게 처리 | 낮음 | 2단계 검증에서 임시 생성으로 먼저 확인한다. 안 되면 jq 로 `nullable` 형태로 바꾼다 |
| 서버가 실제로는 응답 필드를 빼서 `required` 보정이 디코딩 실패를 일으킴 | 중간 | 실패는 `.unavailable` 과 진단 보고로 드러난다. 해당 필드만 required 에서 빼고 Data 매핑에서 기본값을 정한다 |
| enum 에 새 값이 추가되면 응답 전체의 디코딩 실패(약관 `type`, `provider`) | 중간 | 이번에는 명세대로 둔다. 실제로 생기면 jq 로 해당 enum 을 string 으로 풀고 Data 에서 미지 값을 처리한다 |
| 로그아웃 중 access 만료 → refresh rotation → body 의 refresh token 이 옛 값 | 중간 | 로컬 삭제는 항상 한다. 서버에 남는 토큰은 만료로 정리된다. 필요하면 서버에 "access token 기준 로그아웃" 을 요청한다 |
| 약관 동의 전 logout·withdraw 가 403 을 돌려줌 | 낮음 | `.undocumented` → logout 은 무시, withdraw 는 `.unavailable` 이다. 확인되면 전처리에 403 을 추가한다 |
| IP 대상 `NSExceptionDomains` 가 동작하지 않음 | 낮음~중간 | 임시로 `NSAllowsArbitraryLoads` 로 바꾼다(사용자 결정: 임시이므로 범위 무관) |
| Release 빌드에도 HTTP 예외와 임시 IP 가 들어감 | 확실 | 의도된 임시 상태다. 배포 전 되돌림을 8단계 문서와 Project.swift 주석에 남긴다 |
| 서버 명세가 바뀌어 보정이 어긋남(예: `*/*` 가 고쳐짐) | 높음(좋은 쪽) | jq 보정은 덮어쓰지 않는 방식이라 무해해진다. 재생성 후 `--check` 와 테스트로 확인한다 |
| `AuthError.invalidCredentials` 이름 변경으로 알려지지 않은 사용처가 깨짐 | 낮음 | 조사상 사용처는 Domain·DomainTesting·Data 테스트뿐이다. 컴파일러가 잡는다 |

## 롤백

- 단계마다 커밋이 하나이므로 `git revert <커밋>` 으로 역순으로 되돌린다.
- 3단계를 되돌리면 `openapi.yaml` 과 이전 생성물이 함께 돌아온다. 원본과 생성물을 같은 커밋에 넣는 이유다.
- 7단계(주소·ATS)는 다른 단계와 독립적이라 단독으로 되돌릴 수 있다.
- 1단계를 되돌리면 `RemoteItemRepository` 가 돌아오지만, 3단계 이후의 명세에는 `listItems` 가 없어 컴파일되지 않는다. 그래서 1단계는 3단계보다 먼저 되돌리지 않는다.
