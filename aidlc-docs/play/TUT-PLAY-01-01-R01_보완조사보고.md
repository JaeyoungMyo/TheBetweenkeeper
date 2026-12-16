# TUT-PLAY-01-01-R01 보완 조사 보고

- 발신 지시: 2팀 팀장 김진우 (선행 보고: `1334328`, 기준 master `9175240`)
- 작성: 개발 담당 Claude
- 기준일: 2026-12-16
- 권한: 읽기 전용 보완 조사. 제품 코드·자산 변경 없음. master 병합 없음.

## 1. 기준 · 변경 사항

| 항목 | 값 |
|---|---|
| 최신 origin/master SHA | `9175240` (선행 보고 기준과 동일, 이후 master 변경 없음) |
| 버전 (`project.godot`) | `0.19.8` |
| 작업 브랜치 | `claude/blissful-noether-kj5vv4`, master 대비 `9175240` 포함, 0 behind / 1 ahead (선행 보고 문서 커밋) |
| 대표 실행본 SHA · 버전 | **미확인** (제공 전까지 유지) |
| 선행 보고 대비 변경 | 아래 4개 항목 정정 또는 확정 (2·3·4·5절) |

## 2. 정정 · 확정 요약

| ID | 선행 보고 | 이번 결과 | 상태 |
|---|---|---|---|
| T01 | 정적 근거 없음 | 글리프 존재 확인 + 실제 적용 글꼴 확인. 결함 없음 | **확정 (정상)** |
| T02 | 강조가 굵기로 구분되지 않을 가능성 | `[b]` 강조는 Maplestory가 아니라 Open Sans SemiBold(600)로 적용됨. 캡처상 강조와 일반 글자의 굵기 차이가 거의 없음 | **재현 (시각 확인)** |
| T03 | 명판 인덱스 밀림 | 재정비 삽입 경로 재확인. 단계 8 실패도 중복 생성 없음 (`entered` 가드) | **재현 확인, 수정안 유지** |
| T04 | 자동 닫힘 분기 존재, 실행 미확인 | **마지막 품목 전달 시 닫힘 조건이 항상 거짓** (퀘스트가 성공 처리되며 비활성). 소지품이 남아 있으면 보자기가 안 닫힘 | **결함 확인 (정적, 실행 확인 필요)** |
| T05 | 테마 기본 글꼴 공통 원인 후보 | 판매 타이틀은 `[b]` 이므로 T02와 같은 Open Sans SemiBold 로 적용. 판매 목록 본문과 굵기 · 글꼴 계열이 다름 | **재현 (정적 + 글꼴 확인)** |
| T06 | 반영 확인 | master 재확인. 제거 커밋 `d147cd8` 포함, 작별 구간 요청 없음 | **확정 (정상)** |
| T07 | 잔여 배경 없음 | 실제 대화창 배경 위 합성 확인. 잔여물 없음. 하단 치마는 대화창 뒤로 가려짐 | **확정 (정상), 아트 검수는 설백** |

## 3. T01 · T02 · T05 글꼴 적용 상세

### 3.1 글리프 존재 여부 (`fonttools` 확인)

| 파일 | 굵기 | ASCII (94자) | 한글 (11172자) |
|---|---|---|---|
| Maplestory Bold.ttf | 700 | 94 / 94 | 11172 / 11172 |
| Maplestory Light.ttf | 300 | 94 / 94 | 11172 / 11172 |

→ 두 원본 모두 영문 · 한글 글리프 누락 없음. **글리프 문제로 보이는 증상은 원인이 아님**.

### 3.2 실제 적용 리소스 (격리 headless 프로브, Godot 4.7.2)

