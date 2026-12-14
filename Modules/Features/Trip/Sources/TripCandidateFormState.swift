//
//  TripCandidateFormState.swift
//  Trip
//

/// 후보 추가·장소 제안 입력의 진행 상태.
public enum TripCandidateFormState: Equatable, Sendable {
    /// 입력 중이다.
    case editing
    /// 같은 이름의 후보가 이미 있어 그래도 추가할지 묻는 중이다. 값은 이미 있는 후보다.
    case duplicate(TripCandidate)
    /// 추가 요청을 보내는 중이다.
    case submitting
}
