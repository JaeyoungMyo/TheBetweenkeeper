# QA 담당자 검토 보고서: 설정창 · 배경음 (2026-12-05)

## 1. 검토 범위

- 설정창: `scripts/ui/settings_panel.gd`, `autoload/settings_service.gd`, `scripts/settings/key_bindings.gd`, `scripts/settings/ui_text.gd`
- 여는 곳 · 입력 충돌: `scripts/ui/pause_menu.gd`, `scripts/ui/main_menu.gd`, `autoload/keyboard_only.gd`, `scripts/storage/player_controller.gd` (`_ensure_actions`)
- 오디오: `autoload/bgm_service.gd` (배경음 루프, 긴급 요청 사이렌, 실패 소리), `autoload/dungeon_manager.gd`
- 관련: `autoload/save_service.gd` (progress 섹션), `scripts/ui/debug_menu.gd` (완전 초기화), `tests/unit/test_settings.gd`, `tests/integration/test_tutorial_slice.gd`
- 기준: `aidlc-docs/construction/settings-window/requirements.md` (SET · GFX · SND · KEY · LNG), TEST.md B-10-1

확인 방법 구분
- [재현] 헤드리스 Godot 임시 스크립트로 직접 실행해 확인
- [코드] 코드 읽기로만 확인

게임 코드는 고치지 않았고 커밋하지 않았다. 재현 스크립트는 scratchpad 에만 있다:
`/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/repro.gd`,
`/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/siren.gd`,
`/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/corrupt.gd`.
재현 스크립트는 `SettingsService.path` 를 `user://qa_*.cfg` 로 바꿔 실제 설정 파일을 건드리지 않게 했다. 전체 테스트는 다시 돌리지 않았다 (코드 변경 없음, 의뢰 시점 203 / 실패 0).

## 2. 결함

### S-1. 메인 메뉴로 나가도 긴급 요청 사이렌이 계속 울린다
- **심각도**: 높음
- **근거**: [재현] `siren.gd`
- **재현 절차**
  1. 게임 중 긴급 요청이 진행 중일 때 (사이렌이 울림) P · ESC 로 메뉴를 연다.
  2. "메인 메뉴로" 를 누른다.
- **기대**: 메인 메뉴에서는 사이렌이 꺼진다.
- **실제**: `main menu: siren=true quest_active=true`. 메인 메뉴에서 사이렌이 계속 반복된다.
- **위치**: `scripts/ui/pause_menu.gd:185-189` (`go_to_menu` 가 `DungeonManager.reset_run()` 을 부르지 않음), `autoload/bgm_service.gd:54-59` (`_process` 는 `quest_active()` 만 본다), `autoload/bgm_service.gd:63-65`
- **추가 영향** [코드]: `DungeonManager._process` (`autoload/dungeon_manager.gd:153-161`) 도 오토로드라 메인 메뉴에서 계속 돈다. 요청 제한 시간이 메인 메뉴에서 흘러 실패하면 `quest_result` → 실패 소리 (`bgm_service.gd:34-36`) 가 메인 메뉴에서 날 수 있고, 걸린 시간 (`_add_play_ms`) 도 계속 쌓인다. 이 상태에서 "튜토리얼" (`main_menu.gd:164-166`, reset_run 없음) 로 들어가면 남은 요청 · 사이렌이 튜토리얼로 넘어갈 수 있다 (코드 추론). "새 게임" · 디버그 완전 초기화는 `reset_run` 을 불러 영향 없음.

### S-2. 설정 파일 값 하나의 형이 틀리면 설정 전체가 버려지고 키보드 탭이 비고 언어가 적용되지 않는다
- **심각도**: 중간
- **근거**: [재현] `repro.gd`, `corrupt.gd`
- **재현 절차**: `settings.cfg` 의 `[options]` 에 `fullscreen="false"` (문자열), `max_fps=144`, `[keys]` 에 `interact=81` 을 두고 게임을 켠다 (`load_settings` → `apply_all`).
- **기대**: 잘못된 값만 기본값으로 바뀌고 나머지 (FPS 144, 키) 는 유지된다 (코드 주석 "손상된 파일 대비").
- **실제**
  - `sanitize` 에서 `SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.` (`settings_service.gd:59`) → 함수가 중단되어 빈 사전을 돌려준다.
  - `_set_values` 도 `'fullscreen'` 접근 오류로 중단 → `max_fps=60`, `keys={}` 로 남는다 (FPS 144 · interact=Q 모두 사라짐).
  - `apply_all` 에서 `KeyBindings.apply_to_input_map({})` 가 `'move_up'` 접근 오류 (`key_bindings.gd:107`) 로 중단 → 뒤의 `TranslationServer.set_locale` · `changed.emit()` 이 실행되지 않는다 (영어 설정도 적용 안 됨).
  - 설정창을 열면 `_refresh` 가 `'move_up'` 오류 (`settings_panel.gd:251`) 로 중단 → 키 버튼 글자가 비고 언어 선택 · 탭 제목 갱신도 안 된다.
