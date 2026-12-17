//
//  MemberProfile.swift
//  Domain
//

/// 회원 프로필 아이콘. 단색 6가지와 캐릭터 6가지, 모두 12가지 중 하나다.
///
/// case 는 서버 명세의 `icon` 이름표(디자인의 이름)와 하나씩 맞는다. 서버 표기와의 변환은 Data 가,
/// 화면 표시용 변환은 Feature 가 맡는다. 가입할 때 서버가 단색 중 하나를 무작위로 고른다.
public enum MemberProfile: CaseIterable, Equatable, Sendable {
    case colorLavender
    case colorSky
    case colorYellow
    case colorMint
    case colorPeach
    case colorGray
    case charMomo
    case charCapcap
    case charBobo
    case charPupu
    case charNono
    case charTiti
}
