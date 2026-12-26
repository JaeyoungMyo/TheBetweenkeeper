# PLAY-FIX-15-MERGE 중간 보고: 병합 보류 (2026-12-26)

| 항목 | 값 |
|---|---|
| 병합 전 origin/master | `8bc5bf5b` (0.45.17) |
| 검증 대상 SHA | `5468bc4f` (0.45.18) |
| 실행 | `bash -x tools/ship.sh --master` (스크립트 변경 없음, 출력 보존용) |
| 결과 | VERIFY FAILED · 일반 회귀에서 중단 · 뒤 단계 (저장 안전 · 재시작 · 장면 체인) 미실행 |
| 일반 회귀 | 265 + 283 + 308 + 339 = 1195건, 실패 1 |
| 검증 횟수 | 1 (재실행하지 않음) |
| master 반영 | 없음 |

## 실패 원인

| 항목 | 내용 |
|---|---|
| 테스트 | `test_tutorial_slice.gd::test_tutorial_quest_panel_shows_when_quest_starts` (sale and request use the same HUD position and width) |
| 도입 | UI-FEEDBACK-02 (`27a9cf80` 등, master 병합분) |
| 재현 | 부하 (6개 동시) 30회: `8bc5bf5b` 단독 8회 실패, `5468bc4f` 7회 실패 → PLAY-FIX-15 와 무관 |
| 원인 | 등장 연출 뒤 요청 패널 x 가 1048.002 처럼 남을 수 있는데 테스트가 판매 패널 1048.0 과 정확히 같은지 비교. 폭 (184) 은 같음 |
| 사용자 영향 | 0.002px 차이, 화면상 없음 |
| 처리 | 승인 범위 밖이고 검증 기준을 바꾸는 일이라 수정하지 않음 |

## 후속 (PLAY-FIX-15-MERGE-R01, 대표 승인)

| 항목 | 내용 |
|---|---|
| 수정 | `sale_rect.position == request_rect.position` → `sale_rect.position.is_equal_approx(request_rect.position)` (폭 비교는 그대로) |
| 허용 오차 | x=1048 에서 약 0.01px. 1048.000 · 1048.002 통과, 1048.02 · 1049 · 1047 · y 1px 불일치 실패 |
| master 변동 | UI-FEEDBACK-02-R01 (`5f3ac6e8`, 0.45.18) 반영, 내 버전 0.45.19 |
| 부분 검증 | tutorial_slice 11 · tutorial 61 · keeper 20 · village 12 · quest 68 · dungeon 18 PASS, 긴급 실패 화면 점검 통과 |