- **같은 원인**: `bool()` 은 String · Array 등을 받지 못한다. `vsync`, `fullscreen` 둘 다 해당. (`int()` · `float()` 은 문자열을 0 으로 바꿔 통과: `"144"` 는 144, `"abc"` 음량은 0.0 = 무음.)
- **위치**: `autoload/settings_service.gd:59, 61, 81-91`, `scripts/settings/key_bindings.gd:104-107`

### S-3. 손상 · NaN 음량이 그대로 통과한다
- **심각도**: 낮음
- **근거**: [재현] `repro.gd` (`{"master_volume": nan}` → `master_volume: nan`)
- **기대**: 0~1 로 맞춰진다.
- **실제**: `clampf(NaN, 0, 1)` 이 NaN 을 돌려줘 `volume_to_db` 결과도 NaN 이 버스에 들어간다. 슬라이더 표시 `int(round(nan))` 도 이상값.
- **위치**: `autoload/settings_service.gd:47-54, 64-65`

### S-4. 테스트가 실제 사용자 settings.cfg 의 progress 섹션을 덮는다
- **심각도**: 중간
- **근거**: [코드] + 실제 파일 확인 (`~/.local/share/godot/app_userdata/<프로젝트>/settings.cfg` 에 `[progress] tutorial_done=true` 가 있음)
- **재현 절차**: 테스트 전체를 돌린 뒤 실제 `user://settings.cfg` 를 본다.
- **기대**: 테스트는 실제 사용자 설정 · 진행 파일을 바꾸지 않는다 (`settings_service.gd:27-28` 의 의도).
- **실제**: `tests/integration/test_tutorial_slice.gd:125-126` 이 `room._finish_tutorial()` → `SaveService.mark_tutorial_done()` 으로 실제 파일에 `tutorial_done=true` 를 쓴다. `SaveService.SETTINGS_PATH` 는 상수라 바꿀 수 없다 (`autoload/save_service.gd:42, 59-63`). 개발자 PC 에서 튜토리얼 완료 표시가 테스트 실행만으로 켜진다. `SettingsService` 쪽 (`test_settings.gd`) 은 `TEST_PATH` 를 써서 문제없음.
- **위치**: `autoload/save_service.gd:42`, `tests/integration/test_tutorial_slice.gd:125-126`

### S-5. 손상된 settings.cfg 위에 저장하면 progress 섹션이 사라진다
- **심각도**: 낮음
- **근거**: [재현] `repro.gd` (`after corrupt save: progress=<null>`)
- **재현 절차**: 문법이 깨진 settings.cfg (`[options` 처럼 닫히지 않은 섹션) 에 `[progress] tutorial_done=true` 를 두고 설정창에서 "적용".
- **실제**: `cfg.load` 실패를 무시하고 빈 ConfigFile 로 저장 → `tutorial_done` 표시가 지워진다. 정상 파일에서는 progress 보존을 확인했다 (`after save sections: ["progress", "keys", "options"] ... progress=true`).
- **위치**: `autoload/settings_service.gd:166-168`

### S-6. 조작 안내의 "선반 고르기" 가 이동 키를 바꿔도 방향키로 표시된다
- **심각도**: 낮음 (KEY-05 · KEY-06 불일치)
- **근거**: [재현] `repro.gd` 의 `control_rows` 출력 + [코드]
- **재현 절차**: 설정 → 키보드에서 "위로 이동" 을 W 로 바꾸고 적용 → 메뉴 → 조작 안내.
- **기대**: 선반 안 이동은 이동 키를 따르므로 (KEY-05, `KeyBindings.MIRROR`) 안내도 현재 키를 보여 준다 (KEY-06).
- **실제**: `["선반 고르기", "↑↓ 칸 · ←→ 아이템"]` 고정 문구. 실제로는 선반 안에서 방향키 ↑ 가 더는 동작하지 않고 W 가 동작한다 (`_set_key` 가 이벤트를 지우고 하나만 넣음).
- **위치**: `scripts/ui/pause_menu.gd:15`

