# PLAY-FIX-06 통합 결과보고서

- 착수 기준: origin/master 89b20f2 (참고 0.44.7 / c3cc18ae)
- 최종 게임 버전: 0.44.8 (패치)
- 작업 브랜치: claude/awesome-ride-g0zjt1
- 최종 SHA: 커밋 후 기록 (작업 브랜치 push 완료 시점의 HEAD)
- 수신: 중앙 통제센터 V9 · 관리 비니 · 담당 지누

## 1. P01~P05 판정

| 항목 | 재현 | 판정 | 처리 |
|---|---|---|---|
| P01 BUG-OFFER-INPUT-01 (D1) 증강 Space 확정 + 발밑 줍기 | 재현 (수정 전 FAIL) | 확정 결함 | 수정: 제안이 같은 프레임에 Space 를 받으면 줍기 무시 |
| P02 D2 구형 칸 증강 제안 | 재현 (수정 전 FAIL) | 확정 결함 | 수정: 모든 선반 6칸이면 칸 증강 후보 제외 |
| P03 OBS-07 도감 포커스 고착 | 재현 (수정 전 FAIL) | 확정 결함 | 수정: 칸 클릭 시 다시 보기 버튼 포커스 해제 |
| P04 스킬창 뒤로 Enter | 재현 (수정 전 FAIL) | 확정 결함 | 수정: 뒤로 포커스 시 Enter 는 버튼이 처리 |
| P05 OBS-05 튜토리얼 Space 건너뛰기 | 포커스 버튼 Space 로 스킵 확인 | 정상 사양 | 무수정 종결 (기본 키보드 활성화, PRO-P4-09 와 일치) |

## 2. 수정 내용

| 파일 | 변경 |
|---|---|
| scripts/ui/growth_ui.gd | Space 받은 프레임 기록 (`space_frame`) |
| scripts/storage/storage_room.gd | 같은 프레임 Space 줍기 무시, 칸 최대 여부 갱신 |
| autoload/economy_manager.gd | `slots_full` 추가, `slot_add` 유효성 판정 |
| scripts/ui/codex_panel.gd | 칸 마우스 클릭 시 포커스 해제 |
| scripts/ui/skill_panel.gd | 뒤로 포커스 시 확인 키 가로채기 중단 |
| tests/ (신규 4 파일 + run_tests.gd 등록) | P01 · P02 · P03 · P04 재현 · 회귀 테스트 |
| project.godot · 기획서 · TEST.md | 0.44.8 버전 · 변경 기록 · PLAY-FIX-06 결과 절 |

저장 형식, 밸런스, 증강 효과, 도감 잠금 · 해금 조건, 스킬 구매 · SP 정책은 변경하지 않았다.

## 3. 검증

| 범위 | 결과 |
|---|---|
| P01~P04 재현 테스트 (수정 전 FAIL → 수정 후 PASS) | PASS |
| 증강 augment 전체 | 102 PASS |
| 도감 codex | 18 PASS |
| 스킬 skill | 74 PASS |
| 증강 제안 offer · run_end | 19 · 15 PASS |
| 보자기 inventory_window | 33 PASS |
| 튜토리얼 건너뛰기 tutorial_skip | 5 PASS |

FAIL 0. 전체 검증 (`tools/verify_all.sh`) 은 master 병합 직전 대표 승인 후 실행 예정 (NOT RUN).

## 4. 미검증 범위

| 항목 | 상태 |
|---|---|
| 실제 PC 키보드 · 마우스로 P01 · P03 · P04 재확인 | NOT RUN (사람 확인 필요) |
| OBS-06 드래그 잔류 | 지시서 범위 제외 |
| 커버리지 · Mutation · 역순 · 무작위 검증 | 지시서 제외 |

## 5. 대표 정책 결정 필요

| 내용 |
|---|
| 옛 저장의 기존 칸 증강 경로를 계속 지원할지 (D2 수정은 후보 제외만 함, 저장 호환은 그대로) |
| 튜토리얼 건너뛰기에서 Space 활성화를 제외할지 (현재 사양상 불필요) |

## 6. 신규 발견 결함 · 후속 이관

신규 결함 없음. 조사 중 확인한 기존 이관 항목 (보자기 가득 참 M07 우클릭, 선반창 E 한 프레임 열림, 끌기 중 우클릭 소비, 기록 날짜 갱신) 은 범위 밖이라 그대로 둔다.

## 7. master 병합 여부

미병합. 작업 브랜치 push 까지만 진행. master 병합은 별도 대표 승인 후 `tools/ship.sh --master` 로 실행한다.

## 8. 최종 종결 권고

- P01 · P02 · P03 · P04: 자동 검증 기준 수정 완료. 실제 PC 입력 확인 후 종결 권고.
- P05: 무수정 종결 권고.
