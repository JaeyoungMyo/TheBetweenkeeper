# SKILL-ICON-01-03-R03 우측 상세 아이콘 프레임 적용 보고

- 기준 커밋: `7a50eff` (R02)
- 작업 브랜치: `claude/skill-icon-01-03`
- 적용 커밋: `c47c17c`
- master 병합: 하지 않음 (대표 화면 확인 및 중앙 승인 대기)

## 1. 적용 내용

왼쪽 스킬 트리 노드가 쓰는 금색 장식 고리 프레임 (`art/ui/skill/states/learned.png` · `available.png` · `locked.png`) 을 우측 대형 아이콘에도 같은 상태 규칙으로 적용했다.

| 항목 | 내용 |
|---|---|
| 프레임 | 트리와 같은 상태 프레임 (상하좌우 장식 포함) |
| 상태 규칙 | 배움 (`learned`), 열림 (`available`), 잠김 (`locked`). 최대 레벨은 `learned` (트리와 동일) |
| 배치 | 대형 아이콘과 같은 사각형 (1155, 69, 108×108) 에 겹침. 원화 크기와 비율 유지 |
| 제외 | 선택 강조용 보라색 링, 레벨 다이아몬드 (코드가 그리는 요소, 변경 없음) |
| 신규 원화 | 제작하지 않음 |

## 2. 코드 변경 (`scripts/ui/skill_panel.gd`)

| 변경 | 내용 |
|---|---|
| `_d_frame` 추가 | 우측 대형 아이콘 위에 겹치는 장식 고리 TextureRect |
| `_frame_state(id)` 추가 | 트리 노드와 우측 상세가 같은 상태 판정을 쓰도록 공통화 |
| 트리 갱신 | 기존 인라인 상태 계산을 `_frame_state` 호출로 교체 (동작 동일) |
| 상세 갱신 | `_refresh_detail` 에서 `_d_frame.texture` 설정 |

도감 (`codex_panel.gd`) 과 아이콘 파일은 변경하지 않았다.

## 3. 수정 전후 비교

| 파일 | 내용 |
|---|---|
| `aidlc-docs/verification/skill-icon-01-03-r03/detail_before_after.png` | 우측 대형 아이콘 확대. 왼쪽 수정 전 (R02), 오른쪽 수정 후 (R03) |
| `aidlc-docs/verification/skill-icon-01-03-r03/skills-maxed-R03.png` | 수정 후 스킬창, 27종 최대 레벨 |
| `aidlc-docs/verification/skill-icon-01-03-r03/skills-locked-R03.png` | 수정 후 스킬창, 잠금 상태 (새 프로필) |
| `aidlc-docs/verification/skill-icon-01-03-r03/tree_frame_states_reference.png` | 트리 상태 프레임 원본 (learned · available · locked · max · selected) |
| 수정 전 원본 | `aidlc-docs/verification/skill-icon-01-03-r02/skills-maxed.png`, `skills-locked.png` |

## 4. 픽셀 회귀 확인

| 영역 | 수정 전후 차이 |
|---|---|
| 왼쪽 스킬 트리 (x 0~1150), 잠금 | 0px (완전 동일) |
| 왼쪽 스킬 트리 (x 0~1150), 최대 레벨 | 0px (완전 동일) |
| 우측 상세 아이콘 영역 | 변경됨 (의도한 변경) |

## 5. 승인 기준 점검

| 기준 | 결과 |
|---|---|
| 수정 전후 비교 캡처 | 제출 (3절) |
| 트리와 우측 상세의 디자인 통일 | 같은 프레임 파일과 같은 상태 규칙 사용 |
| 아이콘 잘림 | 없음. 장식 고리가 원화 밖으로 상하좌우 나오지만 화면 안에서 잘리지 않음 |
| 왜곡 | 없음. 비율 유지 |
| 부자연스러운 프레임 중첩 | 육안 확인 결과 자연스러움. 추가 크기·배치 조정은 하지 않음 |
| 대표 최종 판단 가능 여부 | 3절 캡처로 확인 가능 |

## 6. 테스트

| 실행 | 결과 |
|---|---|
| `TEST_ONLY=skill` | tests=47 failed=0 |
| 전체 `run_tests.gd` | tests=692 failed=0, SCRIPT ERROR 0 |

## 7. 변경 제한 준수

- 도감 디자인 변경 없음
- 추가 리소스 삭제 없음 (R02 고아 정리 결과 유지)
- 스킬 효과, 수치, 저장 구조, 전체 스킬창 레이아웃 변경 없음
- 실세이브 미변경 (임시 프로필 `/tmp/manual019/`)

## 8. 미확인 사항

| 항목 | 이유 |
|---|---|
| 습득 중간 레벨 (1~2레벨) 의 프레임 상태 | 캡처는 잠금과 최대 레벨만 찍음 |
| 실기 조작 중 프레임 전환 | 정지 캡처만 수행 |
| 대표 최종 판단 | 대표가 3절 캡처 또는 실기 화면으로 확인 필요 |
