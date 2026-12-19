# 햅틱 디자인

`HapticFacade`가 유일한 진입점이다. 게임 코드는 의미 이름만 호출한다.

| 이름 | 용도 | 내부 매핑 |
|---|---|---|
| `Tick` | 레버/다이얼 눈금 | UIClick |
| `Pulse` | 심박, 화분 성장 | Custom 파형 |
| `Rumble` | 진동 이벤트 | GameplayExplosion + 카메라 흔들림 |
| `Crank` | 크랭크 연속 | Custom 반복 |
| `Purr` | 고양이 | Custom 저진폭 |
| `Sway` | 해먹 | Custom 사인 파형 |
| `Hand` | 컵 건네기 | UINotification |

## 폴백 순서
1. `HapticEffect`가 실제로 재생되면 사용.
2. 안 되면 `HapticService:SetMotor` 사용(게임패드/모바일).
3. 그것도 없으면 의사 햅틱: 카메라 흔들림, FOV 미세 변화, 저음 SFX.

## 안전
- 연속 진동은 최대 4초 후 2초 휴지. 사용자 설정이 0이면 완전히 끈다.
- 동시 재생 16개 이하.
