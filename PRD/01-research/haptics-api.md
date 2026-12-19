# 햅틱 API 조사

출처: [HapticEffect 문서](https://create.roblox.com/docs/reference/engine/classes/HapticEffect), [DevForum 베타 공지](https://devforum.roblox.com/t/studio-beta-introducing-new-haptics-effects-and-apis/3606858), [HapticService](https://create.roblox.com/docs/reference/engine/classes/HapticService)

- `HapticEffect`: Type(`UIHover`, `UIClick`, `UINotification`, `GameplayExplosion`, `GameplayCollision`, `Custom`), Looped, Position, Radius, Play/Stop, `SetWaveformKeys(FloatCurveKey[])`(시간 ms, 값 0~1), Ended 이벤트.
- GuiButton의 `HoverHapticEffect`, `PressHapticEffect`로 코드 없이 UI 햅틱 연결.
- 지원: 모바일, 게임패드, VR 컨트롤러. 미지원: Android 11 이하, macOS 15+ 컨트롤러 등.
- **제한: 문서 기준 Studio 베타에서는 로컬 실행만 가능, 프로덕션 경험에서는 사용 불가.** 출시 시점 확인 필요.
- `HapticService`는 유지보수만. 클라이언트 전용. 사용자 설정 강도로 스케일된다.
- 동시 재생 100개 미만 권장.

## 결정
- `HapticFacade` 한 모듈이 뒤에서 `HapticEffect` → `HapticService` → 없음 순으로 폴백한다.
- 햅틱 미지원 기기에서도 같은 사건을 카메라 흔들림, 소리 저음, 화면 가장자리 진동으로 전달한다(의사 햅틱).
