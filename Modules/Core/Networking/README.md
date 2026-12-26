# Networking

서버 OpenAPI 명세(`OpenAPI/server-openapi.json`)에서 생성한 API 클라이언트와, 그 위에서 인증·재시도·로그를 처리하는 미들웨어를 제공한다.

> 원본 명세는 서버에서 받은 그대로 두고, 결함 보정은 생성 직전에 `OpenAPI/openapi-patch.jq` 가 한다.

## 특징

- **명세 주도**: 명세를 고치고 스크립트를 돌리면 `APIProtocol`, 요청·응답 타입이 다시 만들어진다. 명세와 코드가 어긋나면 컴파일 단계에서 드러난다.
- **자동 인증**: 공개 operation 을 뺀 모든 요청에 `Authorization: Bearer <access token>` 이 붙는다.
- **토큰 갱신**: 401 을 받으면 refresh token 으로 한 번 갱신하고 원 요청을 한 번 다시 보낸다. 동시에 401 이 여러 개 와도 refresh 호출은 한 번이다.
  요청을 보낸 뒤 로그인·로그아웃으로 세션이 바뀌었으면 갱신하지 않고 `AuthenticationError.sessionExpired` 로 끝난다.
  한 번만 읽을 수 있는 body 의 요청은 다시 보낼 수 없어 401 응답을 그대로 돌려준다.
- **세션 만료 알림**: refresh 가 400/401 로 거절되면 토큰을 지우고 `AuthSession.states()` 에 `.expired` 를 한 번 보낸다. 네트워크 문제로 refresh 가 실패하면 토큰은 유지한다.
- **재시도**: 멱등 요청(GET/HEAD/PUT/DELETE)은 연결 끊김·호스트 연결 실패·502/503 에서 최대 2회(0.5초, 1초 뒤) 다시 보낸다. 타임아웃과 504, 취소는 다시 보내지 않는다.
- **request ID**: 모든 요청에 `X-Request-ID` 헤더(UUID)가 붙는다. 요청 로그에도 `rid=<id>` 로 같은 값이 찍혀 서버 로그와 이을 수 있다.
- **안전한 로그**: `os.Logger` 로 method, operation ID, status, 소요 시간, request ID 만 남긴다. 그 밖의 헤더·토큰·바디는 남기지 않는다.

토큰 모델·저장소·갱신·세션 상태는 Auth 모듈에 있다. 이 모듈은 Auth 의 public API(`AuthSession`)만 써서 헤더를 붙이고 401 갱신을 맡긴다.
자세한 규칙은 [`Modules/Core/Auth/README.md`](../Auth/README.md).

## 구성

| 위치 | 내용 |
|---|---|
| `OpenAPI/` | 명세와 생성기 설정 |
| `Sources/Generated/` | 생성물(`APIProtocol`, `Client`, `Components`, `Operations`). 손으로 고치지 않는다 |
| `Sources/APIClientFactory.swift` | 클라이언트 조립. App 만 호출한다 |
| `Sources/NetworkDefaults.swift` | 타임아웃, 재시도 횟수 등 기본값 |
| `Sources/Middleware/` | `RequestIDMiddleware`, `LoggingMiddleware`, `RetryMiddleware`, `AuthMiddleware`, `PublicOperation` |
| `Sources/Diagnostics/` | `NetworkFailure`(에러 요약과 보고 대상 판정), `NetworkActivityObserving`, `NetworkRequestRecord`(요청 요약 알림). 진단 전체 구조는 [`Modules/Core/Diagnostics/README.md`](../Diagnostics/README.md) |
| `Testing/Sources/` | `RecordingNetworkActivityObserver` (테스트용) |

의존 방향: App → Data → Networking → Auth. Data 는 `APIProtocol` 에만 의존하고, Feature 는 이 모듈을 모른다.

## 사용법

### 조립 (App)

`URLSession` 과 `AuthSession` 은 앱 수명 동안 하나씩만 만들어 둔다. `AuthSession` 은 미들웨어와 `RemoteAuthRepository` 가 함께 쓴다.

```swift
let session = APIClientFactory.makeSession()
let authSession = AuthSession(
    store: KeychainTokenStore(service: bundleIdentifier),
    refresh: APIClientFactory.makeTokenRefresh(   // Auth 미들웨어 없는 refresh 전용 클라이언트
        baseURL: configuration.apiBaseURL,
        session: session,
        logSubsystem: bundleIdentifier,
        activityObserver: breadcrumbAdapter
    ),
    logger: sessionLogger                         // 세션 만료, 저장소 실패
)
let client = APIClientFactory.make(
    baseURL: configuration.apiBaseURL,
    session: session,
    tokenProvider: authSession,
    logSubsystem: bundleIdentifier,
    activityObserver: breadcrumbAdapter            // 요청이 끝날 때마다 요약을 받는다
)
let memberRepository = RemoteMemberRepository(client: client, reporter: diagnosticReporter)
let authRepository = RemoteAuthRepository(client: client, session: authSession, reporter: diagnosticReporter)
```

