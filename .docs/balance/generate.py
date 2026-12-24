#!/usr/bin/env python3
"""밸런스 문서 생성기. 원본 데이터 (data/*.json, data/items/*.tres) 를 읽어 이 폴더의 표를 다시 만든다.

사용법 (저장소 루트에서):
    python3 .docs/balance/generate.py

값을 바꾸고 싶으면 아래 원본 파일을 고친 뒤 이 스크립트를 다시 실행한다. 이 폴더의 .md 는 직접 고치지 않는다.
  - 던전 난이도 · 드랍 · 긴급 요청:   data/dungeons/dungeons.json
  - 스킬 · 포인트 · 환생 · 실패 한도:  data/skills/skills.json
  - 증강:                            data/augments/augments.json
  - 경제 · 가격 · 판매 비율:           data/economy/economy.json, data/village/village.json
  - 아이템 분류:                     data/items/*.tres
  - 선반 칸 한도 (개수):              scripts/storage/slot_rules.gd (SLOT_ITEM_LIMIT)
"""
import hashlib
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = pathlib.Path(__file__).resolve().parent


def load(rel):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def items():
    out = {}
    for f in sorted((ROOT / "data/items").glob("*.tres")):
        txt = f.read_text(encoding="utf-8")
        iid = re.search(r'item_id = "([^"]*)"', txt)
        name = re.search(r'display_name = "([^"]*)"', txt)
        cat = re.search(r'category = "([^"]*)"', txt)
        out[iid.group(1)] = {
            "name": name.group(1) if name else iid.group(1),
            "category": cat.group(1) if cat else "",
        }
    return out


def intake_order():
    """던전별 입고 목록 (누적) 의 마지막 던전 목록 = 입고 종류 순서. 원본 data/dungeons/dungeon_items.json"""
    return load("data/dungeons/dungeon_items.json")["dungeons"][-1]["items"]


def table(header, rows):
    out = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    out += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return "\n".join(out)


