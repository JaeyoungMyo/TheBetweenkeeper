# SKILL-ICON-01-03 적용 결과 보고

- 기준: origin/master `7466ae5`
- 작업 브랜치: `claude/skill-icon-01-03` (master 병합 전, 대표 확인 및 중앙 승인 대기)
- 입력: `SKILL-ICON-01_최종원화_27종.zip` (SHA256SUMS 27/27 일치, ZIP CRC 통과)
- 코드 변경: 없음. PNG 교체만 수행

## 1. 27종 ID별 대응 (납품 번호 → 스킬 ID → 실제 로드 경로)

| 번호 | 스킬 ID | 실제 로드 경로 (`icon_path`) | 비고 |
|---|---|---|---|
| 01 | sp_gain | node00.png | |
| 02 | speed | node01.png | |
| 03 | dash | node07.png | |
| 04 | pickup_skill | node03.png | |
| 05 | find_same | node05.png | |
| 06 | quest_mark | node02.png | |
| 07 | light_step | node06.png | |
| 08 | swift_delivery | node04.png | |
| 09 | fail_limit | node11.png | |
| 10 | time_bonus | node09.png | |
| 11 | floor_skill | node08.png | |
| 12 | sleep_time | icon_sleep_time.png | ICON_FILES 우선 |
| 13 | boss_time | node13.png | |
| 14 | guard | node14.png | |
| 15 | time_stop | icon_time_stop.png | ICON_FILES 우선 |
| 16 | bag_skill | node15.png | |
| 17 | shelf_skill | node16.png | |
| 18 | slot_skill | node19.png | A01 |
| 19 | sort_master | node21.png | |
| 20 | auto_sort | node17.png | |
| 21 | auto_sort_cd | icon_auto_sort_cd.png | ICON_FILES 우선, A02 |
| 22 | temp_store | node18.png | |
| 23 | auto_pick | node23.png | |
| 24 | auto_pick_count | node24.png | |
| 25 | auto_pick_cd | node22.png | |
| 26 | sell_auto | node25.png | |
| 27 | reroll_free | node26.png | A03 |

번호는 납품 순번이며 게임 내부 ID가 아니다. 파일명의 ID 27종은 `data/skills/skills.json` 과 1:1로 일치한다.

## 2. 변경 파일 (30개, 모두 `art/ui/skill/icons/`)

- `node00.png` ~ `node26.png` 27개: 번호 매핑 경로에 승인본 바이트 그대로 복사
- `icon_time_stop.png`, `icon_sleep_time.png`, `icon_auto_sort_cd.png` 3개: `ICON_FILES` 경로에 승인본 복사
- `node10.png`, `node12.png`, `node20.png` 는 번호 경로이면서 `ICON_FILES` 대상이기도 하므로 두 경로 모두 승인본과 같은 바이트로 맞춤 (두 경로 중복 상태, 구형 정리는 별도 승인)
- 재가공, 리사이즈, 재생성 없음. 이전 파일은 `origin/master` Git 이력으로 복원 가능

## 3. 공유 참조 확인

| 화면 | 참조 경로 | 결과 |
|---|---|---|
| 스킬 트리 | `SkillPanel.icon_path` | 같은 승인본 사용 |
| 우측 상세 대형 아이콘 | `SkillPanel.icon_path` | 같은 승인본 사용 |
| 도감 | `SkillPanel.icon_path` (`codex_panel.gd` `_png`) | 같은 승인본 사용 |
| 액티브 HUD 칸 | `SkillPanel.icon_path` (`active_skill_slot.gd`) | 같은 승인본 사용 |
| 증강 카드 fallback | `SkillPanel.icon_path` (`augment_offer_card.gd`) | 증강 전용 그림이 없을 때만 쓰임. 증강 42종 자체는 변경 없음 |

## 4. 원화 자동 검사 (27/27)

| 항목 | 결과 |
|---|---|
| 규격 | 128×128, RGBA, 27/27 |
| 외곽 투명 여백 | 최소 4px (기준 4px 이상 충족) |
| 바운딩 박스 중심 오차 | 최대 0.5px (모든 파일 중앙 정렬) |
| 승인본 게임 경로 바이트 일치 | 27/27 |

A03 (reroll_free) 은 신규 원화가 중앙 정렬되어 있어 배치 보정 없이 해결된다.

## 5. 자동 회귀 테스트

| 실행 | 결과 |
|---|---|
| `TEST_ONLY=skill` (승인본 적용 상태) | tests=47 failed=0 |
| 전체 `run_tests.gd` (승인본 적용 상태, 2회) | tests=684 failed=0, 종료 코드 0 |

환경 메모: 새 체크아웃에서 Godot `class_name` 캐시가 없어 첫 실행이 실패했다. `godot --headless --path . --import` 로 캐시를 만든 뒤 통과했다 (`.godot/` 는 커밋 대상 아님). import 로그에 기존 스크립트 파싱 오류 (`OFFER_KEYS` 등) 18건이 있으나, 이번 변경은 PNG 뿐이며 전체 테스트는 통과했다.

## 6. 스킬창 캡처 (1920×1080, 새 프로필, SP 0)

| 파일 | 내용 |
|---|---|
| `aidlc-docs/verification/skill-icon-01-03/skills_before_1920.png` | 적용 전 (`origin/master` 아이콘) |
| `aidlc-docs/verification/skill-icon-01-03/skills_after_1920.png` | 적용 후 (승인본) |
| `aidlc-docs/verification/skill-icon-01-03/skills_before_after_compare.png` | 위아래 비교 |

- 새 프로필이라 모든 스킬이 잠긴 상태(흑백)로 표시됨. 적용 전후 모두 잠금 표시 확인.
- 실세이브는 건드리지 않음 (`/tmp/manual019/` 임시 프로필).

## 7. 미확인 사항

| 항목 | 이유 |
|---|---|
| 습득 후 컬러 표시 | 새 프로필이라 스킬을 배우지 못함. 실기 확인 필요 |
| 우측 상세 대형 아이콘의 이중 프레임 여부 | 상세 패널 선택 상태 캡처 없음 |
| 도감 · HUD 실제 표시 | 캡처 드라이버는 스킬창만 찍음 |
| 증강 카드 fallback 영향 | 증강 그림 유무와 조건을 화면에서 확인하지 않음 |
| 3차 원화 프레임 비율과 색감 미세 차이 | 설백 보고 항목. 실제 표시 크기에서 확인 필요 |

## 8. 구형 리소스 (삭제 없음)

| 대상 | 상태 | 판단 |
|---|---|---|
| `art/ui/skill_book27/`, `art/ui/skill_screen/` | 현재 master 에 없음 | 해당 없음 |
| 원번호 경로 `node10`, `node12`, `node20` | 런타임 미사용 (`ICON_FILES` 가 대체), 현재 승인본과 같은 바이트 | 보류. 구형 정리는 별도 승인 |
| `art/ui/active_skill/` 4종 | 코드 참조 0 | 보류. 별도 승인 |
| 고아 `.import` | 없음 | 해당 없음 |

## 9. 커밋 · 병합

- 브랜치 `claude/skill-icon-01-03` 에 커밋 후 push
- master 병합은 대표 확인 및 중앙 승인 전까지 하지 않음
