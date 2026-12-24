# PLAY-FIX-07 통합 결과보고서

- 착수 기준: origin/master c85816a1 (참고 0.44.8 / c85816a1)
- 최종 게임 버전: 0.44.9 (패치)
- 작업 브랜치: claude/awesome-ride-g0zjt1
- 최종 SHA: 커밋 후 기록
- 수신: 중앙 통제센터 V9 · 관리 비니 · 담당 지누

## 1. P01~P04 판정

| 항목 | 재현 | 판정 | 처리 |
|---|---|---|---|
| P01 OBS-06 끌기 중 던전 클리어 시 끌기 그림 잔류 | 재현 (엔진 드래그 중 제안 열림 → 드래그 유지) | 확정 결함 | 수정: 증강 제안을 열기 전에 끌기 취소 (PLAY-FIX-05 와 같은 정리) |
| P02 M07 보자기 가득 참 우클릭 소비 | 코드 확인 | 대표 결정 안건 | 무수정. 소비는 원격 창이 실제로 열린 뒤 닫을 때만 일어남 |
| P03 끌기 중 우클릭 소비 | 재현 (끌기 취소 후 창 유지) | 정상 사양 | 무수정. 중복 소비 없음 |
| P04 E 입력 시 선반창 한 프레임 보자기 열림 | 재현 (1프레임 BAG 모드) | 확정 결함 | 수정: 창을 보이게 하기 전에 모드 판정 |

## 2. 수정 내용

| 파일 | 변경 |
|---|---|
| scripts/ui_dungeon/dungeon_ui.gd | 던전 클리어 증강 제안 경로에서 끌기 취소 |
| scripts/storage/storage_room.gd | `open_inventory` 에서 모드를 창 열기 전에 선택 |
| tests/integration/test_storage_input_fix07.gd (신규) · run_tests.gd 등록 | P01 · P04 회귀 테스트 |
| project.godot · 기획서 · TEST.md | 0.44.9 버전 · 변경 기록 · PLAY-FIX-07 결과 절 |

밸런스, 합연산 거리, M07 · O06 우선순위, 저장 형식, 소비 정책은 변경하지 않았다.

## 3. 검증

| 범위 | 결과 |
|---|---|
| P01 · P04 재현 테스트 (수정 전 FAIL → 수정 후 PASS) | PASS |
| inventory 33 · shelf 2 · run_end 15 | PASS |
| augment_v22 87 · augment_v22_qa 10 · last_request 23 | PASS |
| dungeon_ui 3 · storage_flow 8 | PASS |

FAIL 0. 실제 PC 입력 검증은 미실행 (NOT RUN, 중앙 통합 관리).

## 4. 미검증 범위

| 항목 | 상태 |
|---|---|
| 실제 PC 마우스 끌기 중 던전 클리어 · 우클릭 · E 키 | NOT RUN (별도 PC 검수 요청하지 않음) |
| 공식 전체 검증 (tools/verify_all.sh) | master 병합 직전 대표 승인 후 실행 예정 (NOT RUN) |

## 5. 대표 정책 결정 필요

| 내용 |
|---|
| 보자기 가득 참 상태에서 우클릭으로 M07 원격 선반 창이 열리고 닫을 때 소모되는 것이 의도인지 (현재 동작 유지) |

## 6. 신규 발견 결함 · 후속 이관

신규 결함 없음. 기존 이관 (OBS-LAST-SHELF · UX-GATE-RANGE 종결 사양) 은 변경하지 않음.

## 7. master 병합 여부 및 종결 권고

미병합. 작업 브랜치 push 까지만 진행. master 병합은 별도 대표 승인 후 `tools/ship.sh --master` 로 실행.

- P01 · P04: 자동 검증 기준 수정 완료. 실제 PC 확인 후 종결 권고.
- P03: 무수정 종결 권고.
- P02: 대표 결정 후 종결.
