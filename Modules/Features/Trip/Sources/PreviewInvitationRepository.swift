//
//  PreviewInvitationRepository.swift
//  Trip
//

import Domain

/// 프리뷰용 `InvitationRepository`. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다.
///
/// `error` 가 없으면 의견 받는 중인 여행을 미리 보여 주고, 있으면 미리보기가 그 이유로 실패한다.
/// 참여는 항상 실패한다. 프리뷰는 처음 모습만 확인한다.
struct PreviewInvitationRepository: InvitationRepository {
    var error: InvitationError?

    func previewInvitation(code _: String) async throws(InvitationError) -> InvitationPreview {
        if let error {
            throw error
        }
        return InvitationPreview(
            tripID: TripID(PreviewValue.tripID),
            title: PreviewValue.title,
            region: Region(
                code: PreviewValue.regionCode,
                name: PreviewValue.regionName,
                fullName: PreviewValue.regionFullName
            ),
            startDate: PreviewValue.startDate,
            endDate: PreviewValue.endDate,
            phase: .collecting,
            plannerNickname: PreviewValue.plannerNickname,
            plannerProfile: MemberProfile(color: PreviewValue.profileColor, character: nil),
            memberCount: PreviewValue.memberCount,
            maxMemberCount: PreviewValue.maxMemberCount,
            candidateCount: PreviewValue.candidateCount
        )
    }

    func joinTrip(code _: String) async throws(InvitationError) -> TripDetail {
        throw .unavailable
    }
}

private enum PreviewValue {
    static let tripID: Int64 = 101
    static let title = "강릉 바다 보러 가자"
    static let regionCode = "51150"
    static let regionName = "강릉"
    static let regionFullName = "강원 강릉"
    static let plannerNickname = "여행가는구름"
    static let profileColor = "MINT"
    static let memberCount = 2
    static let maxMemberCount = 4
    static let candidateCount = 5
    static let year = 2026
    static let month = 12
    static let startDay = 27
    static let endDay = 29
    static let startDate = date(year: year, month: month, day: startDay)
    static let endDate = date(year: year, month: month, day: endDay)

    /// 프리뷰 날짜 리터럴. 틀린 날짜는 프로그래밍 오류다.
    private static func date(year: Int, month: Int, day: Int) -> LocalDate {
        guard let date = LocalDate(year: year, month: month, day: day) else {
            preconditionFailure("프리뷰 날짜가 틀렸다: \(year)-\(month)-\(day)")
        }
        return date
    }
}
