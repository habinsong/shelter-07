# Blender 에셋 목록

id는 `src/shared/Config/AssetIds.luau`, FBX와 GLB는 `assets/export/`.

| 분류 | 에셋 |
|---|---|
| 방 껍데기 | ShellWalls, ShellFloor, ShellCeiling, ShellFixtures, Beam, Lamp, Clock, Hatch |
| 방 모듈 | Hub(거주실), RoomEnd(막다른 방), RoomCorner(모서리 방), Corridor(복도) |
| 게이지와 표지 | Gauge, Sign, SwitchPlate(미사용), SpecPlate(미사용), StoryBoard |
| 필요 설비 | Filter, Pump, Generator, Stove, KitchenCounter, CookPot, Radio, RadioShelf |
| 힐링 | TeaCounter, TeaSet, Bowl, Table, MessTable(식탁 소품과 해먹 위 즉석사진), Plant, MusicShelf, MusicBox, Hammock, Cat |
| 실감 매체 | VrChair, VrHeadset, ArBoard, ArGoggles, HoloEmitter, HoloToken, HoloPin |
| 책상류 | Desk(실감실 컴퓨터 책상), CommsDesk(통신실: 마이크, 전신 키, 녹음기, 헤드폰, 다이얼 패널), Lockers(거주실 4칸 사물함), PipeRack(기계실과 수처리실 벽 배관 랙: 밸브 휠 3개, 압력계), Bulkhead(허브 서쪽과 동쪽 문 격벽 판과 스위치 상자) |
| 캐릭터 착용 | Wear(머리 4종, 모자, 후드, 재킷, 치마. 13개 메시를 부위에 용접) |
| VR 숲 | ForestTerrain, TreePine, TreeBroad, TreeBirch, RockA, RockB, RockC, Log, Fern, GrassTuft |
| VR 바다와 밤 | SeaShore, SeaWater, NightTerrain, NightMoon, NightStars |
| 기후 설비 | DieselGen(디젤 발전기), HatchWorks(해치실 벽·천창·태양광 패널 2기·터빈과 덕트). `tools/hatch_works.py`에서 `assets/blender/HatchWorks.blend`와 `assets/export/HatchWorks.glb`를 생성한다. |

각 모델은 재질 영역별 메시로 나누고 이름 규칙 `<에셋>_<부위>`를 따른다. 색은 `ModelStyle`이 부위 이름으로 정한다.
