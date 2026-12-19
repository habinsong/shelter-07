# 오디오 디자인

- 모든 오디오는 Audio API. 3D는 `AudioEmitter`, UI는 `AudioDeviceOutput`.
- 에셋 id는 `shared/Config/AudioCatalog.luau` 한 곳에서 관리. 비어 있으면 무음 폴백(오류 없음).
- 평온이 낮으면 `AudioEqualizer` 고역을 줄여 먹먹하게. 높으면 열림.
- 방 안 잔향은 `AudioReverb` 한 개를 마스터에 둔다.
- 위치 있는 소리: 누수 방울, 라디오, 환기구 바람, 화분 근처 흙, 발전기 웅웅.
- 미디어: 라디오 방송(방송 슬롯 5개), 음악 상자 곡 3개. 저작권 문제 없는 에셋만 사용하고 출처를 `PRD/07-art/audio-sources.md`에 기록.