def gen_dungeons():
    dungeons = load("data/dungeons/dungeons.json")
    eco = load("data/economy/economy.json")
    vil = load("data/village/village.json")
    order = intake_order()
    it = items()
    slot_limit = re.search(r"SLOT_ITEM_LIMIT := (\d+)", (ROOT / "scripts/storage/slot_rules.gd").read_text(encoding="utf-8")).group(1)
    rows = []
    for x in dungeons:
        n = x["no"]
        tl = x["quest_time_limit_sec"]  # 0.7.3: 수량 보정 없음 (20초 고정)
        sell_time = max(vil["sell_min_time"], round((x["battle_min"] + x["battle_max"]) / 2 * (x["intake_min"] + x["intake_max"]) / 2 * vil["sell_sec_per_item"]))
        bmean = (x["battle_min"] + x["battle_max"]) / 2
        dmean = (x["intake_min"] + x["intake_max"]) / 2
        rows.append([
            n, x.get("name", ""), f'{x["battle_min"]}~{x["battle_max"]}',
            f'{x["intake_min"]}~{x["intake_max"]}', f'{bmean * dmean:.0f}',
            f'{x.get("intake_kinds", "?")}종',
            f'{x["quest_count"]} x {x["quest_quantity"]}',
            f'{tl}초', x["quest_reward_sp"],
            f"{sell_time}초",
            x["sleep_sec"],
            f'{round(x.get("intake_potion_ratio", 0) * 100)}%',
        ])
    kinds_txt = "\n".join(f"{i + 1}. {order[i]} ({it.get(order[i], {}).get('name', '')})" for i in range(len(order)))
    return f"""# 던전 난이도 값 (자동 생성)

> 이 문서는 `.docs/balance/generate.py` 가 만든다. 값을 바꾸려면 `data/dungeons/dungeons.json` 을 고친 뒤 스크립트를 다시 실행한다.

## 표

{table(["던전", "이름", "전투 수", "드랍 (전투당)", "드랍 기대치", "입고 종류", "긴급 요청 (수 x 수량)", "제한 시간", "긴급 SP", "마을 판매 시간", "수면(초)", "입고 회복약 비율"], rows)}

열 설명:
- 드랍 기대치 = 전투 수 평균 x 드랍 평균 (던전 한 번에 떨어지는 대략의 개수)
- 제한 시간 = `quest_time_limit_sec` (0.7.3 부터 20초 고정, 스킬 · 증강 보너스 제외)
- 입고 회복약 비율 = `intake_potion_ratio` (0.12.5): 입고 수 x 비율 (올림) 만큼은 무조건 그 던전 회복약. 다음 입고 전까지 나올 요청 수가 더 크면 그만큼 (최소 1)
- 마을 판매 시간 = 전투 수 평균 x 드랍 평균 x 아이템당 {vil["sell_sec_per_item"]}초 (최소 {vil["sell_min_time"]}초, `data/village/village.json`)

## 입고 종류 순서 (던전이 깊어질수록 앞에서부터 늘어난다, `data/dungeons/dungeon_items.json`. 주문서는 입고 풀에 없고 입고 1개당 1.5% 추첨)
{kinds_txt}

던전 1 첫 전투 고정 입고: {", ".join(dungeons[0].get("fixed_intake_battle1", []))}

## 마을 판매
- 마을 방문 중 제한 시간 동안 전달 영역에 넣은 아이템이 팔린다. 퀘스트가 아니며 성공 · 실패는 없다
- 판매한 아이템 {vil["sell_items_per_sp"]}개마다 SP 1 (`sell_items_per_sp`)
- 분류별 보관 최소치는 던전마다 다르다 (`sell_reserve_by_dungeon`, 기획서 6.2절, 방금 끝낸 던전 기준): {" / ".join(f"{i + 1}: " + " · ".join(f"{k} {v}" for k, v in r.items()) for i, r in enumerate(vil["sell_reserve_by_dungeon"]))}. 회복약은 소 · 중 · 대 따로 팔고, 회복약 단계가 바뀌는 마을 (던전 3 · 6 뒤) 은 회복약을 남기지 않는다 (0.12.3). 최소치를 넘는 것만 판다. 표에 없는 분류 (재료 · 장신구) 는 `sell_reserve_default` ({vil['sell_reserve_default']}) 개를 남긴다
- 시간이 끝나면 남은 아이템은 맵으로 돌아간다. 많이 비울수록 다음 던전을 더 채울 수 있다
- 선반 한 칸에는 아이템 {slot_limit}개까지 들어간다 (무게 없음, `SLOT_ITEM_LIMIT`)
"""


def dash_cooldowns(sk: dict) -> list:
    """대시 쿨타임 (레벨별 초). v2 는 대시 스킬의 values 가 쿨타임 표, 기존 데이터는 dash_cooldown 키"""
    if "dash_cooldown" in sk:
        return sk["dash_cooldown"]
    return next(s for s in sk["skills"] if s["id"] == "dash")["values"]


