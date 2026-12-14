//
//  UITestMemberRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain
    import My

    /// UI 테스트가 서버 없이 마이 탭을 그리도록 고정 회원을 돌려주는 `MemberRepository`.
    ///
    /// 앱은 `*Testing` 모듈에 의존할 수 없으므로 DomainTesting 의 스텁 대신 여기 둔다. Release 에는 들어가지 않는다.
    /// 프로필·마케팅 동의를 바꾸면 받은 값으로 바뀐 회원을 보관하고 돌려준다. 값은 메모리에만 둔다.
    ///
    /// `expiringAuth` 가 있으면 마케팅 동의 저장이 세션을 만료시키고 실패한다(`UITestLaunchArgument.sessionExpiresOnMy`).
    /// 마이 탭에서만 할 수 있는 동작에 묶는다. 내 정보 조회는 홈 인사말도 부르므로 홈 동작에 따라 만료 시점이 흔들린다.
    actor UITestMemberRepository: MemberRepository {
        private let expiringAuth: UITestAuthRepository?

        init(expiringAuth: UITestAuthRepository? = nil) {
            self.expiringAuth = expiringAuth
        }

        private var member = Member(
            id: Sample.id,
            nickname: Sample.nickname,
            profile: MemberProfile(color: Sample.color, character: nil),
            provider: .kakao,
            isMarketingAgreed: false
        )

        func fetchMe() async throws(MemberError) -> Member {
            member
        }

        func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member {
            member = Member(
                id: member.id,
                nickname: nickname,
                profile: profile,
                provider: member.provider,
                isMarketingAgreed: member.isMarketingAgreed
            )
            return member
        }

        func updateMarketingAgreement(_ agreed: Bool) async throws(MemberError) -> Member {
            if let expiringAuth {
                await expiringAuth.expire()
                // 실제 저장소도 인증 만료를 `.unavailable` 로 돌려준다(`MemberError`).
                throw .unavailable
            }
            member = Member(
                id: member.id,
                nickname: member.nickname,
                profile: member.profile,
                provider: member.provider,
                isMarketingAgreed: agreed
            )
            return member
        }

        /// 닉네임은 마이 샘플 화면(`MyViewState.sample`)에서 가져와 둘이 어긋나지 않게 한다.
        private enum Sample {
            static let id: Int64 = 1
            static let nickname = MyViewState.sample.nickname
            static let color = "PURPLE"
        }
    }
#endif
