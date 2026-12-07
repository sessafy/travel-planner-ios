//
//  MyProfileEditViewState+Sample.swift
//  My
//

/// 마이 샘플과 같은 사람. 데모·프리뷰와 서버 연동 전 앱 화면에 쓴다.
public extension MyProfileEditViewState {
    static let sample = MyProfileEditViewState(
        nickname: MyViewState.sample.nickname,
        avatar: MyViewState.sample.avatar
    )
}
