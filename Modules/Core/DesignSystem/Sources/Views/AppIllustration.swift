//
//  AppIllustration.swift
//  DesignSystem
//

import SwiftUI

/// 화면에 들어가는 캐릭터 일러스트(Figma「1차 화면 디자인」).
///
/// 에셋은 DesignSystem 번들에 있으므로 Tuist가 만든 접근자로만 읽는다.
/// 피처는 생성 파일의 이름(`DesignSystemAsset`)에 의존하지 않고 이 열거형과 `AppIllustrationImage`만 쓴다.
/// 같은 그림을 여러 화면이 쓰므로 화면 이름이 아니라 그림 내용으로 이름을 붙인다.
public enum AppIllustration: CaseIterable, Sendable {
    /// 모자를 쓰고 지도와 캐리어를 든 캐릭터. 스플래시·로그인.
    case traveler
    /// 모자를 덮고 자는 캐릭터. 홈 여행 없음.
    case sleeping
    /// 선글라스를 쓴 파란 캐릭터. 홈 여행 카드.
    case sunglasses
    /// 지도를 펴고 물음표를 띄운 초록 캐릭터. 홈 여행 카드·후보 카드·오류.
    case curious
    /// 카메라를 든 보라 캐릭터. 여행 만들기·반응 완료.
    case camera
    /// 깃발을 든 캐릭터. 생성 완료·장소 제안.
    case flag
    /// 버블티를 든 노란 캐릭터. 일정 확정 완료.
    case boba
    /// 꽃 모자를 쓴 노란 캐릭터. 초대 링크 진입.
    case sunHat
    /// 엎드려 지친 보라 캐릭터. 회원 탈퇴.
    case tired

    var asset: DesignSystemImages {
        switch self {
        case .traveler: DesignSystemAsset.illustrationTraveler
        case .sleeping: DesignSystemAsset.illustrationSleeping
        case .sunglasses: DesignSystemAsset.illustrationSunglasses
        case .curious: DesignSystemAsset.illustrationCurious
        case .camera: DesignSystemAsset.illustrationCamera
        case .flag: DesignSystemAsset.illustrationFlag
        case .boba: DesignSystemAsset.illustrationBoba
        case .sunHat: DesignSystemAsset.illustrationSunHat
        case .tired: DesignSystemAsset.illustrationTired
        }
    }
}
