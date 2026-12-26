//
//  UITestAppConfigRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 앱 설정을 받도록 고정 값을 돌려주는 `AppConfigRepository`. Release 에는 들어가지 않는다.
    struct UITestAppConfigRepository: AppConfigRepository {
        /// `true` 면 어떤 빌드든 업데이트가 필요하다(`UITestLaunchArgument.updateRequired`).
        let requiresUpdate: Bool
        let isReviewLoginEnabled: Bool

        func fetchConfig(build _: Int?) async throws(AppConfigError) -> AppConfig {
            AppConfig(isReviewLoginEnabled: isReviewLoginEnabled, minimumBuild: requiresUpdate ? .max : .min)
        }
    }
#endif
