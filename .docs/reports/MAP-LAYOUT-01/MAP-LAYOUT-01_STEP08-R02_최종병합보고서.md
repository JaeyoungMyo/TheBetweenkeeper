# MAP-LAYOUT-01 STEP08-R02 최종 병합 보고서 (중앙 총괄 전달용)

작성일: 2026-12-20 · 발신: 개발 담당 Claude · 수신: 1팀장 앵보, 2팀장 지누 · 공유: 중앙 총괄 비니
승인: 대표 재영 B안 승인 · 버전: 0.21.0 유지

## 1. 결과 요약

| 항목 | 값 |
|---|---|
| 병합 전 master | `ee391ee` |
| 병합 전 작업 브랜치 (보고 SHA) | `7e59c31` |
| 병합 커밋 (작업 브랜치) | `03560a3` |
| 병합 후 master | **`03560a3`** (fast-forward, 강제 push 없음) |
| 병합 후 작업 브랜치 | `03560a3` (master 와 동일) |
| 최종 버전 | 0.21.0 (양쪽 동일, 변경 없음) |
| 병합 방식 | `origin/master` 를 작업 브랜치에 병합 → 회귀 확인 → `HEAD:master` fast-forward push |
| 전체 자동 회귀 (병합 트리) | **829건, 실패 0, SCRIPT ERROR 0** |
| 전체 자동 회귀 (origin/master 단독) | **829건, 실패 0, SCRIPT ERROR 0** |

## 2. 병합 전 확인 사항

| 항목 | 내용 |
|---|---|
| 원격 fetch | master 는 보고 당시 `d668360` 에서 `ee391ee` 로 진행됨 (SETTINGS-UI-01 4커밋). 작업 브랜치는 master 의 조상이 아니었음 |
| 작업 트리 | 깨끗함 (병합 전) |
| 버전 | 양쪽 모두 `config/version="0.21.0"`. 임의 하향 · 변경 없음 |
| 타 팀 변경 | 삭제 없음. SETTINGS-UI-01 변경 전부 보존 |

## 3. 충돌 처리

| 파일 | 충돌 내용 | 처리 |
|---|---|---|
| `aidlc-docs/aidlc-state.md` | 현재 버전 줄의 날짜 (12-19 vs 12-20) | master 의 최신 날짜 줄 채택. 내용 손실 없음 |
| `아공간_관리인_최종_게임_기획서_Godot_개발명세서.md` | ① 머리말 버전 날짜 ② 변경 기록 상단 절 | ① master 날짜 채택 ② master 의 SETTINGS-UI-01 절 + 우리 0.21.0 (150% 기반) 절 둘 다 유지 |

## 4. 자동 회귀 기록

| 시점 | 대상 | 결과 | 비고 |
|---|---|---|---|
| 병합 직후 (재임포트 전) | 병합 트리 | 788건, **실패 5** | 원인: `.godot/` 클래스 캐시 오래됨 (`SettingsVisuals` 등 미등록) |
| 병합 직후 (재임포트 전) | origin/master 단독 | 788건, **실패 5** (동일 5건) | 같은 원인. 병합이 만든 실패가 아님 |
| 재임포트 후 | 병합 트리 `03560a3` | **829건, 실패 0** | 코드 수정 없음 |
| 재임포트 후 | origin/master `ee391ee` | **829건, 실패 0** | 기준선 확인 |

실패 5건 (재임포트 전): `test_keyboard_only` (일시정지 키보드), `test_inventory_window` (ESC 메뉴), `test_behavior_input` (메뉴 키), `test_last_request_input` (마지막 요청 설정창), `test_settings` (`SettingsVisuals` 로드).

## 5. 변경 파일 (병합 커밋 기준, 우리 작업 누적)

