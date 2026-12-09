//
//  UITestTripRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 홈·여행 화면을 확인하도록 고정 여행을 돌려주는 `TripRepository`.
    ///
    /// Release 에는 들어가지 않는다. 스텁 인증으로 실행할 때만 쓴다(UI 테스트에는 실제 토큰이 없다).
    /// 상태를 두지 않는다. 변경은 성공한 척만 하고 `tripChanges()` 는 값 없이 바로 끝난다.
    struct UITestTripRepository: TripRepository {
        /// `true` 면 내 여행 목록이 비어 빈 홈이 보인다(`UITestLaunchArgument.sampleEmptyHome`).
        let isEmpty: Bool

        func fetchMyTrips() async throws(TripError) -> [TripSummary] {
            guard !isEmpty else {
                return []
            }
            return [
                TripSummary(
                    id: TripID(StubTrip.plannedID),
                    title: StubTrip.plannedTitle,
                    region: StubTrip.region,
                    startDate: StubTrip.startDate,
                    endDate: StubTrip.endDate,
                    phase: .collecting,
                    isEnded: false
                ),
                TripSummary(
                    id: TripID(StubTrip.confirmedID),
                    title: StubTrip.confirmedTitle,
                    region: StubTrip.region,
                    startDate: StubTrip.startDate,
                    endDate: StubTrip.endDate,
                    phase: .confirmed,
                    isEnded: false
                ),
            ]
        }

        func fetchTrip(id: TripID) async throws(TripError) -> TripDetail {
            detail(id: id)
        }

        func createTrip(_: TripDraft) async throws(TripError) -> TripDetail {
            detail(id: TripID(StubTrip.createdID))
        }

        func updateTrip(id: TripID, _: TripRevision) async throws(TripError) -> TripDetail {
            detail(id: id)
        }

        func deleteTrip(id _: TripID) async throws(TripError) {}

        func leaveTrip(id _: TripID) async throws(TripError) {}

        func fetchRegions() async throws(TripError) -> [RegionGroup] {
            [RegionGroup(name: StubTrip.regionGroupName, regions: [StubTrip.region])]
        }

        func tripChanges() async -> AsyncStream<TripChange> {
            AsyncStream { $0.finish() }
        }

        private func detail(id: TripID) -> TripDetail {
            TripDetail(
                id: id,
                title: StubTrip.plannedTitle,
                region: StubTrip.region,
                startDate: StubTrip.startDate,
                endDate: StubTrip.endDate,
                phase: id.rawValue == StubTrip.confirmedID ? .confirmed : .collecting,
                inviteCode: StubTrip.inviteCode,
                maxMemberCount: StubTrip.maxMemberCount,
                participants: [
                    TripParticipant(
                        memberID: StubTrip.plannerID,
                        nickname: StubTrip.plannerNickname,
                        profile: MemberProfile(color: StubTrip.profileColor, character: nil),
                        role: .planner
                    ),
                ],
                myRole: .planner
            )
        }
    }

    private enum StubTrip {
        static let plannedID: Int64 = 1
        static let confirmedID: Int64 = 2
        static let createdID: Int64 = 3
        static let plannerID: Int64 = 1
        static let plannerNickname = "UI 테스트 계획자"
        static let profileColor = "MINT"
        static let plannedTitle = "UI 테스트 여행"
        static let confirmedTitle = "UI 테스트 확정 여행"
        static let regionGroupName = "강원"
        static let region = Region(code: "51150", name: "강릉", fullName: "강원 강릉")
        static let inviteCode = "UITEST"
        static let maxMemberCount = 4
        // 화면이 "끝남" 으로 보지 않도록 먼 미래다. 상태는 서버 값(`isEnded`)을 쓰므로 날짜가 판정에 쓰이지는 않는다.
        static let year = 2099
        static let month = 12
        static let startDay = 27
        static let endDay = 29
        static let startDate = date(year: year, month: month, day: startDay)
        static let endDate = date(year: year, month: month, day: endDay)

        private static func date(year: Int, month: Int, day: Int) -> LocalDate {
            guard let date = LocalDate(year: year, month: month, day: day) else {
                preconditionFailure("UI 테스트 날짜가 틀렸다: \(year)-\(month)-\(day)")
            }
            return date
        }
    }
#endif
