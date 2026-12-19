# 입력과 플랫폼

- 입력은 Input Action System(`InputContext`, `InputAction`)으로 정의. `UserInputService`로 게임 입력을 직접 읽지 않는다.
- 액션: Move, Look, Interact(길게/탭), Secondary, ToggleView, Gadget, Emote1~4, Menu.
- 안내 문구는 `UserInputService.PreferredInput` 기준(키보드/패드/터치)으로 바꾼다.
- 모바일: 상호작용 버튼 1개 + 시점 전환 1개. 나머지는 월드 터치.
- 패드: 햅틱 풀 지원. 모바일: 단일 모터 파형 단순화.
- PC: 마우스 시선, 키 이름은 표시하되 아이콘 아닌 글자 한 단어.
