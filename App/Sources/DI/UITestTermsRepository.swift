//
//  UITestTermsRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 약관 화면을 확인하도록 필수 하나·선택 하나를 돌려주는 `TermsRepository`.
    ///
    /// Release 에는 들어가지 않는다. 스텁 인증으로 실행할 때만 쓴다.
    /// 서버는 1차에 모든 약관을 필수로 주지만, 선택 약관 처리를 함께 확인하려고 하나는 선택으로 둔다.
    /// 동의를 받으면 `agreementMember` 에 알려 내 정보 조회의 약관 미동의를 푼다(재동의 재현).
    struct UITestTermsRepository: TermsRepository {
        var agreementMember: UITestMemberRepository?

        func fetchTerms() async throws(TermsError) -> [Terms] {
            [
                Terms(
                    id: StubTerms.serviceID,
                    kind: .service,
                    title: StubTerms.serviceTitle,
                    version: StubTerms.version,
                    isRequired: true,
                    contentURL: nil
                ),
                Terms(
                    id: StubTerms.optionalID,
                    kind: .age14,
                    title: StubTerms.optionalTitle,
                    version: StubTerms.version,
                    isRequired: false,
                    contentURL: nil
                ),
            ]
        }

        func agree(_: [TermsAgreement]) async throws(TermsError) {
            await agreementMember?.agreeToTerms()
        }
    }

    private enum StubTerms {
        static let serviceID: Int64 = 1
        static let optionalID: Int64 = 2
        static let version = 1
        static let serviceTitle = "UI 테스트 서비스 약관"
        static let optionalTitle = "UI 테스트 선택 약관"
    }
#endif
