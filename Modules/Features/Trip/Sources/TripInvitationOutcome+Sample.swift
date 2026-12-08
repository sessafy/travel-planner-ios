//
//  TripInvitationOutcome+Sample.swift
//  Trip
//

/// 서버 연동 전 초대 코드 조회를 흉내 낸다(계획 D8).
///
/// URL 의 코드만 바꿔 각 화면을 열 수 있게 한다. 앱 딥링크·데모·UI 테스트가 같은 코드를 쓴다.
public extension TripInvitationOutcome {
    /// 서버 연동 때 초대 조회 결과로 바뀔 자리다. 알 수 없는 코드는 유효하지 않은 링크다.
    static func sample(for code: String) -> TripInvitationOutcome {
        switch code {
        case openSampleCode: .open(.sample)
        case confirmedSampleCode: .confirmed(.sample)
        case fullSampleCode: .unavailable(.full)
        case deletedSampleCode: .unavailable(.tripDeleted)
        case offlineSampleCode: .unavailable(.network)
        default: .unavailable(.invalidLink)
        }
    }

    /// 참여할 수 있는 초대. 초대 화면의 샘플 링크와 같은 코드다.
    static let openSampleCode = SampleValue.openCode
    /// 확정된 여행의 초대.
    static let confirmedSampleCode = SampleValue.confirmedCode
    /// 정원이 찬 여행의 초대.
    static let fullSampleCode = SampleValue.fullCode
    /// 삭제된 여행의 초대.
    static let deletedSampleCode = SampleValue.deletedCode
    /// 조회가 네트워크 오류로 실패하는 초대.
    static let offlineSampleCode = SampleValue.offlineCode
}

extension TripInvitationOutcome {
    /// 결과가 정해진 샘플 코드 전부. 테스트가 중복을 확인한다.
    static let sampleCodes = [
        openSampleCode, confirmedSampleCode, fullSampleCode, deletedSampleCode, offlineSampleCode,
    ]
}

private enum SampleValue {
    static let openCode = "K7Q2MX"
    static let confirmedCode = "D0NE27"
    static let fullCode = "FULL44"
    static let deletedCode = "GONE00"
    static let offlineCode = "N0NET5"
}
