# PLAY-FIX-01-P01 · P02 통합 수정 및 검증 보고

| 항목 | 내용 |
|---|---|
| 기준 master SHA | `ffbc6c2` (origin/master, 0.19.23) |
| 작업 브랜치 | `claude/play-fix-01-p01-p02` |
| 최종 SHA | `71ee03e` (보고서 · 화면 · audit 커밋 포함) |
| master 병합 | **하지 않음** (대표 직접 확인 및 중앙 총괄의 업무별 병합 승인 대기) |
| 버전 | 0.19.24 (patch, P01 커밋에 포함) |

## 업무별 커밋

| 업무 | 커밋 SHA | 제목 |
|---|---|---|
| P01 스크롤 효과 툴팁 | `3b74870` | PLAY-FIX-01-P01: 좌측 상단 주문서 효과 아이콘 마우스오버 툴팁 |
| P02 증강 카드 툴팁 제거 | `366b0a9` | PLAY-FIX-01-P02: 증강 선택 카드 마우스오버 툴팁 제거 |

개별 롤백: `git revert 366b0a9` (P02) 또는 `git revert 3b74870` (P01) 단독 가능.

## P01 — 스크롤 효과 툴팁

| 항목 | 내용 |
|---|---|
| 변경 파일 | `scripts/magic/magic_icon.gd`, `tests/unit/test_magic_icon_tooltip.gd` (신규, 8 테스트), `tests/integration/test_magic_icon_hud.gd` (신규, 1 테스트), `tests/run_tests.gd` (등록 2줄), 버전 파일 (project.godot · TEST.md · aidlc-state.md · 기획서) |
| 구현 방식 | `MagicIcon` 에 `effect_id` 를 저장하고, 툴팁 문자열을 "효과 이름 + 적용 효과 설명" 으로 만든다. 이름은 `ScrollEffects.EFFECTS`, 설명은 기존 `CodexPanel.SCROLL_DESC` 를 그대로 쓴다 (데이터 · 문구 신규 작성 없음). 툴팁 바탕은 액티브 스킬 칸 툴팁 스타일 (어두운 바탕 · 금색 테두리) 을 복사 재사용. |
| 복수 아이콘 | 아이콘마다 자기 `tooltip_text` 를 가진다. 효과가 바뀌면 (같은 칸 재사용) 툴팁도 갱신. |
| 입력 방해 방지 | `mouse_filter` 를 `PASS` 로 설정. 호버는 받고 클릭은 아래 (맵 · 입력) 로 넘어간다. 아이콘 HBox · 라벨은 그대로 IGNORE. |
| 종료 처리 | 마우스 이탈 · 효과 종료 (행 제거) 는 Godot 기본 툴팁 동작에 의존. 화면 전환은 씬 해제로 처리. |
| 효과 수치 · 지속 · 조건 · 저장 구조 | 변경 없음 (`test_effect_data_unchanged_by_tooltip_work` 로 확인) |
| HUD 배치 · 아트 | 변경 없음 |

### P01 검증 결과

| 검증 | 결과 |
|---|---|
| 단위 `test_magic_icon_tooltip` | 8 / 8 통과 |
| 통합 `test_magic_icon_hud` (실제 storage_room 씬, 2개 효과 → 아이콘 2개 · 각자 툴팁 · 클릭 통과 · 종료 시 제거) | 1 / 1 통과 |
| 실화면 캡처 (Xvfb, 1280x720, 마우스 호버 2초 후) | 좌측 상단 아이콘에 "둔화 / 30초 동안 이동 속도 절반 (나쁜 효과)" 툴팁 정상 표시 (화면 1장) |

## P02 — 증강 카드 마우스오버 툴팁 제거

| 항목 | 내용 |
|---|---|
| 발생 경로 확인 | `scripts/ui/augment_offer_card.gd` 의 `setup()` 에서 `tooltip_text = 이름 + 설명` 한 줄. 이것이 증강 선택 카드 (`growth_ui.gd` 의 OfferCardB) 의 추가 툴팁이다. |
| 변경 | 해당 한 줄 제거 (주석으로 이유 표기). 카드 본문의 이름 · 등급 · 설명 · 아이콘은 그대로. |
| 유지 | 카드 선택 · 리롤 · 호버 강조 (`mouse_entered` / `gui_input` 시그널) 변경 없음. |
| 범위 밖 (확인만) | 리롤 · 넘기기 버튼의 `tooltip_text` (`growth_ui.gd` `_offer_button`) 는 카드가 아니므로 건드리지 않음. 도감 · 보유 증강 화면 미수정. |
| 테스트 변경 | `test_augment_v22_card_b` 의 "툴팁에 설명이 있음" 기대값을 "카드 툴팁 없음 + 카드 본문에 설명 표시" 로 교체. 기존 기대값이 제거 대상 동작을 고정하고 있었기 때문. |