def gen_skills():
    sk = load("data/skills/skills.json")
    eco = load("data/economy/economy.json")
    vil = load("data/village/village.json")
    rows = []
    for s in sk["skills"]:
        costs = s["costs"]
        total = sum(costs)
        rows.append([s["name"], s["kind"], len(costs), " · ".join(str(c) for c in costs), total, s["desc"]])
    rules = sk["point_rules"]
    return f"""# 스킬 · 포인트 · 환생 값 (자동 생성)

> 이 문서는 `.docs/balance/generate.py` 가 만든다. 값을 바꾸려면 `data/skills/skills.json` 을 고친 뒤 스크립트를 다시 실행한다.

## 스킬

{table(["스킬", "종류", "최대 레벨", "레벨별 비용 (포인트)", "합계", "설명"], rows)}

- 비용: 스킬마다 레벨별 비용 표를 따로 가진다 (표의 값을 그대로 쓴다). 쓰는 포인트는 판 포인트 (SP) 와 같은 재화
- 모든 스킬 합계: **{sum(sum(s["costs"]) for s in sk["skills"])} 포인트**
- 대시 쿨타임 (레벨별): {" → ".join(f"{c}초" for c in dash_cooldowns(sk))}

## 판 포인트 (스킬 포인트를 얻는 방법)

| 상황 | 포인트 |
|---|---|
| 전투 1회 끝 | {rules["battle_finished"]} |
| 던전 클리어 | {rules["dungeon_clear"]} |
| 긴급 요청 성공 | 던전별 보상 SP (`dungeons.json` `quest_reward_sp`) |
| 마을 판매 | 판매한 아이템 {vil["sell_items_per_sp"]}개마다 SP 1 (마을 방문 시간 안에 전달 영역에 넣은 것) |
| 증강 구매 시 환생 포인트 | 노말 1 · 레어 2 · 에픽 3 (판이 끝나면 스킬 포인트에 합쳐진다) |

판이 끝나거나 환생하면 이번 판의 SP 와 환생 포인트가 **모두 영구 스킬 포인트로 합쳐진다** (재화는 하나). 스킬은 메인 메뉴 스킬 화면에서 찍는다.

## 실패 한도
- 기본 실패 한도 3 (판 전체). 스킬 "실패 가능 횟수 +1" 레벨마다 +1

## 환생
- 던전 2 도달 뒤부터 가능 (튜토리얼에서는 없다)
- 환생 자체는 판을 끝내고 스킬 포인트를 옮기는 역할 (환생 횟수는 표시만 한다)
- 환생하면 이번 판 저장은 지워지고 메인 메뉴로 돌아간다 (메뉴 P · ESC 의 환생 버튼을 두 번 눌러 확정)
"""


def gen_augments():
    aug = load("data/augments/augments.json")
    eco = load("data/economy/economy.json")
    rw = load("data/augments/rarity.json")["weights"]
    rows = []
    for a in aug:
        rows.append([a["name"], a["id"], {"normal": "노말", "rare": "레어", "epic": "에픽"}[a["rarity"]], a["desc"], a["max"], a["value"]])
    return f"""# 증강 목록 (자동 생성)

> 이 문서는 `.docs/balance/generate.py` 가 만든다. 값을 바꾸려면 `data/augments/augments.json` 을 고친 뒤 스크립트를 다시 실행한다.

던전 하나가 끝나면 (수면 전) 증강 제안이 뜬다. 증강은 던전마다 적용된다 (게임오버 · 마지막 던전 클리어 때는 제안이 없다). 후보 3개 중 하나를 SP 로 살 수 있다. 구매하거나 Esc 로 넘기면 제안이 닫힌다. V2.2에서는 미선택 후보가 이후 회차에 다시 등장할 수 있다 (B 키 상점은 없다). R 은 SP 를 내고 후보를 다시 뽑는다 (리롤 {eco["augment_reroll_price"]} SP, 판마다 무료 리롤 스킬 횟수만큼 무료). 같은 증강은 판마다 한 번만 얻을 수 있다 (항목당 1회).

## 가격
- 등급별 고정 가격: 노말 {eco["augment_price_by_rarity"]["normal"]} SP · 레어 {eco["augment_price_by_rarity"]["rare"]} SP · 에픽 {eco["augment_price_by_rarity"]["epic"]} SP
- 가방 확장은 손에 드는 칸이 늘수록 +{eco["bag_price_per_slot"]} x (가방 칸 - 2) 만큼 더 비싸진다
- 증강을 살 때마다 등급에 따라 환생 포인트를 얻는다: 노말 {eco["rebirth_by_rarity"]["normal"]} · 레어 {eco["rebirth_by_rarity"]["rare"]} · 에픽 {eco["rebirth_by_rarity"]["epic"]} (판이 끝나면 스킬 포인트에 합쳐진다)


등급별 추첨 가중치 (`data/augments/rarity.json`): 노말 {rw["normal"]} · 레어 {rw["rare"]} · 에픽 {rw["epic"]} (숫자가 클수록 자주 나온다)

{table(["증강", "id", "등급", "설명", "최대 횟수", "1회당 값"], rows)}

- 가방 확장: 손에 드는 개수를 늘린다 (기본 2칸, 최대 15칸). 노말 +2, 레어 +4, 에픽 +6 (등급마다 별도 항목, 각 1회)
- 줍기 범위: 노말 +50%, 레어 +100% (기본 48px 에 더해진다, 각 1회)
- 이동 속도는 1회당 값만큼 더해진다
- 선반 추가 · 선반 칸 추가 · 가방 확장 · 줍기 범위 · 이동 · 요청 · 쓰러짐 · 바닥 증강이 있다. 운반 배수 증강과 판매 가치 증강은 제거되었다
"""


