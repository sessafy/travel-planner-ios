//
//  ReviewSignInError.swift
//  Domain
//

/// 심사용 로그인에서 도메인이 구분하는 실패.
public enum ReviewSignInError: Error, Equatable, Sendable {
    /// 아이디나 비밀번호가 틀렸거나 심사 기간이 아니다. 서버는 둘을 구분해 주지 않는다.
    case rejected
    /// 지금은 처리할 수 없다(연결 실패, 서버 오류, 토큰 보관 실패 등). 다시 시도하면 된다.
    case unavailable
}
