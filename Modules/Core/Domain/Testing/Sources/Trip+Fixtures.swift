//
//  Trip+Fixtures.swift
//  DomainTesting
//

import Domain

public extension Region {
    /// 테스트·데모용 표본(강원 강릉).
    static let gangneung = Region(code: "51150", name: "강릉", fullName: "강원 강릉")
    /// 테스트·데모용 표본(경북 경주).
    static let gyeongju = Region(code: "47130", name: "경주", fullName: "경북 경주")
    /// 테스트·데모용 표본(서울). 시·군이 자기 하나인 특별시다.
    static let seoul = Region(code: "11", name: "서울", fullName: "서울")
}

public extension RegionGroup {
    /// 특별시 하나(서울)와 시·군이 여럿인 도 하나(강원).
    static let fixtures = [
        RegionGroup(name: "서울", regions: [.seoul]),
        RegionGroup(name: "강원", regions: [
            .gangneung,
            Region(code: "51110", name: "춘천", fullName: "강원 춘천"),
        ]),
    ]
}

public extension LocalDate {
    /// 날짜 리터럴을 확인된 값으로 만든다. 픽스처 전용이라 틀린 날짜는 프로그래밍 오류다.
    static func fixture(_ year: Int, _ month: Int, _ day: Int) -> LocalDate {
        guard let date = LocalDate(year: year, month: month, day: day) else {
            preconditionFailure("픽스처 날짜가 틀렸다: \(year)-\(month)-\(day)")
        }
        return date
    }
}

public extension TripSummary {
    static func fixture(
        id: TripID = TripID(TripFixtureValue.trip),
        title: String = "강릉 바다 보러 가자",
        region: Region = .gangneung,
        startDate: LocalDate = TripFixtureValue.gangneungStart,
        endDate: LocalDate = TripFixtureValue.gangneungEnd,
        phase: TripPhase = .collecting,
        isEnded: Bool = false,
        memberCount: Int = TripFixtureValue.memberCount,
        maxMemberCount: Int = TripFixtureValue.maxMemberCount
    ) -> TripSummary {
        TripSummary(
            id: id,
            title: title,
            region: region,
            startDate: startDate,
            endDate: endDate,
            phase: phase,
            isEnded: isEnded,
            memberCount: memberCount,
            maxMemberCount: maxMemberCount
        )
    }

    /// 계획 중 하나, 확정 하나.
    static let fixtures = [
        TripSummary.fixture(),
        TripSummary.fixture(
            id: TripID(TripFixtureValue.confirmedTrip),
            title: "경주 1박 2일",
            region: .gyeongju,
            startDate: TripFixtureValue.gyeongjuStart,
            endDate: TripFixtureValue.gyeongjuEnd,
            phase: .confirmed
        ),
    ]
}

public extension TripParticipant {
    static func fixture(
        memberID: Int64 = TripFixtureValue.planner,
        nickname: String = "여행가는구름",
        profile: MemberProfile = MemberProfile.colorMint,
        role: TripRole = .planner
    ) -> TripParticipant {
        TripParticipant(
            memberID: memberID,
            nickname: nickname,
            profile: profile,
            role: role
        )
    }
}

public extension TripDetail {
    static func fixture(
        id: TripID = TripID(TripFixtureValue.trip),
        title: String = "강릉 바다 보러 가자",
        region: Region = .gangneung,
        startDate: LocalDate = TripFixtureValue.gangneungStart,
        endDate: LocalDate = TripFixtureValue.gangneungEnd,
        phase: TripPhase = .collecting,
        inviteCode: String = "K7Q2MX",
        maxMemberCount: Int = TripFixtureValue.maxMemberCount,
        participants: [TripParticipant] = [
            .fixture(),
            .fixture(memberID: TripFixtureValue.companion, nickname: "바다좋아", role: .companion),
        ],
        myRole: TripRole = .planner
    ) -> TripDetail {
        TripDetail(
            id: id,
            title: title,
            region: region,
            startDate: startDate,
            endDate: endDate,
            phase: phase,
            inviteCode: inviteCode,
            maxMemberCount: maxMemberCount,
            participants: participants,
            myRole: myRole
        )
    }
}

public extension InvitationPreview {
    static func fixture(
        tripID: TripID = TripID(TripFixtureValue.trip),
        title: String = "강릉 바다 보러 가자",
        region: Region = .gangneung,
        startDate: LocalDate = TripFixtureValue.gangneungStart,
        endDate: LocalDate = TripFixtureValue.gangneungEnd,
        phase: TripPhase = .collecting,
        plannerNickname: String = "여행가는구름",
        plannerProfile: MemberProfile = MemberProfile.colorMint,
        memberCount: Int = TripFixtureValue.memberCount,
        maxMemberCount: Int = TripFixtureValue.maxMemberCount,
        candidateCount: Int = TripFixtureValue.candidateCount
    ) -> InvitationPreview {
        InvitationPreview(
            tripID: tripID,
            title: title,
            region: region,
            startDate: startDate,
            endDate: endDate,
            phase: phase,
            plannerNickname: plannerNickname,
            plannerProfile: plannerProfile,
            memberCount: memberCount,
            maxMemberCount: maxMemberCount,
            candidateCount: candidateCount
        )
    }
}
