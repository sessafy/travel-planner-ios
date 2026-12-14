//
//  UITestTripRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 홈·여행 화면을 확인하도록 고정 여행을 돌려주는 `TripRepository`·`InvitationRepository`.
    ///
    /// Release 에는 들어가지 않는다. 스텁 인증으로 실행할 때만 쓴다(UI 테스트에는 실제 토큰이 없다).
    /// 상태를 두지 않는다. 변경은 성공한 척만 하고 `tripChanges()` 는 값 없이 바로 끝난다.
    /// 초대는 코드마다 정해진 결과를 준다(`InvitationCode`). UI 테스트가 같은 코드를 쓴다.
    struct UITestTripRepository: TripRepository, InvitationRepository {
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

        // MARK: InvitationRepository

        /// 의견 받는 중·확정·인원 초과 코드는 미리보기가 되고, 삭제 코드는 삭제된 여행, 나머지는 없는 코드다.
        func previewInvitation(code: String) async throws(InvitationError) -> InvitationPreview {
            let tripID: TripID
            switch code {
            case InvitationCode.open, InvitationCode.full:
                tripID = TripID(StubTrip.plannedID)
            case InvitationCode.confirmed:
                tripID = TripID(StubTrip.confirmedID)
            case InvitationCode.deleted:
                throw .tripDeleted
            case InvitationCode.slow:
                // 로딩 중 닫기를 확인하려고 응답을 늦춘다. 모달이 닫히면 `.task` 취소로 대기가 끝난다.
                try? await Task.sleep(for: .seconds(StubTrip.slowPreviewSeconds))
                throw .unavailable
            default:
                throw .notFound
            }
            let trip = detail(id: tripID)
            return InvitationPreview(
                tripID: trip.id,
                title: trip.title,
                region: trip.region,
                startDate: trip.startDate,
                endDate: trip.endDate,
                phase: trip.phase,
                plannerNickname: StubTrip.plannerNickname,
                plannerProfile: MemberProfile(color: StubTrip.profileColor, character: nil),
                memberCount: trip.participants.count,
                maxMemberCount: trip.maxMemberCount,
                candidateCount: 0
            )
        }

        /// 인원 초과 코드는 참여할 때 실패한다. 나머지는 미리보기와 같은 결과다.
        func joinTrip(code: String) async throws(InvitationError) -> TripDetail {
            switch code {
            case InvitationCode.open:
                detail(id: TripID(StubTrip.plannedID), myRole: .companion)
            case InvitationCode.confirmed:
                detail(id: TripID(StubTrip.confirmedID), myRole: .companion)
            case InvitationCode.full:
                throw .tripFull
            case InvitationCode.deleted:
                throw .tripDeleted
            default:
                throw .notFound
            }
        }

        /// 목록·상세는 내가 만든 여행(계획자)이고, 초대로 참여한 여행은 동행자다.
        private func detail(id: TripID, myRole: TripRole = .planner) -> TripDetail {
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
                myRole: myRole
            )
        }
    }

    /// UI 테스트가 여는 초대 코드. UI 테스트(`TravelPlannerInvitationUITests`)는 앱 모듈을 import 하지 않으므로 값을 맞춘다.
    private enum InvitationCode {
        /// 의견 받는 중인 여행. 계획자 초대 화면 샘플 링크와 같은 코드다.
        static let open = "K7Q2MX"
        static let confirmed = "D0NE27"
        static let full = "FULL44"
        static let deleted = "GONE00"
        /// 미리보기가 오래 걸린다(로딩 화면이 남는다).
        static let slow = "SL0W00"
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
        /// UI 테스트의 대기 시간보다 넉넉히 길게 둔다.
        static let slowPreviewSeconds = 60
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
