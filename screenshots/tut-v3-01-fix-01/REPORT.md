# TUT-V3-01-FIX-01 결함 수정 보고서 (0.25.1)

- 기준: master 7dde094 (0.25.0), 작업 브랜치 claude/fervent-cray-rkosdi
- 근거: PC Codex 독립 실기 검수 R01
- 버전: 0.25.1 (패치)
- master 병합: 하지 않음 (중앙 검토 후 별도 승인)

## 1. 결함별 원인과 수정

| ID | 우선순위 | 원인 | 수정 | 파일 |
|---|---|---|---|---|
| P01 | P1 | 설정 조작 탭 마우스 목록에 우클릭 항목이 없었음 | '우클릭 (보자기 열기 / 닫기)' 항목 추가. 튜토리얼 안내는 추가하지 않음 | scripts/ui/settings_panel.gd |
| P02 | P1 | 튜토리얼 상단 목표판 (y 8~58, CanvasLayer 40) 이 긴급 · 쓰러짐 알림 (y 44, DungeonUi 레이어) 을 가림 | 튜토리얼에서만 알림을 y 60 으로 내리고 글자 30px. 일반 던전은 기존 위치 · 크기 유지 | scripts/ui_dungeon/dungeon_ui.gd |
| P03 | P2 | 힌트 링 · 화살표가 일시정지 중에도 남음 (튜토리얼 노드가 정지해 갱신이 멈춤) | 정지 중에도 도는 감시 타이머가 정지 시 링 · 화살표를 숨김. 재개 후 현재 단계 · 상태에 맞춰 다시 그림. 힌트 시간은 정지 유지 | scripts/storage/tutorial_storage.gd |

## 2. 수정 전후 검증

| ID | 방법 | 결과 |
|---|---|---|
| P01 | 설정 조작 탭 캡처 (tools/design/capture_fix01_settings.gd) | 우클릭 항목 표시 확인. 처음 배치는 좌클릭 목록을 가려서 위치 조정 후 재확인 |
| P02 | 긴급 발생 알림 캡처 (tools/design/capture_fix01.gd --mode=banner, 1280×720) | 알림이 목표판 아래에 온전히 보임. 목표판 · 요청 목록과 겹치지 않음. 상단 선반 윗부분과 일부 겹침 (알림 1.6~2.2초간만) |
| P03 | 6초 이상 무진행 후 일시정지 (--mode=pause) | 정지 전 링 표시 true, 정지 중 링 false · 화살표 false 확인 |
| 전체 | 자동 회귀 1회 | 870개 통과, 실패 0 |

## 3. 미검증 (NOT RUN)

| 항목 | 사유 |
|---|---|
| P02 1536×864 · 1920×1080 알림 가독성 | 1280×720만 캡처 |
| P02 쓰러짐 알림 실제 재현 | 긴급 발생만 캡처. 쓰러짐은 같은 배치 경로 (_announce) 로 확인, 실화면 미캡처 |
| P03 재개 후 힌트 복원 · 단계 전환 잔류 | 정지 중 숨김만 확인. 재개 후 복원 실화면 미확인 |
| P03 반복 일시정지 · 메뉴 전환 | 1회만 확인 |
| P01 우클릭 토글 실입력 | 설명 항목만 확인 (기능은 기존 동작) |

## 4. 변경 파일

| 파일 | 내용 |
|---|---|
| scripts/ui/settings_panel.gd | 우클릭 항목, 조작 탭 배치 조정 |
| scripts/ui_dungeon/dungeon_ui.gd | 튜토리얼 알림 위치 · 글자 크기 |
| scripts/storage/tutorial_storage.gd | 정지 중 힌트 숨김 감시 타이머 |
| tools/design/capture_fix01.gd, capture_fix01_settings.gd | 검증 캡처 도구 |
| project.godot · TEST.md · aidlc-state.md · 기획서 | 버전 0.25.1 |
| aidlc-docs/audit.md | 기록 |
