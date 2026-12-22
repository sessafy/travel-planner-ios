//
//  RemoteTripRepository.swift
//  Data
//

import Diagnostics
import Domain
import Foundation
import Networking

/// 서버의 여행 API 로 여행을 읽고 만들고 바꾸는 `TripRepository` 구현.
///
/// 생성된 `APIProtocol` 에 의존한다. 기본 URL, 인증, 재시도는 App 이 `APIClientFactory` 로 조립한다.
/// 보고 규칙은 `RemoteMemberRepository` 와 같다. 생성 클라이언트를 부르는 `catch` 에서만 보고하고,
/// 서버가 돌려준 응답은 보고하지 않는다. 취소(`CancellationError`, `URLError.cancelled`)도 `.unavailable` 로
/// 올리지만 보고하지는 않는다(`NetworkFailure.isReportable`). 취소를 화면에서 무시하는 일은 Feature 가 한다.
///
/// 같은 status 안의 실패는 본문 `code` 로 가른다. `code` 를 읽지 못하거나 모르는 값이면 `.unavailable` 이다.
///
/// 변경(만들기·수정·삭제·나가기, 초대 참여)이 성공하면 반환하기 전에 `tripChanges()` 구독자에게 알린다.
/// 구조체를 복사해도 같은 `TripChangeHub`(actor)를 공유한다. App 은 인스턴스를 하나만 만든다.
public struct RemoteTripRepository: TripRepository {
    // 초대(`RemoteTripRepository+Invitation.swift`)가 다른 파일의 extension 이라 모듈 안에서 보이게 둔다.
    let client: any APIProtocol
    let reporter: any DiagnosticReporting
    let hub = TripChangeHub()

    public init(client: any APIProtocol, reporter: any DiagnosticReporting) {
        self.client = client
        self.reporter = reporter
    }

    public func fetchMyTrips() async throws(TripError) -> [TripSummary] {
        let output: Operations.GetMyTrips.Output
        do {
            output = try await client.getMyTrips()
        } catch {
            // 전송 실패의 종류는 화면이 구분하지 않으므로 도메인 에러 하나로 모은다.
            // 본문 디코딩 실패(모르는 status 값 포함)도 생성 코드가 ClientError 로 던지므로 여기로 온다.
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            var trips: [TripSummary] = []
            for trip in response.trips {
                try trips.append(trip.toDomain())
            }
            return trips
        case .unauthorized, .undocumented:
            // 서버가 돌려준 응답이라 서버 로그에 남는다. 클라이언트는 보고하지 않는다.
            throw .unavailable
        }
    }

