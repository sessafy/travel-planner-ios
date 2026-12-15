# 리뷰 결정 기록: claude/home-profile-to-my-tab

계획: `docs/plans/2026-12-15-home-profile-to-my-tab.md`

## 확정 결정
- Home 은 탭을 모른다. 프로필 버튼은 `HomeView` 의 `onProfile` 클로저만 부르고, App(`TabRootView`)이 `AppRouter.selectTab(.my)` 로 잇는다. `SessionControlling` 을 클로저로 넘기는 것과 같은 기준이다.
- `selectTab(_:)` 은 탭 막대를 누른 것과 같다. 각 탭의 스택과 떠 있는 모달을 건드리지 않는다.

## 라운드 이력
### 1라운드 (기준: 1caf12e + 커밋 안 된 변경)
- Blocker·Should fix 없음.
- R1-1 반영: 모달이 그대로인지 확인하는 테스트(`selectTab_withPresented_keepsModal`)를 더했다. 계획의 "스택·모달 유지"와 맞춘다.
- R1-2 보류: `selectTab_my_selectsMyTab` 은 단순하지만 프로필 → 마이 연결의 최소 계약이라 남긴다.
