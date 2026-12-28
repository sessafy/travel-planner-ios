//
//  ColorTokens.swift
//  DesignSystem
//

import SwiftUI

// MARK: - 1단계: 원시 팔레트 (Primitive)

/// 브랜드가 보유한 원색 목록.
///
/// 화면 코드는 직접 참조하지 않는다. 항상 아래 `ColorTokens`의 시맨틱 토큰만
/// 사용해야 팔레트 교체 시 영향 범위가 이 파일로 한정된다.
/// 그래서 모듈 밖으로 공개하지 않는다. 규칙을 문서가 아니라 컴파일러가 지킨다.
/// 다른 팔레트가 필요한 테마는 `ColorTokens` 를 직접 구성한다.
enum ColorPalette {
    // 값의 출처: Figma「1차 디자인 가이드」(node 73-2) 02 컬러. 비슷한 색은 가이드가 하나로 통일했다.

    /// Gray · 텍스트 · 선 / Background
    /// White. 화면·카드 배경.
    static let neutral0 = Color(rgb: 0xFFFFFF)
    /// Surface. 정보 박스·메모.
    static let neutral50 = Color(rgb: 0xF8F8FA)
    /// Divider. 구분선·카드 테두리.
    static let neutral100 = Color(rgb: 0xF1F1F5)
    /// Gray Button. 취소·닫기 버튼.
    static let neutral150 = Color(rgb: 0xF2F2F5)
    /// Border. 입력·보조 버튼 테두리.
    static let neutral200 = Color(rgb: 0xDADAE2)
    /// Gray 400. 안내 문구·보조 아이콘.
    static let neutral400 = Color(rgb: 0x9A9AA5)
    /// Gray 500. 설명·날짜·주소·비선택.
    static let neutral500 = Color(rgb: 0x757575)
    /// Gray 700. 칩·보조 본문.
    static let neutral700 = Color(rgb: 0x4A4A55)
    /// Gray 900. 제목·본문·아이콘.
    static let neutral900 = Color(rgb: 0x1A1A1A)

    /// Primary · 라일락
    /// Lilac 50. 선택 칩·안내 배경.
    static let brand50 = Color(rgb: 0xF8F1FE)
    /// Lilac 100. 확정 배지·진행 트랙.
    static let brand100 = Color(rgb: 0xEEDFFC)
    /// Lilac 300. 기본 버튼·번호 원.
    static let brand300 = Color(rgb: 0xD4BBF7)
    /// Lilac 400. 선택 테두리·탭 밑줄.
    static let brand400 = Color(rgb: 0xB48BE8)
    /// Lilac 600. 선택·강조 텍스트.
    static let brand600 = Color(rgb: 0x6A35A8)
    /// Lilac 900. 기본 버튼 글자.
    static let brand900 = Color(rgb: 0x3B1A5E)

    /// Brand (소셜 로그인 버튼, 고정)
    static let kakaoYellow = Color(rgb: 0xFEE500)
    /// 카카오 공식 로그인 버튼 리소스의 심볼·글자 색.
    static let kakaoLabel = Color(rgb: 0x191919)
    static let naverGreen = Color(rgb: 0x03C75A)
    /// Apple 로그인 버튼의 글자·테두리. 가이드가 순수한 검정이나 흰색만 허용한다.
    static let appleBlack = Color(rgb: 0x000000)

    /// Danger
    /// Danger BG. 삭제 버튼.
    static let dangerBackground = Color(rgb: 0xFBD9DC)
    /// Danger Text. 삭제 버튼 글자.
    static let dangerText = Color(rgb: 0x9B1C2B)

    // Status (가이드에 없는 상태 색. 배너·토스트 전용이라 기존 값을 유지한다)
    static let greenSubtle = Color(rgb: 0xE3F7EF)
    static let green = Color(rgb: 0x0F7A55)

    static let amberSubtle = Color(rgb: 0xFFF3DC)
    static let amber = Color(rgb: 0xA35C00)

    /// 정보 상태 색. 브랜드가 보라로 바뀌기 전 파랑을 그대로 유지한다.
    static let blueSubtle = Color(rgb: 0xE3ECFE)
    static let blue = Color(rgb: 0x1557D8)

    /// Dim. 시트 뒤 배경(50%).
    static let dim = Color(rgb: 0x111118)

    static let black = Color(rgb: 0x000000)

    // Avatar (프로필 단색 아바타)
    // 86:2248 캡처에서 표본을 떠 캡처의 옅어짐을 되돌린 근사값이다. 보라는 brand300 과 같다.
    // Figma 값과 대조가 필요하다(리뷰 기록 참고).
    static let avatarBlue = Color(rgb: 0xA3C6F5)
    static let avatarYellow = Color(rgb: 0xF5D983)
    static let avatarGreen = Color(rgb: 0xB4DDB2)
    static let avatarOrange = Color(rgb: 0xF6C2AE)
    static let avatarGray = Color(rgb: 0xCECED8)
}

// MARK: - 2단계: 시맨틱 토큰 (Semantic)