### 호출 (Data)

생성된 메서드는 응답 상태별 case 를 가진 `Output` 을 돌려준다. 생성 타입은 Data 안에서 도메인 모델로 바꾸고 위로 올리지 않는다.

```swift
public func fetchMe() async throws(MemberError) -> Member {
    let output: Operations.GetMe.Output
    do {
        output = try await client.getMe()
    } catch {
        reporter.reportNetworkFailure(error)
        throw .unavailable          // 전송 실패, 디코딩 실패, 세션 만료
    }
    switch output {
    case let .ok(ok):
        guard let response = try? ok.body.json else {
            throw .unavailable      // 본문이 JSON 이 아닐 때(지금 명세에서는 일어나지 않음)
        }
        return response.toDomain()
    case .forbidden:
        throw .termsNotAgreed
    case .unauthorized, .undocumented:
        throw .unavailable          // 서버가 돌려준 응답은 보고하지 않는다
    }
}
```

견본은 `RemoteMemberRepository` 와 `Components.Schemas.MemberResponse+Domain.swift` 다.
`client.getMe()` 가 던지는 에러는 `ClientError` 이고, 원래 원인은 `underlyingError` 에 들어 있다.
예를 들어 `URLError` 나 `AuthenticationError.sessionExpired` 가 들어 있을 수 있다.

### 명세 갱신

서버 명세 원본(`OpenAPI/server-openapi.json`)은 받은 그대로 커밋하고 손으로 고치지 않는다.
생성 직전에 `OpenAPI/openapi-patch.jq` 가 결함을 보정하고, 생성기는 그 결과를 입력으로 쓴다.

1. 저장소 루트에서 서버 명세를 다시 받는다. 주소는 인자로 넘긴다(스크립트에 박지 않는다).

   ```bash
   Scripts/openapi-fetch.sh http://<host>/v3/api-docs
   ```

2. 생성한다. `operationId` 가 생성되는 메서드 이름이 된다.

   ```bash
   Scripts/openapi-generate.sh
   ```

3. 생성 파일이 새로 생겼으면 프로젝트를 다시 만든다.

   ```bash
   mise exec -- tuist generate --no-open
   ```

4. 원본에서 `security` 가 없는 operation(토큰 없이 호출)이면 `PublicOperation.ids` 에 `operationId`(보정 후 이름) 를 넣는다.
   생성기는 `security` 를 해석하지 않는다. 빠지면 그 operation 의 401(예: 로그인 실패)이 토큰 갱신을 일으킨다.
5. 실패 status 는 설명의 "실패 code" 목록에서 자동으로 더해진다. 서버가 operation 을 늘려 `_1` 같은 번호 이름이 생기면 `openapi-patch.jq` 7번에 이름을 더한다.
6. Data 에 매핑(`Components.Schemas.<Name>+Domain.swift`)과 Repository 호출을 추가·수정한다.
7. 원본·보정 필터·`Sources/Generated/` 를 함께 커밋한다.

커밋된 생성물이 명세와 같은지는 다음 명령으로 확인한다. 다르면 exit 1 로 끝난다.

```bash
Scripts/openapi-generate.sh --check
```

생성기 버전은 `mise.toml` 에 고정되어 있다. `mise install` 로 설치한다. 보정에는 `jq`(macOS 기본 제공)를 쓴다.

### 보정 규칙(`openapi-patch.jq`)

서버 명세의 결함을 우리 쪽에서 메운다. 모든 보정은 원본에 이미 있는 값을 덮어쓰지 않으므로,
서버가 같은 내용을 반영하면 해당 보정은 아무것도 바꾸지 않는다.

