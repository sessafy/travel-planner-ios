//
//  Project.swift
//  TravelPlannerManifests
//
//  Created by 김영훈 on 9/15/26.
//

import ProjectDescription
import ProjectDescriptionHelpers

/// 앱은 조립만 한다. (App/Sources/DI: 의존성, App/Sources/Navigation: 탭·Route → 화면)
/// 피처는 구현과 Interface 를 모두 연결한다. 구현은 루트 화면을, Interface 는 Route 를 제공한다.
let project = Project.app(
    name: AppConstants.appName,
    dependencies: [
        .module(.feature("Home")),
        .module(.feature("Login")),
        .module(.feature("My")),
        .module(.feature("Trip")),
        .module(.featureInterface("Home")),
        .module(.featureInterface("Login")),
        .module(.featureInterface("My")),
        .module(.featureInterface("Trip")),
        .module(.data),
        .module(.domain),
        .module(.networking),
        .module(.auth),
        .module(.designSystem),
        .module(.navigation),
        .module(.diagnostics),
        .module(.tracking),
        .module(.featureFlags),
        .module(.core("Push")),
        .module(.core("Persistence")),
        // Firebase 는 App 의 어댑터(App/Sources/Diagnostics, Tracking, FeatureFlags)만 쓴다. 모듈은 Firebase 를 모른다.
        .external(name: "FirebaseCrashlytics"),
        .external(name: "FirebaseCore"),
        // IDFA 를 수집하지 않는 제품(GoogleAppMeasurementCore). IdentitySupport 는 넣지 않는다.
        .external(name: "FirebaseAnalyticsCore"),
        .external(name: "FirebaseRemoteConfig"),
        // 소셜 로그인 SDK 도 App 의 어댑터(App/Sources/SocialLogin)만 쓴다.
        .external(name: "KakaoSDKAuth"),
        .external(name: "KakaoSDKCommon"),
        .external(name: "KakaoSDKUser"),
        .external(name: "NidThirdPartyLogin"),
    ],
    testDependencies: [
        // 테스트가 직접 import 하는 모듈. 앱을 거쳐 링크돼도 명시해야 `tuist inspect dependencies` 가 통과한다.
        .module(.data), // CachedItemRepository(캐시 비우기 연결 테스트)
        .module(.diagnostics), // 진단 싱크·브레드크럼 테스트
        .module(.domain), // 캐시 비우기 연결 테스트의 SessionStatus
        .module(.featureFlags), // 플래그 제공자 선택 테스트
        .module(.featureInterface("Login")), // AppRoute 테스트의 LoginRoute
        .module(.featureInterface("My")), // AppRoute 테스트의 MyRoute
        .module(.featureInterface("Trip")), // Route·라우터 테스트의 TripRoute
        .module(.navigation), // AppRoute 테스트
        .module(.networking), // NetworkBreadcrumbAdapter 테스트
        .module(.core("Persistence")), // 로컬 DB·캐시 비우기 연결 테스트
        .module(.tracking), // 이벤트 기록기 테스트
        .external(name: "FirebaseRemoteConfig"), // RemoteConfigFeatureFlagProvider 테스트
        .testing(.diagnostics), // 보고를 기록하는 SpyDiagnosticReporter
        .testing(.domain), // 캐시 비우기 연결 테스트의 StubAuthRepository, StubItemRepository
        .testing(.core("Persistence")), // 캐시 비우기 연결 테스트의 InMemoryItemCache
    ],
    targetSettings: [
        // Firebase 정적 라이브러리의 Objective-C 카테고리를 링크한다.
        "OTHER_LDFLAGS": "$(inherited) -ObjC",
        // dSYM 업로드 스크립트가 Tuist/.build/checkouts 의 SDK 스크립트를 읽는다.
        "ENABLE_USER_SCRIPT_SANDBOXING": "NO",
    ],
    scripts: [
        // 구성에 맞는 GoogleService-Info.plist(Configurations/Firebase/<구성>/)를 번들에 넣는다.
        // 아래 dSYM 업로드가 이 사본을 읽으므로 그보다 앞에 둔다.
        .post(
            path: .relativeToRoot("Scripts/firebase-copy-config.sh"),
            name: "Copy Firebase Config",
            basedOnDependencyAnalysis: false
        ),
        // Staging·Release 이고 GoogleService-Info.plist 가 있을 때만 올린다. 아니면 경고만 남긴다.
        .post(
            path: .relativeToRoot("Scripts/crashlytics-upload-symbols.sh"),
            name: "Upload Crashlytics dSYM",
            inputFileListPaths: [
                .relativeToRoot("Tuist/.build/checkouts/firebase-ios-sdk/Crashlytics/CrashlyticsInputFiles.xcfilelist"),
            ],
            basedOnDependencyAnalysis: false
        ),
    ],
    additionalInfoPlist: [
        // Analytics 가 광고 네트워크(SKAdNetwork)에 앱을 등록하지 않게 한다. 광고 기여 측정을 쓰지 않는다.
        "GOOGLE_ANALYTICS_REGISTRATION_WITH_AD_NETWORK_ENABLED": false,
        // HTTPS 등 OS 제공 암호화만 쓰면 면제다.
        // 자체 암호화를 넣으면 true 로 바꾸고 App Store Connect 에 수출 규정 문서를 낸다.
        "ITSAppUsesNonExemptEncryption": false,
        // 시안이 라이트뿐이라 앱을 라이트로 고정한다. 다크 시안이 오면 이 키를 지우고 색 토큰의 다크 값을 채운다.
        "UIUserInterfaceStyle": "Light",
        // 카카오톡·네이버 앱이 설치돼 있는지 확인해 앱으로 로그인한다. 없으면 SDK 가 웹 로그인으로 넘어간다.
        "LSApplicationQueriesSchemes": [
            "kakaokompassauth",
            "kakaolink",
            "naversearchapp",
            "naversearchthirdlogin",
        ],
        // 네이버 SDK 초기화에 넘긴다. 같은 값이 URL Types 에 등록된다(`AppConstants.socialLoginURLSchemes`).
        "NAVER_LOGIN_URL_SCHEME": .string(AppConstants.naverLoginURLScheme),
        // 공유할 초대 링크의 스킴. 앱 코드는 `AppConstants` 를 볼 수 없어 Info.plist 로 넘긴다(URL Types 와 같은 값).
        // `AppConfiguration.appURLScheme` 이 읽는다.
        "APP_URL_SCHEME": .string(AppConstants.urlScheme),
        // 임시 서버. 도메인·HTTPS 가 정해지면 이 키와 xcconfig 의 API_BASE_URL 값을 되돌린다.
        // 구성별로 나눌 수 없어 Release 에도 들어간다. 배포 전에 반드시 되돌린다.
        "NSAppTransportSecurity": [
            "NSExceptionDomains": [
                "3.106.197.202": [
                    "NSExceptionAllowsInsecureHTTPLoads": true,
                ],
            ],
        ],
    ],
    entitlements: .dictionary([
        // 원격 푸시. 값은 xcconfig 의 APS_ENVIRONMENT(Debug: development, Release: production)다.
        // 실기기에 설치하려면 개발자 계정의 App ID 에 Push Notifications 기능이 켜져 있어야 한다.
        "aps-environment": "$(APS_ENVIRONMENT)",
        // Sign in with Apple. 개발자 계정의 App ID 에 Sign in with Apple 기능이 켜져 있어야 한다.
        "com.apple.developer.applesignin": ["Default"],
    ]),
    extensions: [
        // 알림 표시 전에 payload 의 이미지를 붙인다. payload 규약은 Push 모듈에 있다.
        .notificationService(dependencies: [.module(.core("Push"))]),
    ]
)
