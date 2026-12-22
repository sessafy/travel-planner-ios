//
//  TripCandidateEditViewModel.swift
//  Trip
//

import Domain
import Observation

/// 여행지 수정 팝업(디자인 최종 3.5)의 입력과 저장 동작. 계획자만 띄운다.
///
/// 열 때 후보를 읽어 장소명·주소·메모를 채운다. 읽기 전이거나 후보를 못 찾았으면 저장할 수 없다.
/// 저장한 뒤 팝업을 닫는 일은 생성할 때 받은 `onSaved` 로 띄운 쪽(App)에 맡긴다. 상세는 변경 알림으로 다시 읽는다.
@MainActor
@Observable
public final class TripCandidateEditViewModel {
    /// - Parameter onSaved: 후보를 고쳤을 때.
    public init(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        candidateRepository: any CandidateRepository,
        onSaved: @escaping () -> Void
    ) {
        self.tripID = tripID
        self.candidateID = candidateID
        self.candidateRepository = candidateRepository
        self.onSaved = onSaved
    }

    public let tripID: TripID
    public let candidateID: PlaceCandidateID
    public var name = ""
    public var address = ""
    public var memo = ""
    public private(set) var state: TripScheduleLoadState = .loading
    /// 저장 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isSaving = false
    /// 알림으로 보여 줄 저장 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let onSaved: () -> Void

    /// 후보를 읽어 채웠고, 장소명이 있고, 최대 길이 안이고, 저장 중이 아니면 저장할 수 있다.
    public var canSave: Bool {
        state == .loaded
            && !TripPlaceFormFields.isNameEmpty(name)
            && TripPlaceRule.isWithinLimits(name: name, address: address, memo: memo)
            && !isSaving
    }

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다. 후보가 목록에 없으면(이미 지워짐) `.candidateNotFound` 로 실패한다.
    public func load() async {
        state = .loading
        do {
            let list = try await candidateRepository.fetchCandidates(tripID: tripID, sort: .added)
            // 화면이 사라져 취소됐으면 결과를 버린다.
            guard !Task.isCancelled else { return }
            guard let candidate = list.candidates.first(where: { $0.id == candidateID }) else {
                state = .failed(.candidateNotFound)
                return
            }
            name = candidate.name
            address = candidate.address ?? ""
            memo = candidate.memo ?? ""
            state = .loaded
        } catch {
            // 취소도 `.unavailable` 로 오므로, 취소된 결과로 실패 화면을 그리지 않는다.
            guard !Task.isCancelled else { return }
            state = .failed(error)
        }
    }

    /// "저장". 성공하면 `onSaved` 를 부른다.
    public func save() async {
        guard canSave else { return }
        isSaving = true
        defer { isSaving = false }
        let draft = PlaceCandidateDraft(name: name, address: address, memo: memo)
        do {
            _ = try await candidateRepository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)
        } catch {
            failure = error
            return
        }
        onSaved()
    }
}
