# ART_INDEX (art/ · art_source/ 구분)

이 문서는 **이번 분리(ART-R04~06) 로 옮긴 12개 파일**과 보호 · 예외 경로만 적는다. 전체 322개 목록은 여기 쓰지 않는다.

## 1. 구조

| 폴더 | 용도 | 게임 빌드 · 임포트 |
|---|---|---|
| `art/` | 게임이 불러오는 이미지 (런타임 참조) | 포함 |
| `art_source/` | 원본 · 제공 시트 · 프롬프트 (게임 미사용) | 제외 (`art_source/.gdignore`) |

## 2. 이동한 12개 (구 → 신)

총 12개, 10,583,671 바이트. 하위 경로는 그대로 유지했다 (`art/<경로>` → `art_source/<경로>`).

| 구 경로 | 신 경로 | 분류 | 바이트 | SHA-256 (이동 전후 동일) | 설명 |
|---|---|---|---|---|---|
| `art/floor/delivery_zone/prompt.md` | `art_source/floor/delivery_zone/prompt.md` | 삭제됨 (2026-12-17) | 5,368 | `c89105862a322e6823b8b8195272291a9f13a65028ebd04497ec4a54cb662e8e` | 전달 영역 프롬프트 |
| `art/floor/delivery_zone/source/closed_provided.png` | `art_source/floor/delivery_zone/source/closed_provided.png` | SOURCE (제공 원본) | 2,009,409 | `3cd067e0a225bc20d2e187363cd7392b663be0bff7dc55e4b9a56a179584c676` | 닫힘 전달 영역 제공 원본 |
| `art/floor/delivery_zone/source/open_provided.png` | `art_source/floor/delivery_zone/source/open_provided.png` | SOURCE (제공 원본) | 1,575,151 | `c68d575e6b0cbcc1b8c1a111e25a965051d2f7e2ecbfbc6df11096647cd004df` | 열림 전달 영역 제공 원본 |
| `art/floor/room/prompt.md` | `art_source/floor/room/prompt.md` | 삭제됨 (2026-12-17) | 6,240 | `78214cf23d9196e6f5c5906d869386ce0a05d4845a336e900222f3dd91e1147f` | 방 바닥 프롬프트 |
| `art/floor/room/source/ref_floor_sheet.png` | `art_source/floor/room/source/ref_floor_sheet.png` | REFERENCE (참고 시트) | 2,035,792 | `d078e353a913c26a22d67ffafefb1b64076633e87bf4e1102df31d4b9ed20401` | 방 바닥 참고 시트 |
| `art/floor/room/source/ref_isometric_sheet.png` | `art_source/floor/room/source/ref_isometric_sheet.png` | REFERENCE (참고 시트) | 1,765,840 | `bd036cf9616ec2db408180749be0850614df261aa2fdf9806d5e9b5b9dbad586` | 등각 참고 시트 (게임 미사용) |
| `art/ui/active_skill/prompt.md` | `art_source/ui/active_skill/prompt.md` | 삭제됨 (2026-12-17) | 2,803 | `bd0a43faef514fb6c55204e81a49af00a4ce4fd2822376f4064206c3688fb25c` | 액티브 스킬 아이콘 프롬프트 |
| `art/ui/dungeon_bar/prompt.md` | `art_source/ui/dungeon_bar/prompt.md` | 삭제됨 (2026-12-17) | 3,236 | `d5f18a00b6a19b68895823b8059c406e7a62c7cf685a8d8f9f779052f644464c` | 던전 진행 바 프롬프트 |
| `art/ui/dungeon_bar/source/dungeon_bars_sheet.png` | `art_source/ui/dungeon_bar/source/dungeon_bars_sheet.png` | SOURCE (원본 시트) | 1,689,016 | `0cd3d137792119ea12190adc767f26dc8d74b8c07e0eb89de589cd8e24a6500f` | 던전 진행 바 원본 시트 |
| `art/ui/inventory/prompt.md` | `art_source/ui/inventory/prompt.md` | 삭제됨 (2026-12-17) | 6,562 | `f0cb0d04c327003d52dbfb7fb75cf18f6cf057eb2d315d946b22edd58dfeb354` | 인벤토리 프롬프트 |
| `art/ui/menu_button/prompt.md` | `art_source/ui/menu_button/prompt.md` | 삭제됨 (2026-12-17) | 1,874 | `bfe5e83ff99a9ff2621f727b0f5268ca56fbb71cdd99ac2505f00b89fa2799ce` | 메뉴 버튼 프롬프트 |
| `art/ui/menu_button/source/buttons_provided.png` | `art_source/ui/menu_button/source/buttons_provided.png` | SOURCE (제공 원본) | 1,482,380 | `991dec7909db0c2e70758905433c1eba45d0347fdb4d602344ad4b309fb3b267` | 메뉴 버튼 제공 원본 |

