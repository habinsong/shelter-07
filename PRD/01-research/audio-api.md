# 오디오 API 조사

- 신규 오디오는 `AudioPlayer`(Asset 속성) → `Wire` → `AudioEmitter`(3D) 또는 `AudioDeviceOutput`(2D). 쉼터 전용 그룹의 `AudioListener`를 `CurrentCamera`에 직접 붙인다. [AudioEmitter](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter)의 직계 부모는 위치가 있는 파트여야 하며 폴더 아래에서는 소리가 나지 않는다.
- 거리 감쇠는 `AudioEmitter:SetDistanceAttenuation` / `DistanceAttenuationMode`.
- 한 AudioPlayer를 여러 Emitter에 연결 가능(스피커 여러 개).
- `Sound`는 폐기 아님이나 음향 시뮬레이션 불가. 본 게임은 Audio API만 쓴다.
- 출처: [AudioEmitter](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter), Studio best practices(2026-12-15).
