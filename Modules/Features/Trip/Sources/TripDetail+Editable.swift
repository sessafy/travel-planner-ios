//
//  TripDetail+Editable.swift
//  Trip
//

import Domain

extension TripDetail {
    /// 이름·기간을 수정할 수 있는지. 확정 전이고 아직 시작하지 않은 여행만 된다.
    ///
    /// 서버는 수정에도 만들기와 같은 기간 규칙을 적용해 시작일이 오늘(한국 시간)보다 앞이면 거절한다
    /// (명세 `PUT /trips/{tripId}` 400 "만들기와 같음"). 상세 메뉴와 수정 화면이 같은 판정을 쓴다.
    func isEditable(today: LocalDate) -> Bool {
        phase == .collecting && startDate >= today
    }
}