| 노드 속성 | 적용 글꼴 | 굵기 | 근거 |
|---|---|---|---|
| `ThemeDB` 기본 글꼴 | Maplestory (Bold 파일) | 700 | `autoload/font_service.gd:21` |
| `RichTextLabel` `normal_font` | Maplestory | 700 | 테마 기본 글꼴 상속 |
| `RichTextLabel` `bold_font` | **Open Sans SemiBold** | 600 | override 없음 → Godot 기본 테마 값 |
| `bold_font` fallback | 없음 (0개) | - | `has_char` 로 한글은 false 로 나오나 실제 화면에는 글자가 그려짐 (3.3 참고) |
| `use_light` 적용 (Light 300) | 8곳 | 300 | `augment_offer_card.gd:57`, `skill_panel.gd:539,588`, `settings_panel.gd:69,524`, `active_skill_slot.gd:105`, `storage_room.gd:174,1600` |

- 대비: 증강 카드 (`augment_offer_card.gd:59-60`) 는 `bold_font` 에 `FontService.bold` 를 명시한다 (`efe4a48` 수정 이력). 튜토리얼 대화창 (`tutorial_storage.gd:258-259`) 과 퀘스트 · 판매 패널 (`dungeon_ui.gd:1272-1273`) 은 크기만 지정하고 글꼴은 지정하지 않는다.

### 3.3 캡처 (Xvfb, gl_compatibility, 격리 실행)

- 자료: `/tmp/claude-0/s/261442298251/scratchpad/fontprobe/cap.png`
- 내용: 같은 크기 (24px) 의 RichTextLabel 4줄. A·B·C 는 기본 `bold_font`, D 는 `bold_font` 를 Maplestory Bold 로 지정.
- 관찰: A·B·C 에서 `[b]` 구간이 주변 글자보다 굵게 보이지 않는다. 한글은 깨지지 않고 그려진다. D 도 굵기 차이가 크지 않다 (같은 Maplestory 700 계열이라 예상된 결과).
- 한계: 캡처는 격리 컴포넌트 단위이며, 실제 튜토리얼 화면 (`tutorial_storage` 대화창) 전체 캡처는 수행하지 않았다 (미확인).

### 3.4 T02 · T05 판정

| ID | 실제 문자열 · 위치 | 적용 글꼴 | 판정 |
|---|---|---|---|
| T02 11문구 | `tutorial_storage.gd` 대화창 `[b]…[/b]` (선행 보고 2절 표) | `[b]` → Open Sans SemiBold (600), 본문 → Maplestory 700 | 강조가 Maplestory 굵기로 나오지 않고 시각 구분이 약함 |
| T05 판매 타이틀 | `dungeon_ui.gd:453` `_quest_text.text = "[b]마을 판매[/b]…"` (`_show_village`) | 타이틀 `[b]` → Open Sans SemiBold, 목록 본문 → Maplestory 700 | 타이틀 글꼴 계열이 본문과 다름 (T02 와 같은 원인) |

- **공통 원인 (확정)**: `bold_font` 를 지정하지 않아 Godot 기본 테마의 Open Sans SemiBold 가 쓰인다.
- **원인 단정이 아닌 부분**: Open Sans 가 이 화면에서 "굵게" 로 보이는지, 의도한 강조 의미가 무엇인지는 원안 확인 필요.
- **수정 후보 (튜토리얼 · 판매 제목 한정, 전역 변경 제외)**: `_guide_label` (`tutorial_storage.gd:258` 부근) 과 `_quest_text` (`dungeon_ui.gd:1272` 부근) 에 `add_theme_font_override("bold_font", FontService.bold)` 를 지정. 증강 카드와 같은 패턴 (`efe4a48`). `FontService.bold` 가 null 이면 건너뛰는 가드 필요.
- **제외**: `ThemeDB` 기본 글꼴 변경 (전역) 은 지시에 따라 이번 보완에서 다루지 않음.

## 4. T03 상세 (단계 8·9 실패, 반복 실패, 정상 진행, 삽입 단계 goal)

### 4.1 호출 순서 (코드 근거)