| 구분 | 파일 |
|---|---|
| 게임 코드 (150% · D안, 병합 전 작업) | `scripts/storage/world_view.gd`, `scripts/storage/storage_room.gd`, `scripts/ui_dungeon/dungeon_ui.gd`, `scripts/storage/tutorial_storage.gd` 등 |
| 검증 도구 | `tools/input_harness.gd`, `tools/tutorial_playthrough.gd`, `tools/capture_dlayout.gd` |
| 테스트 | `tests/unit/test_world_view.gd` 등 (150% 기준 반영) |
| 보고서 | `MAP-LAYOUT-01_STEP06_포탈검증보고서.md`, `MAP-LAYOUT-01_STEP07_조사보고서.md`, `MAP-LAYOUT-01_STEP08_통합검증보고서.md`, `MAP-LAYOUT-01_STEP08-R01_보고서.md`, 본 보고서 |
| 공식 기록 | `TEST.md`, `aidlc-docs/audit.md`, `aidlc-docs/code-map.md`, `aidlc-docs/aidlc-state.md` |

## 6. 정리 산출물

| 항목 | 처리 |
|---|---|
| `screenshots/map-layout-01/*.png` (5개) | **보존**. STEP04 공식 보고서와 code-map 이 참조 |
| `tools/input_harness.gd` | **보존** (재사용 검증 도구) |
| 보고서 (.md) | **보존** (공식 기록) |
| 임시 진단 로그 · 캡처 (`/tmp`, scratchpad) | 저장소 밖, 커밋 대상 아님 |
| 임시 worktree (`mwt`, `mwt2`) | 제거 완료 |

## 7. 평가 범위

| 항목 | 상태 |
|---|---|
| R01 보스전 대량 입고 · 과부하 | **평가 제외** (대표 지시). PASS 로 표기하지 않음 |
| R03 신규 저장 · 이어하기 | **평가 제외** (대표 지시). PASS 로 표기하지 않음 |
| 기존 저장 데이터 호환성 | **평가 제외** (지시서 1항) |

## 8. PC 실기 검수 이관 목록 (중앙 총괄 비니 전달)

| 항목 | 상태 | 검수 내용 |
|---|---|---|
| R02 본편 연속 플레이 | **미완료** | 신규 게임부터 던전 2 종료까지 실제 플레이. 과부하 발생 시 원인 확인 |
| R04-I1 1536×864 벽 근처 줍기 | **조건부 통과** | 4회 중 1회 실패, 후속 3회 통과. 간헐 실패 재현 확인 |
| F-01 HUD 아래 아이템 식별 저하 | 대표 C안 (현행 유지) | Space 획득 가능 확인됨. 식별성 개선은 후속 과제 |
| 튜토리얼 재정비 분기 | 미검증 | 긴급 실패 후 재정비 분기 (`_insert_retry_steps`) |
| 반환 시각 연출 | 미검증 | 프레임 단위 확인 필요 |
| 카메라 흔들림 | 미검증 | 확인하지 않음 |
| 1536×864 튜토리얼 | 미검증 기록 유지 | 1280×720 은 기본 · 대안 모두 완주 |

자동 플레이 봇의 게임오버 (던전 2, 바닥 한도 초과) 원인은 **미확정**. 봇의 처리량 한계와 게임 규칙 중 어느 쪽인지 판단되지 않았으며, 제품 결함으로 단정하지 않는다. PC 실기 검수에서 같은 상황을 직접 재현해 확인한다.

## 9. 개발 환경 주의 (중앙 공유)

- 새 `class_name` 이 추가된 뒤 로컬 클래스 캐시가 오래되면 테스트 5건 이상이 `Could not find type` 으로 실패한다. 증상이 나오면 `godot --headless --path . --import` 를 먼저 실행한다. 코드 문제가 아니다.
- 이번 병합의 실패 5건은 이 원인이었다. 재임포트 후 829건 전부 통과.

## 10. 결론

- 병합 완료. master `03560a3`, 버전 0.21.0, 회귀 829건 실패 0.
- 평가 제외 (R01 · R03), 미검증 (튜토리얼 재정비 · 반환 연출 · 카메라 흔들림 · R02 연속 플레이) 은 PASS 로 표기하지 않는다.
- R02 본편 연속 플레이와 R04-I1 간헐 실패는 PC 실기 검수로 이관한다.
