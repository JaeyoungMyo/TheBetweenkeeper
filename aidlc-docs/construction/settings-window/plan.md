# 설정창 + 배경음악 구현 계획

| 단계 | 작업 | 파일 |
|------|------|------|
| 1 | MIDI 복구 · 렌더링 · OGG 변환 | `audio/bgm/main_theme.ogg` |
| 2 | 설정 저장 서비스 (값 범위 보정, 읽기 · 쓰기) | `autoload/settings_service.gd` (SettingsService) |
| 3 | 배경음 서비스 (루프, 음량 · 끄기 반영) | `autoload/bgm_service.gd` (BgmService) |
| 4 | 설정창 UI (탭 4개, Esc 닫기) | `scripts/ui/settings_panel.gd` |
| 5 | 메인 메뉴 · 일시정지 메뉴 "설정" 버튼 | `scripts/ui/main_menu.gd`, `scripts/ui/pause_menu.gd` |
| 6 | 단위 테스트 (값 보정 · 저장 키) | `tests/unit/test_settings.gd`, `tests/run_tests.gd` |
| 7 | 문서: TEST.md, 기획서 변경 이력, audit.md | |
| 8 | 검증: 헤드리스 테스트 전체, 실행 확인 | |
