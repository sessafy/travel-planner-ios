//
//  UITestTermsRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 약관 화면을 확인하도록 필수 하나·선택 하나를 돌려주는 `TermsRepository`.
    ///
    /// Release 에는 들어가지 않는다. 스텁 인증으로 실행할 때만 쓴다.
    struct UITestTermsRepository: TermsRepository {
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
                    id: StubTerms.marketingID,
                    kind: .marketing,
                    title: StubTerms.marketingTitle,
                    version: StubTerms.version,
                    isRequired: false,
                    contentURL: nil
                ),
            ]
        }

        func agree(_: [TermsAgreement]) async throws(TermsError) {}
    }

    private enum StubTerms {
        static let serviceID: Int64 = 1
        static let marketingID: Int64 = 2
        static let version = 1
        static let serviceTitle = "UI 테스트 서비스 약관"
        static let marketingTitle = "UI 테스트 마케팅 약관"
    }
#endif
