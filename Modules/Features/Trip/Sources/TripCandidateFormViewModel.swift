//
//  TripCandidateFormViewModel.swift
//  Trip
//

import Domain
import Observation

/// 계획자의 후보 추가 팝업과 동행자의 장소 제안 화면이 함께 쓰는 입력·추가 동작(결정 C8).
///
/// 열 때 기존 후보를 읽어 두고, 제출하면 같은 이름(`TripCandidateDuplicateFinder`)이 있는지 먼저 본다.
/// 있으면 `.duplicate` 로 바꿔 화면이 안내를 띄우고, "추가하기"(`confirmDuplicate()`)를 누르면 입력값 그대로 더한다.
/// 기존 후보를 다 읽기 전에는 제출할 수 없다. 못 읽었으면 확인 없이 더한다(서버는 같은 이름을 막지 않는다).
/// 더한 뒤의 이동은 생성할 때 받은 `onAdded` 로 띄운 쪽(App)에 맡긴다. 상세는 변경 알림으로 다시 읽는다.
@MainActor
@Observable
public final class TripCandidateFormViewModel {
    /// - Parameter onAdded: 후보를 더했을 때.
    public init(tripID: TripID, candidateRepository: any CandidateRepository, onAdded: @escaping () -> Void) {
        self.tripID = tripID
        self.candidateRepository = candidateRepository
        self.onAdded = onAdded
    }

    public let tripID: TripID
    public var name = ""
    public var address = ""
    public var memo = ""
    public private(set) var state: TripCandidateFormState = .editing
    /// 알림으로 보여 줄 추가 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let onAdded: () -> Void
    /// 기존 후보 읽기가 끝났다(성공·실패 모두). 끝나기 전에 제출하면 같은 이름 확인을 건너뛰므로 막는다.
    public private(set) var hasLoaded = false
    /// 같은 이름 검사에 쓰는 기존 후보. 읽기 전이거나 못 읽었으면 `nil` 이다.
    @ObservationIgnored private var existing: [TripCandidate]?

    /// 기존 후보를 읽었고, 장소명이 있고, 최대 길이 안이고, 보내는 중이 아니면 제출할 수 있다.
    public var canSubmit: Bool {
        hasLoaded
            && !TripPlaceFormFields.isNameEmpty(name)
            && TripPlaceRule.isWithinLimits(name: name, address: address, memo: memo)
            && state != .submitting
    }

    /// 화면이 나타날 때 기존 후보를 읽는다. 실패하면 같은 이름 확인 없이 더하게 된다.
    public func load() async {
        defer { hasLoaded = true }
        do {
            let list = try await candidateRepository.fetchCandidates(tripID: tripID, sort: .added)
            existing = list.candidates.map { TripCandidate($0, group: nil) }
        } catch {
            // 같은 이름 확인은 안내일 뿐이고 서버가 막지 않으므로, 못 읽어도 추가는 할 수 있게 둔다.
            existing = nil
        }
    }

    /// "여행지 추가"·"제안하기". 같은 이름이 있으면 묻고, 없으면 더한다.
    public func submit() async {
        guard canSubmit else { return }
        if let duplicate = TripCandidateDuplicateFinder.match(name: name, in: existing ?? []) {
            state = .duplicate(duplicate)
            return
        }
        await add()
    }

    /// 같은 이름 안내의 "추가하기". 입력값 그대로 더한다.
    public func confirmDuplicate() async {
        await add()
    }

    /// 같은 이름 안내의 "취소". 입력 화면으로 돌아간다.
    public func cancelDuplicate() {
        guard case .duplicate = state else { return }
        state = .editing
    }

    private func add() async {
        guard state != .submitting else { return }
        state = .submitting
        let draft = PlaceCandidateDraft(name: name, address: address, memo: memo)
        do {
            _ = try await candidateRepository.addCandidate(tripID: tripID, draft)
        } catch {
            state = .editing
            failure = error
            return
        }
        state = .editing
        onAdded()
    }
}