### S-7. 없어진 동작의 키가 settings.cfg 에 계속 남는다
- **심각도**: 낮음 (정리 문제)
- **근거**: [재현] `repro.gd` (`[keys] old_action` 이 저장 후에도 남음)
- **실제**: `save_settings` 는 섹션을 지우지 않고 현재 동작만 덮어써서, 예전 버전 동작 (예: 제거된 상점 키) 이 파일에 계속 남는다. 읽을 때는 `sanitize` 가 무시하므로 동작 영향은 없다.
- **위치**: `autoload/settings_service.gd:175-176`

## 3. 확인했는데 문제없던 항목

- 적용 · 취소 · 기본값으로: 적용 전 서비스 값 불변, 취소로 사본 폐기, 기본값으로는 사본만 바꿈 (기존 테스트 + 코드)
- 정상 파일 저장 · 불러오기: options · keys 왕복, progress 섹션 보존 [재현]
- 키 재지정: 겹치면 교환 (interact ← Z 이면 drop_item 이 X), 교환 후 중복 없음, 고정 키 (P · ESC · R · Enter · KP Enter · F1 · 1~6 · KP 1~6) 거부와 안내 문구 [재현]
- 저장값 sanitize: 문자열 키 `"88"` → 88, 음수 · 0 · 고정 키 · 중복은 기본값으로, 기본값과 겹치면 전체 기본값 [재현]
- 이동 키 변경 → `shelf_*` 동기화 (`apply_to_input_map` 의 MIRROR) [코드]
- 오토로드 순서: KeyboardOnly (`_ensure_actions`) 가 SettingsService 보다 먼저라 저장된 키가 기본 등록을 덮는다 (`project.godot:18-21`) [코드]
- 키 입력 대기 중 ESC: `_input` 에서 대기만 취소하고 이벤트를 소비, 설정창은 닫히지 않음. P 는 고정 키 안내만 표시 [코드]
- 메뉴와 ESC 충돌: 설정창이 열려 있으면 `pause_menu._process` 가 바로 돌아가고, ESC · P 로 닫은 같은 프레임은 `closed_by_esc_frame` 가드로 메뉴가 다시 토글되지 않음 [코드]
- 일시정지 중 설정 열기: 설정창 `PROCESS_MODE_ALWAYS`, 닫히면 "계속하기" 로 포커스 복귀 [코드]
- 언어 전환: en 에서 설정창 · 메뉴의 Label · Button 중 번역 안 된 한국어 0건, 키 대기 문구 · 교환 · 고정 키 안내 영어 표시 [재현]. HUD · 튜토리얼 등은 LNG-02 범위 밖
- 그래픽 적용: 전체 화면이면 창 크기 비활성, 창 모드에서 크기 · 가운데 배치, VSync · `Engine.max_fps` 적용, 메뉴의 전체 화면 전환이 같은 값을 저장 [코드, 헤드리스라 실제 창은 미확인]
- 버스: Master · BGM · SFX, 0% 는 -80dB, 사이렌 · 실패 소리는 SFX 버스, 배경음은 BGM 버스 [코드]
- 배경음 루프: OGG `loop = true`, `PROCESS_MODE_ALWAYS` 라 메뉴 · 증강 중에도 계속 [코드]
- 사이렌과 일시정지: 트리가 멈추면 `stream_paused=true` 로 멈추고 풀리면 이어짐 [재현]
- 실패 소리: `result == "failed"` 일 때만 (기존 테스트)
- 디버그 완전 초기화: options · keys 섹션은 건드리지 않고 progress 의 tutorial_done 만 false (SET-07 충족), `reset_run` 으로 사이렌도 꺼짐 [코드]
- `test_settings.gd` 는 `TEST_PATH` 로 바꿔 저장하고 끝에 원래 값 · 경로를 되돌림 [코드]

## 4. 요약

| ID | 내용 | 심각도 | 근거 |
|----|------|--------|------|
| S-1 | 메인 메뉴로 나가도 사이렌 계속 (요청 타이머도 계속) | 높음 | 재현 |
| S-2 | 형이 틀린 값 하나로 설정 전체 손실 · 키보드 탭 깨짐 · 언어 미적용 | 중간 | 재현 |
| S-4 | 튜토리얼 테스트가 실제 settings.cfg progress 를 씀 | 중간 | 코드 + 파일 확인 |
| S-3 | NaN 음량 통과 | 낮음 | 재현 |
| S-5 | 손상 파일 위 저장 시 progress 손실 | 낮음 | 재현 |
| S-6 | 조작 안내 선반 이동 문구가 고정 | 낮음 | 재현 + 코드 |
| S-7 | 없어진 동작 키가 파일에 남음 | 낮음 | 재현 |
