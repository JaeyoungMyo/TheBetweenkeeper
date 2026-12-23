# TUT-PLAY-01-02-R01 수정 및 검증 보고

- 지시: 2팀 팀장 김진우 (선행: TUT-PLAY-01-02, TUT-PLAY-01-QA-01)
- 작성: 개발 담당 Claude
- 기준: `claude/tut-play-01-02` (작업 시작 원격 HEAD `da270fe`), v0.19.9
- 권한: T04 최소 수정, 관련 테스트 및 자료 제출. master 병합 없음.

## 1. 원인

| 항목 | 내용 |
|---|---|
| 현상 | 마을 판매 대상을 전부 전달해도 보자기가 자동으로 닫히지 않음 (소지품이 남아 있을 때) |
| 근거 (수정 전) | `dungeon_ui.gd` `deliver_ids`: 닫힘 조건이 `carried_ids.is_empty()` 또는 긴급 요청 성공 (`_delivery_success_count`) 뿐이었음 |
| 판매 완료 신호 | `village_flow.gd` `_sell_ready`: 판매 목록이 비면 `_end()` → `sell_finished`. `dungeon_ui.gd` `_on_sell_finished` 는 이미 "다 팔았어요" 로 이 경우를 구분하고 있었음 |
| 결과 | 판매 완료가 닫힘 판정에 연결되지 않아 보자기가 열린 채 남음 |

## 2. 변경

| 파일 | 변경 |
|---|---|
| `scripts/ui_dungeon/dungeon_ui.gd` | `_sale_complete_count` 추가. `_on_sell_finished` 에서 `sold > 0` 이고 판매 목록이 비었을 때 +1 (전체 전달 완료). `deliver_ids` 는 전달 전후 긴급 요청 성공 횟수와 판매 완료 횟수를 비교해, 어느 하나라도 늘었으면 보자기를 닫는다 |
| `tests/integration/test_qa01_delivery_close.gd` | 판매 전체 전달 테스트 1건 추가 (`test_full_sale_closes_bag_and_keeps_leftovers`) |
| `aidlc-docs/play/TUT-PLAY-01-ART-01_검수자료.zip` | T07 설백 검수 자료 (5절) |
| `aidlc-docs/play/TUT-PLAY-01-02-R01_수정및검증보고.md` | 본 보고서 |
| `aidlc-docs/audit.md` | 기록 추가 |

- 판매 보상, 가격, 밸런스, 저장, 요청 생성은 변경하지 않음.
- 부분 판매 (Enter 로 일찍 끝냄) 는 판매 목록이 비지 않으므로 기존처럼 닫히지 않음.
- 선반 직접 전달 (`_express_deliver`) 은 긴급 · 일반 요청 물건만 받는 경로라 판매 대상은 해당 없음 (지원되는 경로가 아님).

## 3. 테스트 결과

| 구분 | 결과 |
|---|---|
| 신규 판매 테스트 | PASS (`test_full_sale_closes_bag_and_keeps_leftovers`) |
| 기존 긴급 요청 전용 테스트 3건 | PASS (유지) |
| 돌연변이 확인 | 판매 조건만 제거하면 신규 테스트가 FAIL (`tests=669 failed=1`). 확인 후 원래 코드로 복구 (동일 확인) |
| 전체 회귀 | `tests=669 failed=0` (exit 0), 격리 실행, import 후 |
| 실제 사용자 저장 데이터 | 사용하지 않음 |

## 4. 검증 범위와 미확인

| 항목 | 상태 |
|---|---|
| 마을 판매 전체 전달 → 닫힘, 소지품 보존 | **PASS (자동 테스트)** |
| 긴급 요청 성공 → 닫힘 (기존) | PASS (기존 테스트) |
| 부분 전달 (요청) · 실패 · 요청 없음 | 기존 테스트 PASS. 판매 부분 전달 (Enter 로 일찍 끝냄) 자동 테스트 미추가 → **미확인** |
| 튜토리얼 판매 완료 후 닫힘 | 코드 경로 동일 (같은 `_on_sell_finished`). 수정 후 자동 플레이 재실행 미수행 → **미확인** |
| 본편 실제 플레이의 판매 완료 | 자동 테스트만 확인 → **미확인** |
| 다음 요청 즉시 시작 상황 | 자동 테스트 미추가 → **미확인** |
| 판매 대상 전달 후 실제 화면 캡처 | 미수행 → **미확인** |
| 대표 실행본 SHA · 버전 대조 | 실행본 정보 미제공 → **미확인** |

## 5. T07 설백 전달 자료

- 파일: `aidlc-docs/play/TUT-PLAY-01-ART-01_검수자료.zip` (사용자에게 첨부)
- 구성 (저장소 경로 보존):
  - `art/cat_guide/tutorial/g01.png` (실제 적용 G01 원본)
  - `art/ui/tutorial/dialogue_panel.png` (대화창 배경 원본)
  - `review/g01_on_dialogue_panel_composite.png` (합성 비교)
  - `review/G01_actual_game_capture_original.png` (실제 게임 캡처, 작별 단계, 원본 크기)
  - `review/G01_actual_game_capture_marked.png` (하단 확인 위치 표시 사본)
  - `reports/TUT-PLAY-01-01_원인조사_및_최소수정계획.md` (커밋 `1334328`)
  - `reports/TUT-PLAY-01-01-R01_보완조사보고.md` (커밋 `247018a`)
  - `README.txt` (기준 SHA, 확인 요청)
- 확보 불가 자료: 없음. 대표 실행본 SHA 는 미확인으로 README 에 명시.
- 아트 수정 없음 (설백 검수 대상).

## 6. 커밋 · push 상태

- 개발 브랜치: `claude/tut-play-01-02`
- 최종 SHA · push 결과: 작업 완료 메시지에 기록
- master: 병합하지 않음. 병합은 중앙 승인 후 진행.