| 보정 | 이유 |
|---|---|
| `GET /app/config`, `POST /auth/review-login` 추가 | 받아 둔 원본에 아직 없는 operation 이다. 원본을 다시 받아 들어 있으면 원본 것을 쓰고, 이 보정은 지운다 |
| `servers` 를 비운다 | 원본에 임시 IP 가 박혀 있다. base URL 은 `API_BASE_URL` 로 런타임에 주입한다 |
| 응답 content type `*/*` → `application/json` | 생성기는 `application/json` 만 Codable 로 만든다. `*/*` 는 원시 `HTTPBody` 가 된다 |
| `ErrorResponse{code, message}` 스키마 추가 | 공통 규칙상 실패 응답 모양인데 원본에 스키마가 없다 |
| operation 별 실패 status 추가 | 설명에만 적혀 있어 4xx 가 모두 `.undocumented` 로 떨어진다. 설명의 `- 409 TRIP_CONFIRMED: ...` 줄에서 status 를 읽어 자동으로 넣고, 보호된 operation 에는 401 을, `refresh` 에는 400 을 더한다. `default` 는 쓰지 않는다(HTML 502 같은 응답까지 JSON 디코딩을 시도하게 된다) |
| `*Response` 스키마 `required` 채움 | 없으면 생성 프로퍼티가 모두 Optional 이 된다. null 이 올 수 있는 프로퍼티는 뺀다. 서버가 필드를 빼면 디코딩 실패 → `.unavailable` 로 드러난다 |
| `Agreement.agreed` required | 앱은 항상 보낸다. 요청 스키마를 응답과 같은 기준으로 맞춘다 |
| `$ref` 옆의 `"type": "null"` 제거 | 서버가 null 가능 참조(예: `CandidateResponse.suggester`)를 이렇게 내보내는데 3.1 에선 null 만 허용하는 뜻이 된다 |
| `operationId` 이름 바꾸기 | 서버는 겹치는 이름에 `create_1` 처럼 번호를 붙이고, 번호는 서버 코드 순서에 따라 바뀔 수 있다. 메서드·경로로 찾아 `createCandidate` 같은 이름을 준다. `PublicOperation.ids` 와 로그도 바뀐 이름을 쓴다 |

### 테스트

- Repository 테스트는 `APIProtocol` 을 채택한 스텁(Data 테스트의 `StubAPI`)으로 원하는 `Output` 을 돌려준다.
  쓰지 않는 operation 은 `Issue.record` 후 에러를 던지게 둔다. 요청 본문은 `StubAPI.recorder` 로 확인한다.
- 토큰 저장소가 필요하면 `AuthTesting` 의 `InMemoryTokenStore` 를 쓴다. `saveCount`, `clearCount` 로 호출을 확인할 수 있다.
- 요청 요약 알림을 확인하려면 `NetworkingTesting` 의 `RecordingNetworkActivityObserver` 를 쓴다. `records` 에 받은 순서대로 쌓인다.

## 동작 세부

### 미들웨어 순서

`RequestID → Logging → Retry → Auth → transport` 순서다. 배열 앞쪽이 바깥쪽이다.

- RequestID 가 가장 바깥이라 Logging 이 ID 를 보고, 재시도는 같은 ID 를 공유한다. 응답 헤더에도 같은 값을 넣는다(호출부가 `ClientError.response` 에서 읽는다). 이 값은 서버가 돌려준 것이 아닐 수 있다.
- Logging 이 RequestID 바로 안쪽이라 재시도를 포함한 전체 소요 시간이 한 줄로 남는다. 로그를 남긴 뒤 `NetworkActivityObserving.requestFinished(_:)` 를 동기로 부른다(성공, 실패 모두).
- Auth 가 Retry 안쪽이라 재시도할 때마다 최신 토큰이 다시 붙는다.
- refresh 요청은 RequestID 와 Logging 만 붙은 별도 클라이언트로 보낸다. Auth 를 다시 타지 않는다.

### 세션 설정 (`NetworkDefaults`)

| 항목 | 값 | 의미 |
|---|---|---|
| 요청 타임아웃 | 15초 | 데이터가 오가지 않은 채 기다리는 최대 시간 |
| 리소스 타임아웃 | 30초 | 요청 하나의 전체 시간 상한 |
| `waitsForConnectivity` | `false` | 오프라인이면 기다리지 않고 바로 실패 |
| 재시도 | 2회, 0.5초부터 2배 | 멱등 요청만 |

화면에서 기다리는 요청을 기준으로 한 값이다. 연결을 기다려야 하는 백그라운드 작업이 생기면 그 작업용 세션을 따로 만든다.

## 주의

- `Sources/Generated/*.generated.swift` 는 손으로 고치지 않는다. lint/format 대상에서도 빠져 있다.
- 로그에 헤더, 토큰, 바디, URL 을 남기지 않는다. path 에는 초대 코드가 들어가므로 operation ID 로 대신한다.
- `TokenStore` 에 직접 쓰지 않는다. 로그인·로그아웃은 `AuthSession` 을 거친다([Auth README](../Auth/README.md)).