/// 역할 기반 색상 토큰.
///
/// 값 타입이므로 테마별 인스턴스를 만들어 `Theme`에 주입할 수 있다.
public struct ColorTokens {
    public init(
        background: Color,
        backgroundElevated: Color,
        surface: Color,
        surfacePressed: Color,
        surfaceMuted: Color,
        textPrimary: Color,
        textBody: Color,
        textSecondary: Color,
        textTertiary: Color,
        textDisabled: Color,
        border: Color,
        borderStrong: Color,
        separator: Color,
        accent: Color,
        accentPressed: Color,
        accentDisabled: Color,
        accentSubtle: Color,
        onAccent: Color,
        accentText: Color,
        accentBorder: Color,
        accentLine: Color,
        accentBadge: Color,
        accentSelected: Color,
        socialKakao: Color,
        onSocialKakao: Color,
        socialNaver: Color,
        onSocialApple: Color,
        success: Color,
        successSubtle: Color,
        warning: Color,
        warningSubtle: Color,
        danger: Color,
        dangerSubtle: Color,
        info: Color,
        infoSubtle: Color,
        overlay: Color,
        controlKnob: Color,
        avatarPurple: Color,
        avatarBlue: Color,
        avatarYellow: Color,
        avatarGreen: Color,
        avatarOrange: Color,
        avatarGray: Color
    ) {
        self.background = background
        self.backgroundElevated = backgroundElevated
        self.surface = surface
        self.surfacePressed = surfacePressed
        self.surfaceMuted = surfaceMuted
        self.textPrimary = textPrimary
        self.textBody = textBody
        self.textSecondary = textSecondary
        self.textTertiary = textTertiary
        self.textDisabled = textDisabled
        self.border = border
        self.borderStrong = borderStrong
        self.separator = separator
        self.accent = accent
        self.accentPressed = accentPressed
        self.accentDisabled = accentDisabled
        self.accentSubtle = accentSubtle
        self.onAccent = onAccent
        self.accentText = accentText
        self.accentBorder = accentBorder
        self.accentLine = accentLine
        self.accentBadge = accentBadge
        self.accentSelected = accentSelected
        self.socialKakao = socialKakao
        self.onSocialKakao = onSocialKakao
        self.socialNaver = socialNaver
        self.onSocialApple = onSocialApple
        self.success = success
        self.successSubtle = successSubtle
        self.warning = warning
        self.warningSubtle = warningSubtle
        self.danger = danger
        self.dangerSubtle = dangerSubtle
        self.info = info
        self.infoSubtle = infoSubtle
        self.overlay = overlay
        self.controlKnob = controlKnob
        self.avatarPurple = avatarPurple
        self.avatarBlue = avatarBlue
        self.avatarYellow = avatarYellow
        self.avatarGreen = avatarGreen
        self.avatarOrange = avatarOrange
        self.avatarGray = avatarGray
    }

    // Surface
    public var background: Color
    public var backgroundElevated: Color
    public var surface: Color
    public var surfacePressed: Color
    /// 비활성/보조 영역 배경. 후보 메모 박스 배경에도 쓴다.
    public var surfaceMuted: Color

    /// Content
    public var textPrimary: Color
    /// 메모 박스 글자, 비선택 칩 글자처럼 제목보다 한 단계 옅은 본문.
    public var textBody: Color
    public var textSecondary: Color
    /// 플레이스홀더와 장식 아이콘 전용.
    ///
    /// 흰 배경 대비가 약 2.8:1이라 본문·보조 텍스트 기준을 통과하지 못한다.
    /// 시안 의도대로 값을 유지하는 대신 대비 검사 목록에서 제외했다. 읽어야 하는 글자에는 쓰지 않는다.
    /// 아이콘은 배너 닫기(접근성 라벨이 있다)와 상태 화면 아이콘(제목이 같은 뜻을 전한다)처럼
    /// 옆의 글자나 라벨이 뜻을 전하는 곳에만 쓴다.
    public var textTertiary: Color
    public var textDisabled: Color

    /// Line
    /// 카드 테두리.
    public var border: Color
    /// 입력 밑줄, 칩, 외곽선 버튼 테두리.
    ///
    /// 흰 배경 대비가 약 1.4:1로 비텍스트 기준(3:1)에 못 미친다. 시안 의도라 값을 유지하고 대비 검사에서 제외했다.
    /// 컨트롤은 라벨·플레이스홀더 글자로 식별되게 한다.
    public var borderStrong: Color
    public var separator: Color

    // Interactive
    /// 큰 버튼, 탭바 + 원처럼 `onAccent` 글자를 올리는 채움 색.
    ///
    /// 흰 배경 대비가 낮아(약 1.7:1) 글자·아이콘·선 색으로 쓰지 않는다. 그런 용도는 `accentText`를 쓴다.
    /// 채움 위 글자로 식별되므로 비텍스트 대비 검사에서 제외했다.
    public var accent: Color
    public var accentPressed: Color
    public var accentDisabled: Color
    /// 일러스트 자리표시자, 강조 배지의 옅은 배경.
    public var accentSubtle: Color
    /// 강조 채움(`accent`, `accentBadge`) 위에 놓이는 콘텐츠 색.
    public var onAccent: Color
    /// 흰 배경 위 강조 글자·아이콘 색.
    public var accentText: Color
    /// 포커스 밑줄, 선택된 탭 밑줄, 선택된 칩 테두리.
    public var accentBorder: Color
    /// 일정 번호 사이 점선 연결선.
    public var accentLine: Color
    /// 인원 배지 배경.
    public var accentBadge: Color
    /// 선택된 칩 배경.
    public var accentSelected: Color

