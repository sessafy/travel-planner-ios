# Firebase 설정 파일

구성마다 Firebase 콘솔에서 받은 `GoogleService-Info.plist` 를 둔다. 이 저장소는 커밋하지 않는다(`.gitignore`).

- 로컬: Firebase 콘솔(프로젝트 설정 > 내 앱)에서 받아 아래 경로에 둔다. 없어도 빌드·테스트는 되고 Firebase 만 꺼진다.
- 배포: 저장소 시크릿 `GOOGLE_SERVICE_INFO_PLIST` 에 파일 원문을 넣으면 `deploy.yml` 이 아래 Release 경로에 쓰고 끝나면 지운다.
  나눈 뒤 Staging 파일도 시크릿으로 넣으려면 `Scripts/release.sh write-secrets` 에 같은 방식으로 더한다.

```
Configurations/Firebase/
  Release/GoogleService-Info.plist   번들 ID <앱 번들 ID> 로 등록한 Firebase 앱
```

지금은 Staging 이 Release 와 번들 ID 를 같이 쓴다(`Staging.xcconfig` 의 `BUNDLE_ID_SUFFIX` 가 비어 있다).
`Staging/` 폴더가 없으면 Staging 빌드도 `Release/` 파일을 쓴다. 나중에 나누려면 `BUNDLE_ID_SUFFIX = .stg` 로 바꾸고,
`<앱 번들 ID>.stg` 로 등록한 Firebase 앱의 파일을 `Staging/GoogleService-Info.plist` 에 둔다.

- 앱 빌드 단계의 `Scripts/firebase-copy-config.sh` 가 지금 구성의 파일을 앱 번들에 복사한다.
  파일이 없으면 번들에서도 지우고, Firebase 는 초기화를 건너뛰어 로그로만 동작한다(`FirebaseBootstrap`).
- Debug 는 Firebase 를 쓰지 않으므로 폴더를 두지 않는다.
- 같이 쓰는 동안은 QA 빌드의 크래시·이벤트가 운영 지표에 섞인다. 나눌 때는 같은 Firebase 프로젝트의 두 앱으로
  등록해도, 프로젝트를 나눠도 된다. 섞이지 않게 하려면 프로젝트를 나눈다.
