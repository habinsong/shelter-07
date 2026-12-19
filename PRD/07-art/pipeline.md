# 에셋 파이프라인

1. 실행 중인 Blender를 Blender MCP로 직접 조작해 모델링한다. 짧은 `bpy` 호출로 오브젝트를 하나씩 만들고 화면(스크린샷)으로 확인하며, 모델링용 스크립트 파일은 프로젝트에 저장하지 않는다.
2. 검증: 메시당 삼각형 20,000 이하, 변환 적용, 면 방향(닫힌 메시의 부호 있는 부피가 양수인지). 면이 뒤집히면 Roblox에서 속이 빈 것처럼 렌더링된다(화분 사례).
3. `.blend`를 `assets/blender/`에 저장하고 그룹별 FBX를 `assets/export/`로 내보낸다(그룹 원점 = 모델 피벗, 바닥 물건은 밑면 y=0, 벽 물건은 뒷면 z=0).
4. Open Cloud로 업로드한다(`SIXTY_<이름>`). 업로드는 사용자 계정에 영구 에셋을 만들므로 승인된 디렉터리만, 필요한 만큼만 한다.
5. 업로드된 id는 `src/shared/Config/AssetIds.luau` 한 곳에서 관리한다. `ServerStorage.SixtyModels`는 Rojo가 동기화하지 않고 장소 파일에 저장된다. 없으면 `Models.spawn`이 `InsertService:LoadAsset`으로 대신 읽는다.
6. 색과 재질은 메시 이름별로 `src/server/World/ModelStyle.luau`에서 입힌다. 눈에 보이는 모든 구조물과 소품은 Blender 모델이며, 코드로 만든 Part는 보이지 않는 충돌 상자뿐이다.
