# 네트워크와 성능

- RemoteEvent는 `shared/Net/Remotes`에서 이름만 선언하고 서버가 생성한다.
- 서버는 모든 요청을 검증(거리, 쿨다운, 상태)한 뒤 반영한다.
- 수치는 속성(Attribute)으로 복제. 이벤트 알림만 Remote.
- 목표: 모바일 중급기 60fps, 파트 수 3,000 이하, 동시 파티클 이미터 30 이하.
- Server Authority 모드는 이동 물리가 핵심이 아니어서 도입을 제외한다. 이유와 재검토 조건을 `decisions.md`에 기록.
- 플레이어는 `Player.Presence == Connected`가 된 뒤에 판에 들어간다.
