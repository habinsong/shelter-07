# 오디오 API 조사

- 신규 오디오는 `AudioPlayer`(Asset 속성) → `Wire` → `AudioEmitter`(3D) 또는 `AudioDeviceOutput`(2D). 3D는 `SoundService.DefaultListenerLocation`을 Camera 또는 Character로 설정.
- 거리 감쇠는 `AudioEmitter:SetDistanceAttenuation` / `DistanceAttenuationMode`.
- 한 AudioPlayer를 여러 Emitter에 연결 가능(스피커 여러 개).
- `Sound`는 폐기 아님이나 음향 시뮬레이션 불가. 본 게임은 Audio API만 쓴다.
- 출처: [AudioEmitter](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter), Studio best practices(2026-12-15).
