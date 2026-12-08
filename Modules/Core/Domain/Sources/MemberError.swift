//
//  MemberError.swift
//  Domain
//

/// 회원 정보를 다룰 때 도메인이 구분하는 실패.
///
/// 네트워크·디코딩 같은 구현 세부는 Data 가 이 값으로 변환해서 올린다.
/// Feature 는 이 타입만 보고 화면 상태를 정한다.
public enum MemberError: Error, Equatable, Sendable {
    /// 필수 약관에 동의하지 않아 막혔다. 약관 동의 화면으로 보낸다.
    case termsNotAgreed
    /// 다른 회원이 이미 쓰는 닉네임이다.
    case duplicateNickname
    /// 서버가 받지 않는 프로필이다. (닉네임이 2~13자 한글·영문·숫자가 아님, 없는 색·캐릭터)
    case invalidProfile
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 인증 만료 등) 다시 시도하면 된다.
    case unavailable
}
