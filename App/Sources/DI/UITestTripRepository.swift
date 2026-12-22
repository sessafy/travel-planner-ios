//
//  UITestTripRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain
    import os

    /// UI 테스트가 서버 없이 홈·여행 화면을 확인하도록 고정 여행을 돌려주는
    /// `TripRepository`·`InvitationRepository`·`CandidateRepository`·`ScheduleRepository`.
    ///
    /// Release 에는 들어가지 않는다. 스텁 인증으로 실행할 때만 쓴다(UI 테스트에는 실제 토큰이 없다).
    /// 초대로 참여한 여행 말고는 상태를 두지 않는다. 변경은 성공한 척만 하고 `tripChanges()` 는 값 없이 바로 끝난다.
    /// 초대는 코드마다 정해진 결과를 준다(`InvitationCode`). UI 테스트가 같은 코드를 쓴다.
    /// 후보는 여행마다 같은 고정 후보(`StubCandidate`)다. 반응·추가·삭제는 저장하지 않고 성공한 척만 한다.
    /// 일정은 여행마다 같은 3일(1일차에 고정 후보 둘)이다. 장소 추가·확정·확정 취소도 성공한 척만 한다.
    struct UITestTripRepository: TripRepository, InvitationRepository, CandidateRepository, ScheduleRepository {
        /// `true` 면 내 여행 목록이 비어 빈 홈이 보인다(`UITestLaunchArgument.sampleEmptyHome`).
        let isEmpty: Bool
        /// 초대로 참여한 여행. 실제 서버처럼 참여하기 전에는 여행을 읽을 수 없다.
        private let joinedTripIDs = OSAllocatedUnfairLock(initialState: Set<TripID>())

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
                    isEnded: false,
                    memberCount: StubTrip.memberCount,
                    maxMemberCount: StubTrip.maxMemberCount
                ),
                TripSummary(
                    id: TripID(StubTrip.confirmedID),
                    title: StubTrip.confirmedTitle,
                    region: StubTrip.region,
                    startDate: StubTrip.startDate,
                    endDate: StubTrip.endDate,
                    phase: .confirmed,
                    isEnded: false,
                    memberCount: StubTrip.memberCount,
                    maxMemberCount: StubTrip.maxMemberCount
                ),
            ]
        }

        func fetchTrip(id: TripID) async throws(TripError) -> TripDetail {
            guard !StubTrip.invitedIDs.contains(id.rawValue) || joinedTripIDs.withLock({ $0.contains(id) }) else {
                throw .notFound
            }
            return detail(id: id)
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
                tripID = TripID(StubTrip.invitedID)
            case InvitationCode.confirmed:
                tripID = TripID(StubTrip.invitedConfirmedID)
            case InvitationCode.joined:
                tripID = TripID(StubTrip.companionID)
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
                plannerProfile: StubTrip.profile,
                memberCount: trip.participants.count,
                maxMemberCount: trip.maxMemberCount,
                candidateCount: 0
            )
        }

        /// 인원 초과 코드는 참여할 때 실패한다. 나머지는 미리보기와 같은 결과다.
        func joinTrip(code: String) async throws(InvitationError) -> TripDetail {
            let tripID: TripID
            switch code {
            case InvitationCode.open:
                tripID = TripID(StubTrip.invitedID)
            case InvitationCode.confirmed:
                tripID = TripID(StubTrip.invitedConfirmedID)
            case InvitationCode.joined:
                tripID = TripID(StubTrip.companionID)
            case InvitationCode.full:
                throw .tripFull
            case InvitationCode.deleted:
                throw .tripDeleted
            default:
                throw .notFound
            }
            joinedTripIDs.withLock { _ = $0.insert(tripID) }
            return detail(id: tripID)
        }

        // MARK: CandidateRepository

        func fetchCandidates(tripID _: TripID, sort _: CandidateSort) async throws(TripError) -> PlaceCandidateList {
            PlaceCandidateList(candidates: StubCandidate.all, hiddenCount: 0)
        }

        func addCandidate(tripID _: TripID, _ draft: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate {
            PlaceCandidate(
                id: PlaceCandidateID(StubCandidate.createdID),
                name: draft.name,
                address: draft.address,
                memo: draft.memo,
                suggester: StubCandidate.suggester,
                likeCount: 0,
                dislikeCount: 0,
                myReaction: nil,
                scheduledDays: []
            )
        }

        func updateCandidate(
            tripID _: TripID,
            candidateID: PlaceCandidateID,
            _ draft: PlaceCandidateDraft
        ) async throws(TripError) -> PlaceCandidate {
            PlaceCandidate(
                id: candidateID,
                name: draft.name,
                address: draft.address,
                memo: draft.memo,
                suggester: StubCandidate.suggester,
                likeCount: 0,
                dislikeCount: 0,
                myReaction: nil,
                scheduledDays: []
            )
        }

        func deleteCandidate(tripID _: TripID, candidateID _: PlaceCandidateID) async throws(TripError) {}

        func setReaction(
            tripID _: TripID,
            candidateID: PlaceCandidateID,
            _ reaction: PlaceReaction?
        ) async throws(TripError) -> PlaceCandidate {
            guard let candidate = StubCandidate.all.first(where: { $0.id == candidateID }) else {
                throw .candidateNotFound
            }
            return PlaceCandidate(
                id: candidate.id,
                name: candidate.name,
                address: candidate.address,
                memo: candidate.memo,
                suggester: candidate.suggester,
                likeCount: candidate.likeCount,
                dislikeCount: candidate.dislikeCount,
                myReaction: reaction,
                scheduledDays: candidate.scheduledDays
            )
        }

        /// 계획자 혼자인 여행이라 응답 인원은 0/1 이다. 후보는 반응이 없다.
        func fetchReactionStatus(tripID _: TripID) async throws(TripError) -> ReactionStatus {
            ReactionStatus(
                memberCount: 1,
                respondedMemberCount: 0,
                members: [MemberReactionProgress(memberID: StubTrip.plannerID, reactedCount: 0, hasResponded: false)],
                candidates: StubCandidate.all.map { CandidateReactionSummary(candidateID: $0.id, group: .none) }
            )
        }

        // MARK: ScheduleRepository

        func fetchSchedule(tripID _: TripID) async throws(TripError) -> TripSchedule {
            TripSchedule(days: StubSchedule.days)
        }

        func addScheduleItems(
            tripID _: TripID,
            day: Int,
            candidateIDs _: [PlaceCandidateID]
        ) async throws(TripError) -> ScheduleDay {
            guard let scheduleDay = StubSchedule.days.first(where: { $0.day == day }) else {
                throw .invalidScheduleDay
            }
            return scheduleDay
        }

        /// 고정 일정의 그날 항목을 받은 순서로 늘어놓는다. 고정값 자체는 바뀌지 않아 다시 읽으면 원래 순서다.
        func reorderScheduleItems(
            tripID _: TripID,
            day: Int,
            itemIDs: [ScheduleItemID]
        ) async throws(TripError) -> ScheduleDay {
            guard let scheduleDay = StubSchedule.days.first(where: { $0.day == day }) else {
                throw .invalidScheduleDay
            }
            let items = itemIDs.compactMap { id in scheduleDay.items.first { $0.id == id } }
            guard items.count == scheduleDay.items.count else {
                throw .scheduleOrderMismatch
            }
            return ScheduleDay(day: scheduleDay.day, date: scheduleDay.date, items: items)
        }

        /// 고정 일정은 바뀌지 않는다. 성공만 돌려준다.
        func removeScheduleItem(tripID _: TripID, itemID _: ScheduleItemID) async throws(TripError) {}

        func confirmTrip(tripID: TripID) async throws(TripError) -> TripDetail {
            detail(id: tripID, phase: .confirmed)
        }

        func cancelConfirmation(tripID: TripID) async throws(TripError) -> TripDetail {
            detail(id: tripID, phase: .collecting)
        }

        /// 초대 코드의 여행은 동행자, 나머지는 내가 만든 여행(계획자)이다.
        /// 단계를 주지 않으면 확정된 여행 id 만 확정 상태다.
        private func detail(id: TripID, phase: TripPhase? = nil) -> TripDetail {
            TripDetail(
                id: id,
                title: StubTrip.plannedTitle,
                region: StubTrip.region,
                startDate: StubTrip.startDate,
                endDate: StubTrip.endDate,
                phase: phase ?? (StubTrip.confirmedIDs.contains(id.rawValue) ? .confirmed : .collecting),
                inviteCode: StubTrip.inviteCode,
                maxMemberCount: StubTrip.maxMemberCount,
                participants: [
                    TripParticipant(
                        memberID: StubTrip.plannerID,
                        nickname: StubTrip.plannerNickname,
                        profile: StubTrip.profile,
                        role: .planner
                    ),
                ],
                myRole: StubTrip.companionIDs.contains(id.rawValue) ? .companion : .planner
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
        /// 이미 동행자로 참여한, 의견 받는 중인 여행.
        static let joined = "J01NED"
        /// 미리보기가 오래 걸린다(로딩 화면이 남는다).
        static let slow = "SL0W00"
    }

    /// 여행마다 같은 고정 후보. 동행자 반응 화면이 카드 수만큼 넘긴다.
    private enum StubCandidate {
        static let createdID: Int64 = 99
        static let seaID: Int64 = 1
        static let marketID: Int64 = 2
        static let suggester = CandidateSuggester(memberID: StubTrip.plannerID, nickname: StubTrip.plannerNickname)
        static let all = [
            candidate(id: seaID, name: "UI 테스트 바다"),
            candidate(id: marketID, name: "UI 테스트 시장"),
        ]

        private static func candidate(id: Int64, name: String) -> PlaceCandidate {
            PlaceCandidate(
                id: PlaceCandidateID(id),
                name: name,
                address: nil,
                memo: nil,
                suggester: suggester,
                likeCount: 0,
                dislikeCount: 0,
                myReaction: nil,
                scheduledDays: [1]
            )
        }
    }

    /// 여행마다 같은 일정. 여행 기간(3일)과 같은 날 수이고, 1일차에 고정 후보 둘이 들어 있다.
    private enum StubSchedule {
        static let secondDay = 2
        static let thirdDay = 3
        static let days = [
            ScheduleDay(day: 1, date: StubTrip.startDate, items: StubCandidate.all.map { candidate in
                ScheduleItem(
                    id: ScheduleItemID(candidate.id.rawValue),
                    candidateID: candidate.id,
                    name: candidate.name,
                    address: candidate.address
                )
            }),
            ScheduleDay(day: secondDay, date: StubTrip.secondDate, items: []),
            ScheduleDay(day: thirdDay, date: StubTrip.endDate, items: []),
        ]
    }

    private enum StubTrip {
        static let plannedID: Int64 = 1
        static let confirmedID: Int64 = 2
        static let createdID: Int64 = 3
        /// 아직 참여하지 않은 초대 여행.
        static let invitedID: Int64 = 4
        static let invitedConfirmedID: Int64 = 5
        /// 이미 동행자로 참여한 여행.
        static let companionID: Int64 = 6
        static let invitedIDs: Set<Int64> = [invitedID, invitedConfirmedID]
        static let companionIDs: Set<Int64> = [invitedID, invitedConfirmedID, companionID]
        static let confirmedIDs: Set<Int64> = [confirmedID, invitedConfirmedID]
        static let plannerID: Int64 = 1
        static let plannerNickname = "UI 테스트 계획자"
        static let profile = MemberProfile.colorMint
        static let plannedTitle = "UI 테스트 여행"
        static let confirmedTitle = "UI 테스트 확정 여행"
        static let regionGroupName = "강원"
        static let region = Region(code: "51150", name: "강릉", fullName: "강원 강릉")
        static let inviteCode = "UITEST"
        static let maxMemberCount = 4
        static let memberCount = 1
        /// UI 테스트의 대기 시간보다 넉넉히 길게 둔다.
        static let slowPreviewSeconds = 60
        // 화면이 "끝남" 으로 보지 않도록 먼 미래다. 상태는 서버 값(`isEnded`)을 쓰므로 날짜가 판정에 쓰이지는 않는다.
        static let year = 2099
        static let month = 12
        static let startDay = 27
        static let secondDay = 28
        static let endDay = 29
        static let startDate = date(year: year, month: month, day: startDay)
        static let secondDate = date(year: year, month: month, day: secondDay)
        static let endDate = date(year: year, month: month, day: endDay)

        private static func date(year: Int, month: Int, day: Int) -> LocalDate {
            guard let date = LocalDate(year: year, month: month, day: day) else {
                preconditionFailure("UI 테스트 날짜가 틀렸다: \(year)-\(month)-\(day)")
            }
            return date
        }
    }
#endif
