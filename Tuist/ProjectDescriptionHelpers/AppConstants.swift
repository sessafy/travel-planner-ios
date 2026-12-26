//
//  AppConstants.swift
//  ProjectDescriptionHelpers
//
//  Created by 김영훈 on 9/15/26.
//

import ProjectDescription

/// 프로젝트 전역에서 공유하는 값.
///
/// 환경(Debug/Release)에 따라 달라지지 않는 것만 여기에 둔다.
/// 환경마다 갈리는 값은 Configurations/*.xcconfig 로 간다.
public enum AppConstants {
    /// 앱 이름. 템플릿으로 새 프로젝트를 만들 때는 직접 고치지 말고 `Scripts/rename.sh` 로 바꾼다.
    ///
    /// 앱 타깃·워크스페이스 이름과 빌드 설정 APP_NAME 이 모두 이 값에서 나온다.
    /// 워크스페이스 스킴은 "\(appName)-Workspace" 가 되고, 스크립트가 `.claude/scripts/xcbuild.sh` 의
    /// SCHEME, `@testable import`, 헤더 주석까지 함께 바꾼다. 스크립트는 아래 네 값을 옛 값으로 읽는다.
    public static let appName = "TravelPlanner"
    public static let bundleIDPrefix = "com.kyh"
    public static let organizationName = "kyh"
    public static let deploymentTargets: DeploymentTargets = .iOS("17.0")
    /// iPhone 전용이다. `.iOS` 는 iPad·Mac(Designed for iPad)·Vision Pro 까지 포함하므로 쓰지 않는다.
    ///
    /// iPad 를 넣으면 iPad 아이콘·전 방향 지원·멀티태스킹 요건이 업로드 검증에 함께 걸린다.
    public static let destinations: Destinations = [.iPhone]
    /// 앱의 커스텀 URL 스킴(`travelplanner://home/items/42`). `Scripts/rename.sh` 가 앱 이름 소문자로 바꾼다.
    ///
    /// 앱 타깃의 Info.plist(`CFBundleURLTypes`)에만 등록한다. 데모 앱은 등록하지 않는다.
    /// 앱 코드는 스킴을 비교하지 않는다. 테스트·문서의 URL 리터럴은 일관성을 위해 스크립트가 함께 바꾼다.
    public static let urlScheme = "travelplanner"

    /// 앱스토어의 앱 페이지. 앱 타깃의 Info.plist 에만 넣는다.
    public static let appStoreURL = "https://apps.apple.com/app/id6848683770"

    /// 앱과 데모 앱 Info.plist 에 `$(KEY)` 로 넣는 클라이언트 키 이름(`InfoPlist.runnable`).
    ///
    /// 값은 `Configurations/ClientKeys.xcconfig` 에서 온다. 키를 더하거나 뺄 때는
    /// `Configurations/ClientKeys.xcconfig.example` 과 함께 바꾼다. 쓰지 않는 샘플 키는 두 곳에서 지우면 된다.
    /// 환경 설정(`API_BASE_URL`, `LOG_LEVEL`)은 클라이언트 키가 아니므로 여기 두지 않는다.
    public static let clientKeys = [
        "ANALYTICS_APP_KEY",
        "MAP_SDK_KEY",
        "KAKAO_NATIVE_APP_KEY",
        "NAVER_CLIENT_ID",
        "NAVER_CLIENT_SECRET",
    ]

    /// 네이버 앱이 로그인을 마치고 앱으로 돌아올 때 쓰는 URL 스킴. 네이버 개발자 콘솔에 같은 값을 등록한다.
    ///
    /// 비밀이 아니라 키 파일이 아니라 여기 둔다. 앱 코드는 Info.plist 의 `NAVER_LOGIN_URL_SCHEME` 으로 읽는다.
    public static let naverLoginURLScheme = "travelplannernaverlogin"

    /// 소셜 로그인 SDK 가 앱으로 돌아올 때 쓰는 URL 스킴. 앱 타깃에만 등록한다(`InfoPlist.runnable`).
    ///
    /// 카카오는 `kakao{네이티브 앱 키}` 다. 키가 비어 있으면 `kakao-unconfigured` 로 등록한다.
    /// 그대로 두면 `kakao` 만 남아 다른 앱의 `kakao://` 링크를 가로챌 수 있다. 키가 없으면 카카오 SDK 를 초기화하지 않으므로 쓰이지 않는다.
    public static let socialLoginURLSchemes = [
        "kakao$(KAKAO_NATIVE_APP_KEY:default=-unconfigured)",
        naverLoginURLScheme,
    ]

    /// 모듈 이름으로 번들 ID 를 만든다.
    public static func bundleID(for name: String) -> String {
        "\(bundleIDPrefix).\(name.lowercased())"
    }
}
