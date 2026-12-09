//
//  MyProfileEditViewModel.swift
//  My
//

import Domain
import Foundation
import Observation

/// 프로필 변경. 지금 값을 서버에서 채우고 "저장"으로 닉네임·아이콘을 보낸다.
@MainActor
@Observable
public final class MyProfileEditViewModel {
    /// 지금 값을 불러온 상태.
    enum Phase: Equatable {
        case loading
        case loaded
        case failed
    }

    /// - Parameter onSaved: 저장에 성공했을 때. App 이 이전 화면으로 돌아간다.
    public init(memberRepository: any MemberRepository, onSaved: @escaping () -> Void) {
        self.memberRepository = memberRepository
        self.onSaved = onSaved
    }

    private(set) var phase: Phase = .loading
    /// 입력 중인 닉네임. 바꾸면 중복 표시를 지운다.
    var nickname = "" {
        didSet {
            if nickname != oldValue {
                isNicknameDuplicate = false
            }
        }
    }

    var avatar: MyAvatar = .color(.purple)
    /// 저장 중. 이 동안 "저장"과 뒤로 가기를 잠근다.
    private(set) var isSaving = false
    /// 서버가 닉네임 중복(409)이라고 했다. 닉네임을 고치면 `false` 로 돌아간다.
    private(set) var isNicknameDuplicate = false
    /// 알림으로 보여 줄 실패. 알림을 닫으면 `nil` 로 돌린다.
    var failure: MyProfileEditFailure?

    @ObservationIgnored private let memberRepository: any MemberRepository
    @ObservationIgnored private let onSaved: () -> Void
    /// 서버의 지금 프로필. 캐릭터를 고르면 이 색을 그대로 보낸다.
    @ObservationIgnored private var currentProfile: MemberProfile?
    /// 불러온 프로필을 화면 아바타로 바꾼 값. 사용자가 아바타를 바꿨는지 판단한다.
    @ObservationIgnored private var loadedAvatar: MyAvatar?

    /// 닉네임 규칙 위반. 없으면 `nil`.
    var nicknameViolation: NicknameRule.Violation? {
        NicknameRule.validate(nickname)
    }

    /// "저장"을 누를 수 있는지.
    var canSave: Bool {
        phase == .loaded && nicknameViolation == nil && !isSaving
    }

    /// 지금 값을 불러온다. 이미 불러왔으면 입력을 덮어쓰지 않도록 다시 부르지 않는다.
    func load() async {
        guard phase != .loaded else { return }
        phase = .loading
        let member: Member
        do {
            member = try await memberRepository.fetchMe()
        } catch {
            // 화면이 사라져 `.task` 가 취소된 것은 실패가 아니다. 다시 나타나면 다시 불러온다.
            // 약관 미동의(403)는 다시 시도할 수 있는 실패로 둔다. 재동의 이동은 후속 작업이다.
            phase = Task.isCancelled ? .loading : .failed
            return
        }
        nickname = member.nickname
        avatar = MyAvatar(profile: member.profile)
        loadedAvatar = avatar
        currentProfile = member.profile
        phase = .loaded
    }

    /// 닉네임(완성형으로 합친 값)과 아이콘을 저장한다. 성공하면 `onSaved` 를 부른다.
    func save() async {
        guard canSave, let currentProfile else { return }
        isSaving = true
        defer { isSaving = false }

        // 서버 정규식은 완성형 한글만 받는다. 규칙 판정과 같은 NFC 로 합쳐 보낸다.
        let normalizedNickname = nickname.precomposedStringWithCanonicalMapping
        // 아바타를 바꾸지 않았으면 서버 값을 그대로 보낸다(명세: 바꾸지 않은 값도 지금 값 그대로).
        // 대응표에 없는 이름표도 임시 이름표로 바꾸지 않아, 닉네임만 바꾸는 저장이 대응표에 묶이지 않는다.
        let profile = avatar == loadedAvatar ? currentProfile : avatar.memberProfile(keepingColorOf: currentProfile)
        do {
            _ = try await memberRepository.updateProfile(nickname: normalizedNickname, profile: profile)
        } catch {
            switch error {
            case .duplicateNickname:
                isNicknameDuplicate = true
            case .invalidProfile:
                failure = .invalidProfile
            case .termsNotAgreed, .unavailable:
                failure = .retryable
            }
            return
        }
        onSaved()
    }
}
