//
//  RemoteTripRepository+Candidate.swift
//  Data
//

import Domain
import Foundation
import Networking

/// 장소 후보·반응. 같은 인스턴스가 `TripRepository` 와 함께 채택해 변경 알림을 `tripChanges()` 로 보낸다.
///
/// 404 는 TRIP_NOT_FOUND 와 CANDIDATE_NOT_FOUND 두 가지라 code 로 가른다(모르는 code 는 `.notFound`).
/// 409 는 TRIP_CONFIRMED 하나뿐이다. 목록·반응·현황 출력에는 403 이 문서화돼 있지 않아
/// NOT_TRIP_MEMBER 가 `.undocumented` 로 오고 `.unavailable` 이 된다.
extension RemoteTripRepository: CandidateRepository {
    public func fetchCandidates(tripID: TripID, sort: CandidateSort) async throws(TripError) -> PlaceCandidateList {
        let output: Operations.GetCandidates.Output
        do {
            output = try await client.getCandidates(
                path: .init(tripId: tripID.rawValue),
                query: .init(sort: sort.toRequest())
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case .notFound:
            throw .notFound
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    public func addCandidate(tripID: TripID, _ draft: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate {
        let body = Components.Schemas.CandidateRequest(
            address: Self.normalizedOptional(draft.address),
            memo: Self.normalizedOptional(draft.memo),
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let output: Operations.CreateCandidate.Output
        do {
            output = try await client.createCandidate(path: .init(tripId: tripID.rawValue), body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let candidate: PlaceCandidate
        switch output {
        case let .created(created):
            guard let response = try? created.body.json else {
                throw .unavailable
            }
            candidate = response.toDomain()
        case .badRequest:
            // BAD_REQUEST 하나뿐이다(이름이 비었거나 길이 초과).
            throw .invalidInput
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case .conflict:
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.candidatesChanged(tripID))
        return candidate
    }

    public func updateCandidate(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ draft: PlaceCandidateDraft
    ) async throws(TripError) -> PlaceCandidate {
        // 명세: 세 값을 모두 보낸다. 비운 주소·메모는 null 로 보내 지운다.
        let body = Components.Schemas.CandidateRequest(
            address: Self.normalizedOptional(draft.address),
            memo: Self.normalizedOptional(draft.memo),
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let output: Operations.UpdateCandidate.Output
        do {
            output = try await client.updateCandidate(
                path: .init(tripId: tripID.rawValue, candidateId: candidateID.rawValue),
                body: .json(body)
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let candidate: PlaceCandidate
        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            candidate = response.toDomain()
        case .badRequest:
            throw .invalidInput
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case .conflict:
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.candidatesChanged(tripID))
        return candidate
    }

    public func deleteCandidate(tripID: TripID, candidateID: PlaceCandidateID) async throws(TripError) {
        let output: Operations.DeleteCandidate.Output
        do {
            output = try await client.deleteCandidate(
                path: .init(tripId: tripID.rawValue, candidateId: candidateID.rawValue)
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case .noContent:
            break
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case let .notFound(notFound):
            let error = Self.notFoundError(code: try? notFound.body.json.code)
            // 이미 지워진 후보는 바라던 결과라 성공으로 본다. 알림을 보내 옛 목록을 든 화면이 다시 읽게 한다.
            guard error == .candidateNotFound else {
                throw error
            }
        case .conflict:
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.candidatesChanged(tripID))
    }

    public func setReaction(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ reaction: PlaceReaction?
    ) async throws(TripError) -> PlaceCandidate {
        let candidate: PlaceCandidate = if let reaction {
            try await react(tripID: tripID, candidateID: candidateID, reaction)
        } else {
            try await cancelReaction(tripID: tripID, candidateID: candidateID)
        }
        await hub.send(.candidatesChanged(tripID))
        return candidate
    }

    public func fetchReactionStatus(tripID: TripID) async throws(TripError) -> ReactionStatus {
        let output: Operations.GetReactionStatus.Output
        do {
            output = try await client.getReactionStatus(path: .init(tripId: tripID.rawValue))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case .notFound:
            throw .notFound
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    private func react(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ reaction: PlaceReaction
    ) async throws(TripError) -> PlaceCandidate {
        let output: Operations.React.Output
        do {
            output = try await client.react(
                path: .init(tripId: tripID.rawValue, candidateId: candidateID.rawValue),
                body: .json(.init(_type: reaction.toRequest()))
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case .conflict:
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    private func cancelReaction(tripID: TripID, candidateID: PlaceCandidateID) async throws(TripError) -> PlaceCandidate {
        let output: Operations.CancelReaction.Output
        do {
            output = try await client.cancelReaction(
                path: .init(tripId: tripID.rawValue, candidateId: candidateID.rawValue)
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case .conflict:
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    /// 공백뿐인 주소·메모는 보내지 않는다(`nil`).
    private static func normalizedOptional(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}

private extension CandidateSort {
    func toRequest() -> Operations.GetCandidates.Input.Query.SortPayload {
        switch self {
        case .added:
            .added
        case .reaction:
            .reaction
        }
    }
}

private extension PlaceReaction {
    func toRequest() -> Components.Schemas.ReactionRequest._TypePayload {
        switch self {
        case .like:
            .like
        case .dislike:
            .dislike
        }
    }
}
