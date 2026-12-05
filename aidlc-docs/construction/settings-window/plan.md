# 설정창 v2 구현 계획 (AI-DLC Code Generation Plan)

**상태**: 승인 대기
**요구사항**: `requirements.md` v2

| 단계 | 작업 | 파일 | 요구 |
|------|------|------|------|
| [ ] 1 | 오디오 버스 Master · BGM · SFX 구성, BgmService 를 BGM 버스로 | `default_bus_layout.tres`, `autoload/bgm_service.gd` | SND-01~03 |
| [ ] 2 | SettingsService v2: 값 (그래픽 4, 사운드 3, 언어, 키) · 기본값 · 범위 보정 · 적용 (`apply_all`) · 저장/읽기. v1 `bgm_on` 은 읽을 때 무시 | `autoload/settings_service.gd` | GFX, SND, SET-07 |
| [ ] 3 | 키 재지정 규칙 (순수 함수): 재지정 가능 목록, 고정 키 거부, 겹치면 교환, 이동 → shelf_* 동기화, InputMap 반영 | `scripts/settings/key_bindings.gd` (신규), `player_controller.gd` | KEY-01~05 |
| [ ] 4 | 번역: `translations/ui.csv` (ko, en), project.godot 등록, 메인 메뉴 · 메뉴 · 설정창 · 조작 안내 문구를 tr() 키로 | `translations/`, `main_menu.gd`, `pause_menu.gd`, `settings_panel.gd` | LNG-01~03 |
| [ ] 5 | SettingsPanel v2: 편집용 사본 (draft), 적용 · 취소 · 기본값으로 버튼, ESC = 취소, 그래픽 · 사운드 · 키보드 · 언어 탭 위젯 | `scripts/ui/settings_panel.gd` | SET-08, SET-09, GFX, SND, KEY-03, LNG-01 |
| [ ] 6 | 조작 안내 표가 현재 키 이름을 보여 줌 | `pause_menu.gd` | KEY-06 |
| [ ] 7 | 그림 프롬프트 md | `art/ui/settings/prompt.md` | SET-10 |
| [ ] 8 | 테스트 (RED 먼저): 범위 보정 · 기본값, 적용 전 미반영 (draft), 키 교환 · 고정 키 거부 · shelf 동기화, 번역 키 누락 없음 (ko/en 모두 있음) | `tests/unit/test_settings.gd`, `tests/unit/test_key_bindings.gd` | 전체 |
| [ ] 9 | 문서: 기획서 11.7 · 14.1 · 변경 기록, TEST.md B-10-1, audit.md | | |
| [ ] 10 | 검증: 헤드리스 테스트 전체, 화면 캡처로 설정창 4탭 확인 | | |

## 위험 · 메모

- 테스트는 실제 사용자 `settings.cfg` 를 덮어쓰지 않도록 경로를 주입하거나 순수 함수만 검사한다.
- R 키는 리롤 · 스킬 초기화가 같이 쓰는 고정 키라 재지정 대상에서 뺐다.
- 키 이름 표시는 `OS.get_keycode_string()` 을 쓴다.