| 구분 | 근거 |
|---|---|
| 단계 진행 | `tutorial_storage.gd:350-355` (`check` 통과 시 `_step += 1`, `_show_step`) |
| 단계 진입 1회 | `_show_step` (`:372-373`) 의 `entered` 가드. 재삽입 후에도 이미 진입한 단계의 `enter` 는 다시 실행되지 않음 |
| 실패 처리 | `_on_quest_result` (`:695-702`) → `_insert_retry_steps` (`:704-716`): `ready`(안내) + `retry`(요청) 를 `_step` 자리에 삽입 |
| 다음 버튼 | `_on_guide_next` (`:513-516`) 가 `_step += 1` |
| 재요청 | `retry.enter` → `_retry_spawn` (`:529-532`) → `_spawn_potion_quest` (`_attempt += 1`) |
| 명판 | `_update_goal_and_idle` (`:915`) 이 `TUT_GOAL_TEXTS[_step]` 직접 사용 |

### 4.2 시나리오별 결과

| 시나리오 | 삽입 후 단계 순서 | 명판 (현재 코드) | 판정 |
|---|---|---|---|
| 정상 진행 | 기본 16단계 | 16개 문구 1:1 | 정상 |
| 단계 9 (포탈 전달) 실패 | 9 ready · 10 retry · 11 기존 9 · 12 기존 10 … | 11 번째 = **아이템 판매하기** (오표시) | **재현 (코드)** |
| 단계 8 (요청 · 꺼내기) 실패 | 8 ready · 9 retry · 10 기존 8 · 11 기존 9 … | 기존 8 의 `enter` 는 `entered` 로 막혀 중복 생성 없음. 명판은 9·10 에서 어긋남 | **재현 (코드)**, 중복 요청 없음 |
| 반복 실패 (retry 중 재실패) | 실패 위치마다 `ready` · `retry` 2개 추가 삽입 | `_attempt` 가 증가하며 힌트 단계 분기 (`:704-709`) | 흐름은 동작. 명판 어긋남은 누적 |

- 확인: 단계 8 실패 시 중복 요청이 생긴다는 가설은 `entered` 가드로 **기각**.

### 4.3 goal 연결 수정안 검토 (선행 보고 3절 유지)

1. `_build_steps()` 끝에서 기본 16단계에 `goal` 을 `TUT_GOAL_TEXTS[i]` 로 한 번에 붙인다.
2. `_insert_retry_steps()` 의 `ready` · `retry` 는 대체 기준 단계 (`_steps[_step]`) 의 `goal` 을 복사한다.
3. `_update_goal_and_idle()` 은 `step.get("goal", "")` 로 표시한다.

| 시나리오 (수정 후 예상) | 명판 |
|---|---|
| 정상 진행 | 기존과 동일 (16개) |
| 단계 9 실패 | ready · retry · 기존 9 모두 `회복약 전달하기`, 이후 단계는 원래 문구 |
| 단계 8 실패 | ready · retry · 기존 8 모두 `긴급 요청 물품 꺼내기` |
| 반복 실패 | 삽입 시점 기준 단계의 goal 을 계속 복사 → 어긋남 없음 |

- 변경 파일: `scripts/storage/tutorial_storage.gd` 한 파일. 정식 게임 경로 없음.
- 검증: 위 4개 시나리오 실행 + 정상 16단계 문구 비교.

## 5. T04 상세 (호출 순서 · 자동 닫힘)

### 5.1 호출 순서 (코드 근거)