def gen_readme():
    eco = load("data/economy/economy.json")
    return f"""# 밸런스 폴더

측정 결과 문서는 날짜별 폴더 (`2026-12-01/`, `2026-12-02/`, `2026-12-03/`) 에 모은다. 이 루트에는 규칙 · 기준 문서만 둔다.

게임 값을 한곳에서 보고 바꾸기 위한 폴더다.

## 파일
| 파일 | 내용 | 원본 |
|---|---|---|
| `dungeon-difficulty.md` | 던전 1~10 의 전투, 드랍, 긴급 요청, 긴급 SP, 마을 판매 시간 | `data/dungeons/dungeons.json` |
| `skill-points.md` | 스킬 비용과 효과, 포인트를 얻는 방법, 실패 한도, 환생 | `data/skills/skills.json` |
| `augments.md` | 증강 목록, 등급, 값, 증강 가격 | `data/augments/augments.json` |
| `generate.py` | 위 세 문서를 원본에서 다시 만든다 | - |
| `persona-rules.md` · `beginner-behavior-rules.md` | 밸런스 시뮬레이션 패르소나 규칙 | `tools/balance/personas.json` 에 같은 값 |

## 밸런스 시뮬레이션 (2026-12-10 부터)
저장소의 고정 시뮬레이터로 돌린다: `PERSONA=<beginner|regular> CAMPAIGNS=5 godot --headless --path . -s res://tools/balance/run_balance.gd`. 사용법 · 행동 모델은 `tools/balance/README.md`. 결과는 날짜 폴더에 적는다.

## 값을 바꾸는 법
1. 원본 파일을 고친다 (아래 표).
2. 저장소 루트에서 `python3 .docs/balance/generate.py` 를 실행한다.
3. 이 폴더의 `.md` 가 갱신된다. 게임은 원본 파일을 직접 읽으므로 바로 반영된다.

| 바꾸고 싶은 것 | 원본 파일 | 키 |
|---|---|---|
| 던전 난이도, 드랍 개수, 긴급 요청 | `data/dungeons/dungeons.json` | `battle_min/max`, `intake_min/max`, `intake_kinds`, `quest_count`, `quest_quantity`, `quest_time_limit_sec`, `quest_reward_sp`, `sleep_sec`, `intake_potion_ratio` (입고 회복약 비율), `boss_*` · `midboss_*` (보스 · 중간 보스) |
| 마을 최소 수량 | `data/village/village.json` | `sell_reserve_by_dungeon` |
| 스킬 비용과 효과 | `data/skills/skills.json` | `skills[].costs`, `skills[].desc` |
| 판 포인트 양 | `data/skills/skills.json` | `point_rules` |
| 대시 쿨타임 | `data/skills/skills.json` | `dash_cooldown` |
| 증강 | `data/augments/augments.json` | `max`, `value` |
| 마을 판매 시간, 판매 SP | `data/village/village.json` | `sell_sec_per_item`, `sell_min_time`, `sell_items_per_sp` |
| 증강 가격 | `data/economy/economy.json` | `augment_price_by_rarity`, `augment_reroll_price`, `bag_price_per_slot` |
| 아이템 분류 | `data/items/*.tres` | `category` |
| 선반 칸 한도 (개수) | `scripts/storage/slot_rules.gd` | `SLOT_ITEM_LIMIT` |
| 입고 종류 순서 | `scripts/dungeon/dungeon_rules.gd` | `INTAKE_ORDER` |

현재 판매: 아이템 {load("data/village/village.json")["sell_items_per_sp"]}개마다 SP 1. 증강 가격 노말 {eco["augment_price_by_rarity"]["normal"]} · 레어 {eco["augment_price_by_rarity"]["rare"]} · 에픽 {eco["augment_price_by_rarity"]["epic"]} SP, 리롤 {eco.get("augment_reroll_price")} SP. 골드 · EXP 없음, SP 가 유일한 재화. (코드의 `EconomyManager.level` 은 증강 구매 횟수를 세고 HUD 에 Lv 로 표시된다)
"""


