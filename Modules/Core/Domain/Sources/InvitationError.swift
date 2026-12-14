//
//  InvitationError.swift
//  Domain
//

/// 초대 미리보기·참여에서 도메인이 구분하는 실패.
///
/// 여행 실패(`TripError`)와 화면이 달라(전체 화면 오류) 따로 둔다.
public enum InvitationError: Error, Equatable, Sendable {
    /// 없는 초대 코드다. (형식이 틀린 코드 포함)
    case notFound
    /// 초대한 여행이 삭제됐다.
    case tripDeleted
    /// 여행 인원이 가득 찼다. (참여할 때만)
    case tripFull
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 인증 만료, 응답 해석 실패 등) 다시 시도하면 된다.
    case unavailable
}
