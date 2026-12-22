# Persistence

기기 안 저장소를 맡는다. 지금은 키-값 설정(UserDefaults)만 이 모듈에 가둔다.
Foundation 외에는 import 하지 않는다(Testing 타깃은 락 때문에 `os` 도 쓴다).
Domain 을 모르므로 엔티티와의 변환은 Data 가 맡는다.

의존 방향: Data → Persistence. Feature 는 이 모듈을 모르고 Domain 의 Repository 프로토콜만 쓴다.
지금 앱이 저장하는 설정은 없다. 설정이 생기면 Domain 에 프로토콜을, Data 에 구현을 두고 App 이 조립한다. 비밀값(토큰 등)은 여기 두지 않고 Auth 의 `KeychainTokenStore` 에 둔다.

> 템플릿에 있던 SwiftData 오프라인 캐시(`LocalDatabase`, `ItemEntity`, `ItemCache`)는 앱이 쓰지 않아 걷어냈다.
> 구조화 데이터 캐시가 필요해지면 git 이력의 그 틀(버전 스키마, 저장소 파일 이름 고정, actor 안의 lazy `ModelContext`,
> 로그아웃 때 캐시 비우기 순서)을 참고해 앱 엔티티로 새로 만든다.

## 구성

| 위치 | 내용 |
|---|---|
| `Sources/PersistenceError.swift` | `encodingFailed`, `decodingFailed`. 원인 에러는 담지 않는다 |
| `Sources/KeyValueStore.swift` | 원시 `Data` 저장 프로토콜(동기) |
| `Sources/SettingKey.swift` | 값 타입과 기본값을 가진 키 |
| `Sources/KeyValueStore+Codable.swift` | `value(for:)`, `setValue(_:for:)`. JSON 인코딩과 기본값 처리 |
| `Sources/UserDefaultsKeyValueStore.swift` | UserDefaults 어댑터. 모든 키 앞에 `persistence.` 를 붙인다 |
| `Testing/Sources/` | `InMemoryKeyValueStore` |
| `Demo/Sources/` | 실행 횟수를 UserDefaults 에 써 재실행 뒤에도 남는지 보는 데모 앱 |

## 동작 규칙

- 어댑터(`UserDefaultsKeyValueStore`)는 원시 `Data` 만 넘긴다. 인코딩·기본값 로직은 protocol extension 에 있어
  `InMemoryKeyValueStore` 로 테스트한다. 어댑터는 디스크에 쓰므로 단위 테스트하지 않는다.
- 값이 없으면 `SettingKey.defaultValue`, 해석하지 못하면 `.decodingFailed` 를 던진다.
- `UserDefaults` 는 SDK 에서 `Sendable` 이 아니라 인스턴스 대신 `suiteName` 만 보관한다.
- 키 이름은 쓰는 쪽(Data 의 Repository)이 `private enum` 에 모은다.
- UserDefaults 는 Required Reason API 다. 앱의 `PrivacyInfo.xcprivacy` 에 `CA92.1`(앱 전용)을 선언해 두었다.
  앱 그룹으로 공유하게 되면 `1C8F.1` 을 더한다.

## 주의

- 기기에는 `persistence.` 접두사 UserDefaults 키가 남는다.