def skill_positions() -> dict:
    """스킬 화면 고정 좌표 (캔버스 단위, 원점 = 획득 SP 증가). 원본은 scripts/ui/skill_panel.gd 의 POS 다."""
    src = (ROOT / "scripts/ui/skill_panel.gd").read_text(encoding="utf-8")
    block = src.split("const POS := {", 1)[1].split("\n}", 1)[0]
    return {m.group(1): [float(m.group(2)), float(m.group(3))]
            for m in re.finditer(r'"(\w+)": Vector2\((-?[\d.]+), (-?[\d.]+)\)', block)}


def tree_asset_hashes() -> dict:
    """스킬 트리 그림 (art/ui/skill/tree) 의 SHA-256. 실제 파일에서 계산한다 (손으로 쓰지 않는다)"""
    folder = ROOT / "assets/art/ui/skill/tree"
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(folder.glob("*.png"))}


def gen_skill_tree():
    """스킬 트리 (방사형) 를 JSON 으로 만든다. 원본은 data/skills/skills.json 의 requires 와 scripts/ui/skill_panel.gd 의 POS."""
    skills = load("data/skills/skills.json")["skills"]
    pos = skill_positions()
    nodes = []
    for s in skills:
        nodes.append({
            "id": s["id"],
            "name": s["name"],
            "pos": pos[s["id"]],
            "max_level": len(s["costs"]),
            "costs": s["costs"],
            "effect": s["desc"],
            "requires": s.get("requires"),
            "requires_level": 1 if s.get("requires") else 0,
        })
    nodes.sort(key=lambda n: n["id"])
    tree = {
        "source": "data/skills/skills.json (requires) · scripts/ui/skill_panel.gd (POS 고정 좌표)",
        "rule": "선행 스킬의 레벨이 requires_level 이상이어야 찍을 수 있다. 루트는 획득 SP 증가 하나이고, 모든 스킬이 선행 관계로 이어진다. 선행을 습득하면 직계 하위가 공개된다.",
        "nodes": nodes,
        "total_max_levels": sum(n["max_level"] for n in nodes),
        "assets": tree_asset_hashes(),
    }
    return json.dumps(tree, ensure_ascii=False, indent=2) + "\n"


def game_stamp() -> str:
    """게임 버전 (project.godot) 과 생성 시점 커밋 SHA. 값은 저장소에서 읽는다 (손으로 쓰지 않는다)"""
    m = re.search(r'config/version="([^"]*)"', (ROOT / "project.godot").read_text(encoding="utf-8"))
    version = m.group(1) if m else "unknown"
    try:
        import subprocess
        sha = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--short", "HEAD"], capture_output=True, text=True, check=True).stdout.strip()
    except Exception:
        sha = "unknown"
    return f"> 게임 버전 **{version}** · 생성 기준 커밋 `{sha}` (자동 생성, `generate.py`)"


def stamped(text: str) -> str:
    """첫 제목 줄 바로 아래에 버전 · 커밋을 넣는다"""
    head, sep, rest = text.partition("\n")
    return head + "\n\n" + game_stamp() + "\n" + rest


if __name__ == "__main__":
    (OUT / "dungeon-difficulty.md").write_text(stamped(gen_dungeons()), encoding="utf-8")
    (OUT / "skill-points.md").write_text(stamped(gen_skills()), encoding="utf-8")
    (OUT / "augments.md").write_text(stamped(gen_augments()), encoding="utf-8")
    (OUT / "README.md").write_text(stamped(gen_readme()), encoding="utf-8")
    (OUT / "skill-tree.json").write_text(gen_skill_tree(), encoding="utf-8")
    print("generated:", ", ".join(p.name for p in sorted(OUT.glob("*.md"))))