    /// Social
    public var socialKakao: Color
    /// 카카오 로그인 버튼 글자.
    public var onSocialKakao: Color
    public var socialNaver: Color
    /// Apple 로그인 버튼 글자·테두리.
    public var onSocialApple: Color

    // Status
    public var success: Color
    public var successSubtle: Color
    public var warning: Color
    public var warningSubtle: Color
    public var danger: Color
    public var dangerSubtle: Color
    public var info: Color
    public var infoSubtle: Color

    /// Etc
    public var overlay: Color
    /// 컨트롤 손잡이처럼 라이트/다크 모두 동일하게 유지되는 색.
    public var controlKnob: Color

    // Avatar
    // 프로필 단색 아바타 배경. 글자를 올리지 않는 장식 채움이라 대비 검사 목록에 넣지 않는다.
    public var avatarPurple: Color
    public var avatarBlue: Color
    public var avatarYellow: Color
    public var avatarGreen: Color
    public var avatarOrange: Color
    public var avatarGray: Color
}

public extension ColorTokens {
    /// 시안 팔레트 기본 토큰 세트.
    ///
    /// 시안이 라이트뿐이라 앱은 라이트로 고정한다(`UIUserInterfaceStyle = Light`).
    /// 그래도 다크 칸에 라이트와 같은 값을 넣어 두는 이유: 다크 대비·스냅샷 테스트가 의미를 유지하고,
    /// 다크 시안이 오면 `fixed(_:)` 호출을 `Color(light:dark:)`로 바꾸기만 하면 된다.
    static let standard = ColorTokens(
        background: fixed(ColorPalette.neutral0),
        backgroundElevated: fixed(ColorPalette.neutral0),
        surface: fixed(ColorPalette.neutral0),
        surfacePressed: fixed(ColorPalette.neutral150),
        surfaceMuted: fixed(ColorPalette.neutral50),

        textPrimary: fixed(ColorPalette.neutral900),
        textBody: fixed(ColorPalette.neutral700),
        textSecondary: fixed(ColorPalette.neutral500),
        textTertiary: fixed(ColorPalette.neutral400),
        textDisabled: fixed(ColorPalette.neutral400),

        border: fixed(ColorPalette.neutral100),
        borderStrong: fixed(ColorPalette.neutral200),
        separator: fixed(ColorPalette.neutral100),

        accent: fixed(ColorPalette.brand300),
        // 시안에 눌림 상태가 없어 한 단계 짙게 정했다.
        accentPressed: fixed(ColorPalette.brand400),
        // 디자인 최종(17_5.2)의 비활성 "일정 확정하기"는 회색 채움에 Gray 400 글자다.
        accentDisabled: fixed(ColorPalette.neutral150),
        accentSubtle: fixed(ColorPalette.brand50),
        onAccent: fixed(ColorPalette.brand900),
        accentText: fixed(ColorPalette.brand600),
        accentBorder: fixed(ColorPalette.brand400),
        // 가이드에 점선 연결선 색이 따로 없어 진행 트랙과 같은 Lilac 100 으로 통일했다.
        accentLine: fixed(ColorPalette.brand100),
        accentBadge: fixed(ColorPalette.brand100),
        accentSelected: fixed(ColorPalette.brand50),

        socialKakao: fixed(ColorPalette.kakaoYellow),
        onSocialKakao: fixed(ColorPalette.kakaoLabel),
        socialNaver: fixed(ColorPalette.naverGreen),
        onSocialApple: fixed(ColorPalette.appleBlack),

        success: fixed(ColorPalette.green),
        successSubtle: fixed(ColorPalette.greenSubtle),
        warning: fixed(ColorPalette.amber),
        warningSubtle: fixed(ColorPalette.amberSubtle),
        danger: fixed(ColorPalette.dangerText),
        dangerSubtle: fixed(ColorPalette.dangerBackground),
        info: fixed(ColorPalette.blue),
        infoSubtle: fixed(ColorPalette.blueSubtle),

        overlay: fixed(ColorPalette.dim.opacity(0.5)),
        controlKnob: ColorPalette.neutral0,

        avatarPurple: fixed(ColorPalette.brand300),
        avatarBlue: fixed(ColorPalette.avatarBlue),
        avatarYellow: fixed(ColorPalette.avatarYellow),
        avatarGreen: fixed(ColorPalette.avatarGreen),
        avatarOrange: fixed(ColorPalette.avatarOrange),
        avatarGray: fixed(ColorPalette.avatarGray)
    )
}

private extension ColorTokens {
    /// 라이트와 다크에 같은 값을 넣는다. `standard` 주석 참고.
    nonisolated static func fixed(_ color: Color) -> Color {
        Color(light: color, dark: color)
    }
}