### 2-1. 이동 후 내용 변경 (M07)

아래 4개 프롬프트는 이동 후 상단에 위치 안내 1줄을 추가했다. **이동 당시 값 (표 2)** 과 **현재 값** 을 구분한다.
이동 당시 합계 10,583,671 B 는 변경 전 값이며, 현재 합계는 다르다.

| 현재 경로 | 현재 바이트 | 현재 SHA-256 | 비고 |
|---|---|---|---|
| `art_source/floor/delivery_zone/prompt.md` | 5,585 | `2efc97a910a6ac24aea59d8de63ab1b81a8c9f369db1f2d32178838d0b99b694` | 위치 안내 1줄 추가 (M07, 이동 당시 값과 별개) |
| `art_source/floor/room/prompt.md` | 6,457 | `c7b190fe16b3a53c3c544e56a0bdd16f06cf9fbaef10d77d277d979298219c8d` | 위치 안내 1줄 추가 (M07, 이동 당시 값과 별개) |
| `art_source/ui/active_skill/prompt.md` | 3,020 | `24ed971d1d7916f9f1973fcbe67227ff5f3a09d5b35eddfdea68beb759775d92` | 위치 안내 1줄 추가 (M07, 이동 당시 값과 별개) |
| `art_source/ui/dungeon_bar/prompt.md` | 3,453 | `97edabf75de5bfdcebe22852b00642ffdb4a46c00b36b6169165962abf7e23a3` | 위치 안내 1줄 추가 (M07, 이동 당시 값과 별개) |

## 3. 보호 · 예외 (art/ 에 그대로 둔다)

| 경로 | 이유 |
|---|---|
| `art/main_menu/` (배경 · 버튼 · 로고 · 아이템) | 메인 메뉴 런타임 참조 (`scripts/ui/main_menu.gd`) |
| `art/ui/menu_button/normal.png · focus.png · disabled.png` | 설정 하단 버튼 런타임 참조 (`scripts/ui/ui_style.gd`) |
| `art/ui/dungeon_bar/bar_01~10.png` | 던전 진행 바 동적 호출 (`bar_%02d.png`) |
| `art/main_bg/` 전체 | 기준 원화 (`PROJECT_CONTROL.md` 기준 명시) |
| `art/ending/` 전체 | 기존 엔딩 컷 · 승인 산출물 |
| `art/cat_guide/`, `art/cat_player/` 전체 | 캐릭터 기준 원화 |
| `art/ui/title_logo.png` | 스타일 기준. 현재 로고 여부 미확인 (UNKNOWN) |
| `art/floor/floor_tile.png` | 코드 미참조, 과거 사용 문서 있음 (UNKNOWN) |
| `art/floor/delivery_tile.png` | 코드 미참조, 문서상 미사용 (UNUSED, 삭제 안 함) |
| `art/floor/License.txt`, `art/shelf/License.txt` | 라이선스 (두 파일 해시 동일, 원위치). `art/shelf/License.txt` 의 구형 시트 `shelf_sheet.png` 는 SHELF-01-03 에서 삭제 (미사용 확인), 라이선스 파일은 기록용으로 보존 |
| `art/shelf/shelf_body_96x85.png`, `art/shelf/clutter/overlay_[A-F]_36x12.png` | 신규 선반 본체 (1x) · 잡동사니 오버레이 6종 (칸 번호 k 와 1:1, SHELF-01-02 납품 · SHELF-01-03 적용). 원본은 `art/shelf/source/` |
| `art/ui/magic_icon/prompt.md`, `art/ui/settings/prompt.md`, `art/ui/skill/prompt.md`, `art/ui/skill/source/skill_sheet_provided.png` | 폴더 단위 동적 참조 (CODEX-01-R03 에서 art/ui/skill 로 통합) |
| `art/**/*.import` (34개) | 원본 PNG 와 함께 관리 (이번 이동 대상 아님) |

