# 아키텍처

- 서버 권위 모델. 상태와 시간은 서버만 바꾸고, 클라이언트는 표시와 입력 요청만 한다.
- 모듈은 책임별 작은 파일. 파일 하나는 300줄 이하를 목표, 500줄 초과 금지.
- 서비스 간 결합은 `Signal` 이벤트로 느슨하게.
- 전역 가변 상태 금지. 서비스는 `Start(ctx)` 하나로 초기화.

```
src/
  shared/
    Config/        Balance, Days, AudioCatalog, Palette
    Net/           Remotes 선언
    Types.luau
    Util/          Signal, Clamp
  server/
    Boot.server.luau
    Core/          RunController, DayClock
    Needs/         ShelterNeeds, PlayerNeeds
    Events/        EventDirector, Catalog/*
    Stations/      각 스테이션
    Healing/       Rituals/*
    Xr/            VrWorld, ArService, HoloTable
    Team/          Lobby, Specialty, Downed
  client/
    Boot.client.luau
    Camera/        ViewModeController
    Input/         Actions
    Senses/        Haptics, Audio, Visual
    Xr/            ArLens, VrSession, HoloView
    Ui/            Clock, Gauges, Result, Settings
```