| 단계 | 근거 |
|---|---|
| 포탈 드롭 (일반 드래그) | `storage_room.gd:1104` `zone_deliver.call(ids)` |
| 전달 처리 | `dungeon_ui.gd` `deliver_ids` (`:297-323`), 각 id 마다 `_deliver_item(id)` |
| 전달 반영 | `dungeon_manager.gd` `put_in_delivery` → `quests.on_delivery_changed()` (`quest_controller.gd:46-49`) |
| 요청 완료 판정 | `quest_controller.gd:84-92` `_evaluate`: 전부 충족 시 `quest.status = SUCCESS` (**이후 `is_active()` 는 false**) |
| 성공 처리 | `dungeon_manager.gd` `_handle` (`:422` 부근): sp 지급, 다음 대기 요청 시작 |
| 자동 닫힘 판정 | `dungeon_ui.gd:319-322`: `carried_ids.is_empty() or _quest_needs_met()` |
| `_quest_needs_met` | `dungeon_ui.gd:326-335`: **첫 줄에서 `quests.is_active()` 가 false 면 `false` 반환** |
| 닫기 | `storage_room.gd:966` `close_inventory()` |
| 수면 진입 | 튜토리얼: 단계 10 (`tutorial_storage.gd:313`) 의 `enter` → `_start_sleep` (`:634`). 정식: `dungeon_manager.gd:195` `flow.begin_sleep()` (클리어 시) |

### 5.2 결함 (정적 확인)

| 항목 | 내용 |
|---|---|
| 현상 (예상) | 긴급 요청의 마지막 품목을 포탈에 넣으면, 보자기에 요청과 무관한 소지품이 남아 있을 때 보자기가 닫히지 않는다 |
| 원인 | 마지막 전달로 `_evaluate` 가 `SUCCESS` 를 세우므로 `_deliver_item` 직후 `_quest_needs_met()` 가 `is_active()` 에서 false 를 받아 항상 false. 닫힘은 `carried_ids.is_empty()` 조건에만 의존 |
| 영향 범위 | **본편 공통 경로** (`deliver_ids`, `_quest_needs_met`, `storage_room.gd` 드래그 전달) |
| 선반 직접 전달 (`_express_deliver`, `dungeon_ui.gd:285-295`) | 닫기 호출 없음. 보자기 창을 여는 경로가 아니므로 본 결함과 별개 (실행 확인 필요, 미확인) |
| 수면 흐름 | 전달 성공 → 요청 종료 → 수면은 튜토리얼 단계 10 의 `enter` 로 진입. 닫힘 판정과 독립 |

### 5.3 최소 수정 후보 (본편 승인 필요)

- `deliver_ids` 에서 닫힘 판정 전에 "이번 전달로 요청이 충족되었는지" 를 기록 (예: `_deliver_item` 호출 전 `_quest_needs_met` 를 미리 평가하거나, 성공 결과 `r["result"] == "success"` 를 받아 판단).
- 부분 전달 · 실패 경로는 건드리지 않는다 (지시 제한). 성공 결과가 나온 경우에만 닫는다.
- 검증: 소지품 있음 / 없음 × 마지막 품목 / 부분 전달 × 정상 / 실패 조합.
- **본편 공통이므로 수정 전 별도 승인 필요.**

## 6. T06 재확인

| 항목 | 결과 |
|---|---|
| 제거 커밋 포함 | `d147cd8` (TUT-FINAL-R01) 은 `origin/master` 의 조상 (확인) |
| 작별 구간 요청 | `tutorial_storage.gd:319-320` 에 요청 없음 (작별 · 준비 완료 안내만) |
| 빵 잔존 | `:317` `추가 물품 정리하기` 구간의 `_spawn_extra_bread` (`add_item` 바닥 배치, 요청 아님). 제거 대상 아님 |
| 필수 학습 · 긴급 회복약 요청 | 유지 확인 (단계 8·9, 재정비 `:704-716`) |
| 실행본 대조 | **미확인** (SHA 미제공). 중복 수정 없음 |

## 7. T07 합성 확인