## 4. 새 원본 보관 규칙

1. 게임에 쓰는 파일은 `art/`, 원본 · 시트 · 프롬프트는 `art_source/` 에 같은 상대 경로로 둔다.
2. `art_source/` 아래 파일은 코드가 불러오면 안 된다 (`res://art_source/` 참조 금지).
3. `art_source/` 에는 `.gdignore` 가 있어 임포트 · 빌드에서 제외된다.
4. 원본을 옮길 때는 `git mv` 로 옮기고, 이동 전후 SHA-256 을 기록한다.
5. 기존 `aidlc-docs/audit.md` 의 과거 경로는 고치지 않는다. 현행 문서의 구 경로는 별도 정리 대상이다.

## 5. 알려진 링크 문제 (미수정)

- `aidlc-docs/` 와 `TEST.md`, `docs/` 의 과거 문서에 구 경로 (`art/floor/delivery_zone/source/` 등) 가 남아 있다. 이번 작업에서는 수정하지 않았다 (지시 범위 밖, 과거 기록 보존).

## 6. 캐릭터 파일 이름 규칙 (art/cat_player/)

- 형식: `<대상>_<방향>_<포즈>.png` (소문자 snake_case, 원본 번호는 이름에 넣지 않음)
- 대상: `player` (관리인)
- 방향: `down` (정면) · `up` (뒤) · `side` (왼쪽 원본. 오른쪽은 게임에서 수평 반전)
- 포즈: `idle` (정지 I) · `walk_a` · `walk_b` (걷기 A·B) · `dash_jump` (대시 점프 J)
- 폴더: `walk/` (정지·걷기 9장), `dash/` (대시 점프 3장)

### 6-1. 현행 파일과 원본 번호

| 현행 경로 | 포즈 | 원본 번호 (ZIP) |
|---|---|---|
| `walk/player_down_idle.png` | 정지 I (정면) | 45724 |
| `walk/player_down_walk_a.png` | 걷기 A (정면) | 45722 |
| `walk/player_down_walk_b.png` | 걷기 B (정면) | 45723 |
| `walk/player_up_idle.png` | 정지 I (뒤) | 45737 |
| `walk/player_up_walk_a.png` | 걷기 A (뒤) | 45760 |
| `walk/player_up_walk_b.png` | 걷기 B (뒤) | 45761 |
| `walk/player_side_idle.png` | 정지 I (왼쪽) | left_idle |
| `walk/player_side_walk_a.png` | 걷기 A (왼쪽) | left_walk_01 |
| `walk/player_side_walk_b.png` | 걷기 B (왼쪽) | left_walk_02 |
| `dash/player_down_dash_jump.png` | 대시 점프 J (정면) | dash_down |
| `dash/player_up_dash_jump.png` | 대시 점프 J (뒤) | dash_up |
| `dash/player_side_dash_jump.png` | 대시 점프 J (왼쪽) | dash_left |

### 6-2. 삭제된 구형 자산 (정보만 보존)

| 구 경로 | 내용 | 처리 |
|---|---|---|
| `art/cat_player/player_sheet.png` | 구형 관리인 픽셀 시트 (256×1024, 1열×4행, 걷기 없음) | 대표 승인 후 삭제 |
| `art/cat_player/prompt.md` | 구형 이미지 생성 프롬프트 (3열×4행) | 이미지 생성 완료로 삭제 |
| `art/cat_player/source/player_ref_4view.png` | 구형 4방향 참고 원화 | 현행 참조 없음으로 삭제 (Git 이력 보존) |

### 6-3. 마법 시전 포즈 (art/cat_player/magic/, CHAR-01-04-B02)

- 형식: `player_down_<스킬 ID>.png` (포즈 자리에 실제 스킬 ID 를 씀). 정면 전용 1장씩, 1312×1199 RGBA, 투명 배경
- 스킬 ID 와 파일: `find_same` → `player_down_find_same.png` · `auto_pick` → `player_down_auto_pick.png` · `auto_sort` → `player_down_auto_sort.png` · `time_stop` → `player_down_time_stop.png`
- 납품 ZIP 의 `player_down_auto_pickup.png` 는 스킬 ID (`auto_pick`) 에 맞춰 `player_down_auto_pick.png` 로 이름을 바꿔 등록했다.
- GIF · 비교 시트 · alignment.json 은 런타임에 넣지 않는다.
