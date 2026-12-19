# 편집 모드 미리보기

대피소와 VR 월드, UI는 코드가 만든다. Play 없이도 Studio 편집 화면에서 보이도록 같은 코드로 미리보기를 만들어 저장해 둔다. 새 구성요소를 만들 때마다 이 미리보기에 들어가야 한다.

## 만드는 법 (Studio 명령창 또는 `execute_luau` Edit)

3D 월드(대피소, 소품, VR 월드):

```lua
local SSS = game.ServerScriptService
local o = SSS.Server:Clone(); o.Name = "PvTmp"; o.Parent = SSS
print(require(o.World.Preview).run()) -- BasePart 개수
o:Destroy()
```

UI(HUD, 팝업, 로비 화면):

```lua
local SPS = game.StarterPlayer.StarterPlayerScripts
local c = SPS.Client:Clone(); c.Name = "ClientTmp"; c.Parent = SPS
print(require(c.Ui.Gallery).run()) -- 장면별 ok/실패
c:Destroy()
```

코드를 고칠 때마다 다시 실행한다. 폴더를 복제해서 불러오므로 Studio 재시작이 필요 없다.

## 구조

| 파일 | 역할 |
|---|---|
| `server/World/Assemble.luau` | 월드 빌더 목록. Boot(Play)와 Preview가 같은 목록을 사용한다. 다시 만들기 전에 `Shelter`, `VrWorlds`를 지운다 |
| `server/World/Preview.luau` | 편집 모드에서 Assemble을 실행한다. `Remotes`, `ShelterState`는 저장본에서 제외한다 |
| `client/Ui/Root.luau` | UI가 붙는 곳(PlayerGui 또는 StarterGui)과 "나"(LocalPlayer 또는 데모 폴더). 모든 UI 모듈이 사용한다 |
| `client/Ui/Zones.luau` | HUD 구역(왼쪽 상태, 가운데 시간과 할 일, 오른쪽 말풍선)과 좁은 화면용 `UIScale`. 미리보기의 `Fit` 값은 Gallery를 실행한 시점의 뷰포트 폭으로 굳는다 |
| `client/Ui/Gallery.luau` | UI 모듈을 데모 상태로 실행하고, 가짜 리모트로 서버 이벤트를 일으켜 팝업 코드를 태운 뒤 결과를 StarterGui에 복사한다 |

## 편집 화면에서 보는 법과 알려진 한계

- 3D: 대피소는 원점 근처, VR 월드는 (400, 200/600/1000, 400).
- UI: `StarterGui`의 `TimeHud`, `NeedsHud`, `Objective`, `Speech`는 켜져 있다. 나머지(`Gain`, `Choice_Open`, `Choice_Result`, `Banner_Breach`, `Tuner`, `Ending`, `StoryCard`, `Lobby_Title`, `Lobby_Party`, `Lobby_Wardrobe`)는 Explorer에서 `Enabled`를 켜서 한 장씩 본다. 겹치므로 하나씩 켠다.
- 미리보기 ScreenGui에는 속성 `EditPreview`가 붙는다. Play 때 `Root.clearPreview()`가 지운다.
- 미리보기에서 Studio로 직접 옮긴 위치와 색은 코드와 무관하므로 수정은 `src/`에서 진행한다.
- `ViewButton`은 터치 기기에서만 만들어져서 미리보기에 없다.
- 편집 화면 조명은 게임(`LampRig`)보다 밝아 색이 연하게 표시된다.
- Studio 뷰포트가 게임 화면보다 좁으면 HUD가 겹친다(좁은 화면의 실제 문제이기도 하다. `critique-log.md`).
- 미리보기를 만든 뒤에는 `save_place`로 저장해야 다음 열기에서도 유지된다.
- `shared` 폴더(`ReplicatedStorage.Shared`)도 복제해서 사용하므로, 공유 설정을 고친 것도 바로 반영된다.
- 편집 모드에서는 `RunService:IsServer()`가 false이고 `LocalPlayer`는 있지만 `PlayerGui`가 없다. 새 코드를 만들 때 이 둘 대신 `RunService:IsRunning()`으로 구분하며, 게임 스크립트에서 `RunService:IsEdit()`는 호출할 수 없다(권한 오류).