| 항목 | 결과 |
|---|---|
| 대화창 배경 | `art/ui/tutorial/dialogue_panel.png` (318×168, `tutorial_storage.gd:198-199`) |
| 합성 자료 | `/tmp/claude-0/s/261442298251/scratchpad/fontprobe/g01_check.png` (G01 을 대화창 위에 얹은 확인용 합성, 회색 배경) |
| 관찰 | 가장자리 잔여물 없음. 흰색은 귀 · 볼 · 블라우스 등 의도된 부분 |
| 하단 | 치마 · 꼬리 하단은 대화창 뒤로 가려지는 구성으로 보임 (의도 여부는 설백 확인) |
| 하드 알파 | 반투명 픽셀 0개 → 가장자리 계단. 아트 판단 필요 |
| 판정 | 배경 잔여물 **없음 (확정)**. 아트 수정은 **설백 별도 검수 대상으로 분리** |

## 8. 변경 후보 · 검증 계획 (수정 승인 후)

| 순서 | 대상 | 변경 후보 | 파일 | 본편 영향 | 검증 |
|---|---|---|---|---|---|
| 1 | T03 | 단계별 goal 키 (4.3) | `tutorial_storage.gd` | 없음 | 4개 시나리오 명판, 정상 16단계 |
| 2 | T02 · T05 | 튜토리얼 대화창 · 판매 타이틀 `bold_font` 지정 | `tutorial_storage.gd:258`, `dungeon_ui.gd:1272` 부근 | 판매 타이틀은 본편 공통 | 캡처 비교, 굵기 차이 확인 |
| 3 | T04 | 전달 성공 시 닫힘 판정 (5.3) | `dungeon_ui.gd`, 필요 시 `storage_room.gd` | **본편 공통** | 소지품 유무 × 전달 방식 |
| 4 | T01 | 변경 없음 | - | - | - |
| 5 | T06 | 변경 없음 | - | - | - |
| 6 | T07 | 변경 없음 (설백 검수) | `art/cat_guide/tutorial/g01.png` | 튜토리얼 | 설백 검수 |
| 회귀 | 공통 | `TEST_ONLY=tutorial`, `TEST_ONLY=dungeon` 등 관련 테스트 후 전체 테스트 | - | - | 실패 0 |

## 9. 타 팀 충돌 · 본편 영향

| 파일 | 공유 | 비고 |
|---|---|---|
| `scripts/storage/tutorial_storage.gd` | 튜토리얼 전용 | 최근 TUT-FINAL-R01 과 같은 파일 |
| `scripts/ui_dungeon/dungeon_ui.gd` | **본편 공통** | `deliver_ids`, `_show_village`, `_quest_text` |
| `scripts/storage/storage_room.gd` | **본편 공통** | 드래그 전달 · `close_inventory` |
| `autoload/font_service.gd` | 전역 | 이번 보완 범위 밖 (변경 없음) |
| `art/cat_guide/tutorial/g01.png` | 튜토리얼 · 가이드 | 설백 검수 |

- 충돌 확인: master `9175240` 과 현재 브랜치 차이는 선행 보고 문서 1개뿐 (코드 충돌 없음).

## 10. 미확인 · 실행 불가 항목

| 항목 | 이유 | 확인 방법 |
|---|---|---|
| 대표 실행본 SHA · 버전 | 미제공 | 실행본 정보 요청 |
| 튜토리얼 화면 전체 캡처 (대화창 실제 배치) | 컴포넌트 단위 캡처만 수행 | 격리 실행으로 튜토리얼 단계 캡처 |
| T02 강조 의미 원안 | 원안 자료 없음 | 기획 원안 확인 |
| T04 선반 직접 전달 경로의 닫힘 | 정적 확인만 | 실행 재현 |
| T04 실제 미닫힘 재현 | 정적 확인만 | 소지품 있음 상태에서 마지막 품목 전달 |
| T03 실패 재현 (명판 실제 표시) | 정적 확인 + 컴포넌트 수준 | 튜토리얼 단계 9 실패 실행 |

## 11. 수행하지 않은 것

- 제품 코드 · 자산 · 전역 글꼴 변경 없음 (지시 준수).
- FONT-01 · TUT-FINAL 전체 재개 없음.
- 실제 사용자 저장 데이터 미사용 (격리 headless 실행만).
