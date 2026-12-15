//
//  RemoteTripRepository+Schedule.swift
//  Data
//

import Domain
import Networking

/// 일정과 확정. 같은 인스턴스가 `TripRepository` 와 함께 채택해 변경 알림을 `tripChanges()` 로 보낸다.
///
/// 409 는 code 로 가른다(`conflictError(code:)`). 404 는 후보와 같은 분기(`notFoundError(code:)`)를 쓴다.
/// 일정 읽기 출력에는 403 이 문서화돼 있지 않아 NOT_TRIP_MEMBER 가 `.undocumented` 로 오고 `.unavailable` 이 된다.
extension RemoteTripRepository: ScheduleRepository {
    public func fetchSchedule(tripID: TripID) async throws(TripError) -> TripSchedule {
        let output: Operations.GetSchedule.Output
        do {
            output = try await client.getSchedule(path: .init(tripId: tripID.rawValue))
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
        case .notFound:
            throw .notFound
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }

    public func addScheduleItems(
        tripID: TripID,
        day: Int,
        candidateIDs: [PlaceCandidateID]
    ) async throws(TripError) -> ScheduleDay {
        // 서버 경로의 DAY 는 32비트다. 넘치는 값은 여행 기간(최대 99일)에 있을 수 없는 날이다.
        guard let requestDay = Int32(exactly: day) else {
            throw .invalidScheduleDay
        }
        let output: Operations.AddScheduleItems.Output
        do {
            output = try await client.addScheduleItems(
                path: .init(tripId: tripID.rawValue, day: requestDay),
                body: .json(.init(candidateIds: candidateIDs.map(\.rawValue)))
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let scheduleDay: ScheduleDay
        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            scheduleDay = try response.toDomain()
        case let .badRequest(badRequest):
            throw Self.scheduleBadRequestError(code: try? badRequest.body.json.code)
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case let .conflict(conflict):
            throw Self.conflictError(code: try? conflict.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.scheduleChanged(tripID))
        return scheduleDay
    }

    public func reorderScheduleItems(
        tripID: TripID,
        day: Int,
        itemIDs: [ScheduleItemID]
    ) async throws(TripError) -> ScheduleDay {
        // 서버 경로의 DAY 는 32비트다. 넘치는 값은 여행 기간(최대 99일)에 있을 수 없는 날이다.
        guard let requestDay = Int32(exactly: day) else {
            throw .invalidScheduleDay
        }
        let output: Operations.ReorderScheduleItems.Output
        do {
            output = try await client.reorderScheduleItems(
                path: .init(tripId: tripID.rawValue, day: requestDay),
                body: .json(.init(scheduleItemIds: itemIDs.map(\.rawValue)))
            )
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let scheduleDay: ScheduleDay
        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            scheduleDay = try response.toDomain()
        case let .badRequest(badRequest):
            throw Self.scheduleBadRequestError(code: try? badRequest.body.json.code)
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case let .notFound(notFound):
            throw Self.notFoundError(code: try? notFound.body.json.code)
        case let .conflict(conflict):
            throw Self.conflictError(code: try? conflict.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.scheduleChanged(tripID))
        return scheduleDay
    }

    public func removeScheduleItem(tripID: TripID, itemID: ScheduleItemID) async throws(TripError) {
        let output: Operations.RemoveScheduleItem.Output
        do {
            output = try await client.removeScheduleItem(
                path: .init(tripId: tripID.rawValue, scheduleItemId: itemID.rawValue)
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
            // 서버에는 이미 없다. 화면이 옛 일정을 들고 있으면 같은 빼기가 되풀이되니 다시 읽게 한다.
            if error == .scheduleItemNotFound {
                await hub.send(.scheduleChanged(tripID))
            }
            throw error
        case let .conflict(conflict):
            throw Self.conflictError(code: try? conflict.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.scheduleChanged(tripID))
    }

    public func confirmTrip(tripID: TripID) async throws(TripError) -> TripDetail {
        let output: Operations.ConfirmTrip.Output
        do {
            output = try await client.confirmTrip(path: .init(tripId: tripID.rawValue))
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
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case .notFound:
            throw .notFound
        case let .conflict(conflict):
            throw Self.conflictError(code: try? conflict.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.updated(tripID))
        return detail
    }

    public func cancelConfirmation(tripID: TripID) async throws(TripError) -> TripDetail {
        let output: Operations.CancelConfirmation.Output
        do {
            output = try await client.cancelConfirmation(path: .init(tripId: tripID.rawValue))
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
        case let .forbidden(forbidden):
            throw Self.forbiddenError(code: try? forbidden.body.json.code)
        case .notFound:
            throw .notFound
        case let .conflict(conflict):
            throw Self.conflictError(code: try? conflict.body.json.code)
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.updated(tripID))
        return detail
    }

    /// 일정 추가·순서 바꾸기의 400 은 INVALID_SCHEDULE_DAY, SCHEDULE_ORDER_MISMATCH(순서 바꾸기만)와
    /// 그 밖의 입력 오류(BAD_REQUEST, id 목록이 비었을 때 등)다.
    private static func scheduleBadRequestError(code: String?) -> TripError {
        switch code {
        case TripErrorCode.invalidScheduleDay:
            .invalidScheduleDay
        case TripErrorCode.scheduleOrderMismatch:
            .scheduleOrderMismatch
        default:
            .invalidInput
        }
    }
}