### P02 검증 결과

| 검증 | 결과 |
|---|---|
| 카드 hover 시 `tooltip_text` | 빈 문자열 (`CARD_TIP=[]`, 프로그램 확인) |
| `test_augment_v22_card_b` | 2 / 2 통과 |
| 증강 관련 테스트 (`TEST_ONLY=augment`) | 77 / 77 통과 |
| 증강 선택 · 리롤 동작 | 기존 테스트 (`test_v22_visuals_keep_original_selection_and_skip_path` 등) 통과로 간접 확인. 실제 입력 조작 검증은 미확인. |
| 실화면 캡처 | 확인 (Xvfb, 증강 선택 화면 3장 정상 표시, 카드 `tooltip_text` 빈 값, 패널 visible). 호버 전·후 비교 캡처는 없음. |

## 통합 검증 (P01 + P02)

| 검증 | 결과 |
|---|---|
| 전체 회귀 `run_tests.gd` (작업 트리 최종 상태) | **tests=701, failed=0, SCRIPT ERROR 0** (기준 master 692 → 신규 9) |
| 상호 영향 | P01 은 `MagicIcon` (창고 HUD), P02 는 `AugmentOfferCard` (증강 화면) 으로 파일 · 씬이 겹치지 않음. 공통 툴팁 시스템 (`tooltip` 공통 코드) 은 수정 없음 → 공통 시스템 승인 요청 대상 없음. |
| 다른 UI 기존 툴팁 | 인벤토리 슬롯 · 액티브 스킬 칸 · 보자기 · 리롤 버튼 등은 기존 테스트 (`test_inventory_window` 의 툴팁 검증 포함) 통과. 실화면 확인은 미확인. |
| 화면 전환 시 툴팁 잔류 | 미확인 (자동 테스트 없음, 실화면 전환 시험 미수행). Godot 기본 동작에 의존. |

## 대표 확인용 화면

| 업무 | 파일 | 내용 |
|---|---|---|
| P01 | `docs/qa/play-fix-01-p01-p02/P01_scroll_effect_tooltip_1280x720.png` | 창고 좌측 상단 효과 아이콘 호버 → 툴팁 표시 |
| P02 | `docs/qa/play-fix-01-p01-p02/P02_augment_card_hover_1536x864.png` | 증강 선택 화면, 가운데 카드 호버 상태. 카드에 추가 툴팁 없음. 기본 선택 강조 (`_sel` 기본값) 으로 보이며 호버 전·후 비교 이미지는 없음 |

## 미검증 및 잔여 사항

| 항목 | 상태 |
|---|---|
| P02 호버 전·후 비교 캡처 및 실제 마우스 조작 확인 | 미확인 (툴팁 없음은 `tooltip_text` 빈 값과 화면으로 확인) |
| P01 마우스 이탈 · 화면 전환 시 툴팁 종료 실화면 확인 | 미확인 (Godot 기본 동작 의존) |
| 화면 경계 잘림 (툴팁이 화면 밖으로 나가는 경우) | 미확인 (1280x720 1장에서는 잘림 없음, 다른 해상도 미확인) |
| 아이콘 제거 시 툴팁 잔류 | 미확인 (자동 테스트는 행 제거만 확인) |
| 기존 hover 강조 연출 | 코드 변경 없음, 실화면 미확인 |

## 공통 시스템 변경 여부

공통 툴팁 시스템 (`tooltip_text` 기본 동작, 공통 툴팁 스크립트) 은 **변경하지 않았다**. 승인 요청 사항 없음.

## 보고 및 승인 요청

1. P01 · P02 각각 대표 직접 확인 후, 중앙 총괄의 업무별 병합 승인을 받는다.
2. 병합 전까지 master 에 합치지 않는다 (CLAUDE.md 의 자동 master 병합 규칙은 이번 지시에 따라 적용 보류).
