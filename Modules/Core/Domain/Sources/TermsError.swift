//
//  TermsError.swift
//  Domain
//

/// 약관을 다룰 때 도메인이 구분하는 실패.
///
/// 네트워크·디코딩 같은 구현 세부는 Data 가 이 값으로 변환해서 올린다.
/// Feature 는 이 타입만 보고 화면 상태를 정한다.
public enum TermsError: Error, Equatable, Sendable {
    /// 필수 약관에 모두 동의하지 않았다.
    case requiredTermsNotAgreed
    /// 받은 데이터를 해석할 수 없다(약관 주소가 잘못됨 등).
    case invalidData
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 인증 만료 등) 다시 시도하면 된다.
    case unavailable
}
