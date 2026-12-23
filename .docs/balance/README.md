# 밸런스 폴더

> 게임 버전 **0.18.0** · 생성 기준 커밋 `0db21a9` (자동 생성, `generate.py`)

측정 결과 문서는 날짜별 폴더 (`2026-12-01/`, `2026-12-02/`, `2026-12-03/`) 에 모은다. 이 루트에는 규칙 · 기준 문서만 둔다.

게임 값을 한곳에서 보고 바꾸기 위한 폴더다.

## 파일
| 파일 | 내용 | 원본 |
|---|---|---|
| `dungeon-difficulty.md` | 던전 1~10 의 전투, 드랍, 긴급 요청, 긴급 SP, 마을 판매 시간 | `data/dungeons/dungeons.json` |
| `skill-points.md` | 스킬 비용과 효과, 포인트를 얻는 방법, 실패 한도, 환생 | `data/skills/skills.json` |
| `augments.md` | 옛 증강 (구형 저장 판 전용) 목록, 등급, 값, 가격. 지금의 42종은 공식 기획서 5.3절 | `data/augments/augments.json` |
| `generate.py` | 위 세 문서를 원본에서 다시 만든다 | - |
| `persona-rules.md` · `beginner-behavior-rules.md` | 밸런스 시뮬레이션 패르소나 규칙 | `tools/balance/personas.json` 에 같은 값 |

## 밸런스 시뮬레이션 (2026-12-10 부터)
저장소의 고정 시뮬레이터로 돌린다: `PERSONA=<beginner|regular> CAMPAIGNS=5 tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd`. 사용법 · 행동 모델은 `tools/balance/README.md`. 결과는 날짜 폴더에 적는다.

## 값을 바꾸는 법
1. 원본 파일을 고친다 (아래 표).
2. 저장소 루트에서 `python3 aidlc-docs/balance/generate.py` 를 실행한다.
3. 이 폴더의 `.md` 가 갱신된다. 게임은 원본 파일을 직접 읽으므로 바로 반영된다.

| 바꾸고 싶은 것 | 원본 파일 | 키 |
|---|---|---|
| 던전 난이도, 드랍 개수, 긴급 요청 | `data/dungeons/dungeons.json` | `battle_min/max`, `intake_min/max`, `intake_kinds`, `quest_count`, `quest_quantity`, `quest_time_limit_sec`, `quest_reward_sp`, `sleep_sec`, `intake_potion_ratio` (입고 회복약 비율), `boss_*` · `midboss_*` (보스 · 중간 보스) |
| 마을 최소 수량 | `data/village/village.json` | `sell_reserve_by_dungeon` |
| 스킬 비용과 효과 | `data/skills/skills.json` | `skills[].costs`, `skills[].desc` |
| 판 포인트 양 | `data/skills/skills.json` | `point_rules` |
| 대시 쿨타임 | `data/skills/skills.json` | `dash_cooldown` |
| 증강 42종 | `data/augments/augments_v22.json`, `scripts/growth/augment_v22_effects.gd` | `name`, `rarity`, `desc`, 효과 수치 상수 |
| 마을 판매 시간, 판매 SP | `data/village/village.json` | `sell_sec_per_item`, `sell_min_time`, `sell_items_per_sp` |
| 옛 증강 가격 (지금의 42종은 무료) | `data/economy/economy.json` | `augment_price_by_rarity`, `augment_reroll_price`, `bag_price_per_slot` |
| 아이템 분류 | `data/items/*.tres` | `category` |
| 선반 칸 한도 (개수) | `scripts/storage/slot_rules.gd` | `SLOT_ITEM_LIMIT` |
| 입고 종류 순서 | `scripts/dungeon/dungeon_rules.gd` | `INTAKE_ORDER` |

현재 판매: 아이템 5개마다 SP 1. 증강 선택은 무료, 리롤은 회차마다 최대 2번 3 SP → 6 SP (무료 횟수 먼저). 골드 · EXP 없음, SP 가 유일한 재화. (코드의 `EconomyManager.level` 은 증강 구매 횟수를 세고 HUD 에 Lv 로 표시된다)
