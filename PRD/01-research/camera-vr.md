# 카메라 조사

- 1인칭/3인칭은 `Player.CameraMode`, `CameraMinZoomDistance/MaxZoomDistance`, 커스텀 카메라로 구현 가능.
- VRService 대응은 **범위 밖**. 게임 속 XR 장비로 대체한다. (출처: [VRService](https://create.roblox.com/docs/reference/engine/classes/VRService))
- 1인칭 강제는 MaxZoom 0.5로 한다는 포럼 보고가 있으나 연식이 있다. 본 게임은 자체 `ViewMode` 컨트롤러가 `CameraSubject`와 `CFrame`을 직접 제어한다.
