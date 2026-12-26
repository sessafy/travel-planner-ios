//
//  PublicOperation.swift
//  Networking
//

/// 토큰 없이 호출하는 operation.
///
/// 값은 서버 명세 원본(`OpenAPI/server-openapi.json`)에서 `security` 가 없는 operation 의 operationId 와 같아야 한다.
/// operationId 는 `openapi-patch.jq` 가 이름을 바꾼 뒤의 값이다(예: `preview` → `previewInvitation`).
/// 생성기는 `security` 를 해석하지 않으므로 여기가 공개 여부의 유일한 근거다. 명세를 갱신하면 함께 확인한다.
/// 빠지면 로그인 실패(401)나 가입용 토큰 만료(401)가 토큰 갱신을 일으킨다.
/// 로그인 operation 이 바뀌면 여기와 Data 의 `RemoteAuthRepository` 를 함께 고친다.
enum PublicOperation {
    static let ids: Set<String> = [
        "login",
        "signup",
        "reviewLogin",
        "refresh",
        "getAppConfig",
        "getTerms",
        "getRegions",
        "previewInvitation",
    ]
}