    public func fetchTrip(id: TripID) async throws(TripError) -> TripDetail {
        let output: Operations.GetTrip.Output
        do {
            output = try await client.getTrip(path: .init(tripId: id.rawValue))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return try response.toDomain()
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case .notFound:
            throw .notFound
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    public func createTrip(_ draft: TripDraft) async throws(TripError) -> TripDetail {
        let body = Components.Schemas.TripCreateRequest(
            endDate: draft.endDate.isoString,
            regionCode: draft.regionCode,
            startDate: draft.startDate.isoString,
            title: Self.normalizedTitle(draft.title)
        )
        let output: Operations.CreateTrip.Output
        do {
            output = try await client.createTrip(body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let detail: TripDetail
        switch output {
        case let .created(created):
            guard let response = try? created.body.json else {
                throw .unavailable
            }
            detail = try response.toDomain()
        case let .badRequest(badRequest):
            throw Self.badRequestError(code: try? badRequest.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.created(detail.id))
        return detail
    }

    public func updateTrip(id: TripID, _ revision: TripRevision) async throws(TripError) -> TripDetail {
        let body = Components.Schemas.TripUpdateRequest(
            endDate: revision.endDate.isoString,
            startDate: revision.startDate.isoString,
            title: Self.normalizedTitle(revision.title)
        )
        let output: Operations.UpdateTrip.Output
        do {
            output = try await client.updateTrip(path: .init(tripId: id.rawValue), body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let detail: TripDetail
        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            detail = try response.toDomain()
        case let .badRequest(badRequest):
            throw Self.badRequestError(code: try? badRequest.body.json.code)
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case .notFound:
            throw .notFound
        case .conflict:
            // TRIP_CONFIRMED 하나뿐이다.
            throw .alreadyConfirmed
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.updated(id))
        return detail
    }

    public func deleteTrip(id: TripID) async throws(TripError) {
        let output: Operations.DeleteTrip.Output
        do {
            output = try await client.deleteTrip(path: .init(tripId: id.rawValue))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case .noContent:
            break
        case let .forbidden(forbidden):
            let code = try? forbidden.body.json.code
            guard Self.isAlreadyGone(code: code) else {
                throw Self.forbiddenError(code: code)
            }
        case let .notFound(notFound):
            guard Self.isAlreadyGone(code: try? notFound.body.json.code) else {
                throw .notFound
            }
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.deleted(id))
    }

    public func leaveTrip(id: TripID) async throws(TripError) {
        let output: Operations.LeaveTrip.Output
        do {
            output = try await client.leaveTrip(path: .init(tripId: id.rawValue))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case .noContent:
            break
        case let .forbidden(forbidden):
            let code = try? forbidden.body.json.code
            guard Self.isAlreadyGone(code: code) else {
                throw Self.forbiddenError(code: code)
            }
        case let .notFound(notFound):
            guard Self.isAlreadyGone(code: try? notFound.body.json.code) else {
                throw .notFound
            }
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.left(id))
    }

    public func fetchRegions() async throws(TripError) -> [RegionGroup] {
        let output: Operations.GetRegions.Output
        do {
            output = try await client.getRegions()
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.map { $0.toDomain() }
        case .undocumented:
            throw .unavailable
        }
    }

    public func tripChanges() async -> AsyncStream<TripChange> {
        await hub.changes()
    }

    /// 삭제·나가기가 바라던 결과가 이미 이뤄졌는지. 여행이 없거나 내가 멤버가 아니면 성공으로 본다.
    ///
    /// 첫 요청의 응답을 못 받고 다시 누른 경우다. 변경 알림을 보내야 옛 목록을 든 화면에서 여행이 사라진다.
    private static func isAlreadyGone(code: String?) -> Bool {
        code == TripErrorCode.tripNotFound || code == TripErrorCode.notTripMember
    }

    /// 공백뿐인 이름은 보내지 않는다(`nil`). 서버가 "시도 시군구 N박 M일" 로 짓는다.
    private static func normalizedTitle(_ title: String?) -> String? {
        guard let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    /// 400 은 BAD_REQUEST, REGION_NOT_FOUND, INVALID_TRIP_PERIOD 세 가지라 code 로 나눈다.
    private static func badRequestError(code: String?) -> TripError {
        switch code {
        case TripErrorCode.invalidTripPeriod:
            .invalidPeriod
        case TripErrorCode.regionNotFound:
            .regionNotFound
        case TripErrorCode.badRequest:
            .invalidInput
        default:
            .unavailable
        }
    }

    /// 403 은 NOT_TRIP_PLANNER, NOT_TRIP_MEMBER, PLANNER_CANNOT_LEAVE 세 가지라 code 로 나눈다.
    /// 멤버가 아니면 볼 수 없는 여행이므로 화면에는 없는 여행과 같다.
    /// 후보(`RemoteTripRepository+Candidate.swift`)·일정(`+Schedule.swift`)도 쓴다.
    static func forbiddenError(code: String?) -> TripError {
        switch code {
        case TripErrorCode.notTripPlanner:
            .notPlanner
        case TripErrorCode.notTripMember:
            .notFound
        case TripErrorCode.plannerCannotLeave:
            .plannerCannotLeave
        default:
            .unavailable
        }
    }

    /// 404 는 CANDIDATE_NOT_FOUND, SCHEDULE_ITEM_NOT_FOUND, TRIP_NOT_FOUND 세 가지다. code 를 못 읽거나 모르는 값이면 여행이 없는 것으로 본다.
    /// 후보·일정 extension 이 함께 쓴다.
    static func notFoundError(code: String?) -> TripError {
        switch code {
        case TripErrorCode.candidateNotFound:
            .candidateNotFound
        case TripErrorCode.scheduleItemNotFound:
            .scheduleItemNotFound
        case TripErrorCode.tripNotFound:
            .notFound
        default:
            .notFound
        }
    }

    /// 409 는 TRIP_CONFIRMED, SCHEDULE_EMPTY, NOT_ENOUGH_MEMBERS, TRIP_NOT_CONFIRMED 네 가지라 code 로 나눈다.
    /// 모르는 code 는 `.unavailable` 이다. 일정 extension 이 쓴다. (409 가 TRIP_CONFIRMED 하나뿐인 곳은 이 함수를 거치지 않는다)
    static func conflictError(code: String?) -> TripError {
        switch code {
        case TripErrorCode.tripConfirmed:
            .alreadyConfirmed
        case TripErrorCode.scheduleEmpty:
            .scheduleEmpty
        case TripErrorCode.notEnoughMembers:
            .notEnoughMembers
        case TripErrorCode.tripNotConfirmed:
            .notConfirmed
        default:
            .unavailable
        }
    }
}

/// 실패 응답 `code` 중 같은 status 안에서 나눠야 하는 값. 후보·일정 extension 도 쓰므로 모듈 안에서 보이게 둔다.
enum TripErrorCode {
    static let badRequest = "BAD_REQUEST"
    static let regionNotFound = "REGION_NOT_FOUND"
    static let invalidTripPeriod = "INVALID_TRIP_PERIOD"
    static let notTripPlanner = "NOT_TRIP_PLANNER"
    static let notTripMember = "NOT_TRIP_MEMBER"
    static let plannerCannotLeave = "PLANNER_CANNOT_LEAVE"
    static let candidateNotFound = "CANDIDATE_NOT_FOUND"
    static let tripNotFound = "TRIP_NOT_FOUND"
    static let tripConfirmed = "TRIP_CONFIRMED"
    static let scheduleEmpty = "SCHEDULE_EMPTY"
    static let notEnoughMembers = "NOT_ENOUGH_MEMBERS"
    static let tripNotConfirmed = "TRIP_NOT_CONFIRMED"
    static let invalidScheduleDay = "INVALID_SCHEDULE_DAY"
    static let scheduleOrderMismatch = "SCHEDULE_ORDER_MISMATCH"
    static let scheduleItemNotFound = "SCHEDULE_ITEM_NOT_FOUND"
}
