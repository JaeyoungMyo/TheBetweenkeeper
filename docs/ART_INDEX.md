# ART_INDEX (assets/art/ 구조 · 개발 자료 제외 기준)

현행 구조는 ART-CLEANUP-01 (2026-12-21, 중앙 결정) 기준이다. 2절 · 2-1절은 ART-R04~06 당시 이동 기록이라 구 경로를 그대로 둔다.

## 1. 구조

| 폴더 | 용도 | 게임 빌드 · 임포트 |
|---|---|---|
| `assets/art/characters/keeper/` | 관리인 (player: 걷기 · 대시 · 마법 포즈, guide: 튜토리얼 가이드) | 포함 |
| `assets/art/characters/{hero,monster,boss}/` | 용사 패널 캐릭터 (256×256, 발 기준점 (128,232), 밉맵) | 포함 |
| `assets/art/characters/npc/` | 떠돌이 상인 (`merchant_idle.png`, 256×256) | 포함 |
| `assets/art/environment/camp/` | 공용 야영지 낮 · 밤 (`camp_day.png` · `camp_night.png`, 1280×184) | 포함 |
| `assets/art/environment/dungeon/` | 용사 패널 던전 배경 (`bg_01.png` 마을 앞 · `bg_02.png` 초원 길 · `bg_03.png` 어두운 숲 · `bg_04.png` 오래된 광산 · `bg_05.png` 고대 유적 · `bg_06.png` 얼음 동굴 · `bg_07.png` 황야 협곡 · `bg_08.png` 용암 골짜기 · `bg_09.png` 마왕성 입구 · `bg_10.png` 마왕성 (+ `demon_king_throne.png` 왕좌), 1280×184 좌우 반복) | 포함 |
| `assets/art/environment/` | 창고 바닥 (`floor/room`, `floor/delivery_zone`) · 선반 (`shelf/sprites`) | 포함 |
| `assets/art/items/` | 아이템 시트 · 주문서 아이콘 | 포함 |
| `assets/art/icons/` | 아이콘 (`augment` 42종 · `skill` · `magic`) | 포함 |
| `assets/art/ui/` | 화면 UI (main_menu · settings · skill · codex · augment · dungeon_bar · menu_button · tutorial) | 포함 |
| `assets/art/illustrations/` | 원화 (`ending/<엔딩 ID 소문자>/`, `ending/epilogue/`, `prologue/`) | 포함 |
| `art_source/` | ART-CLEANUP-01 STEP05-R01 에서 전체 삭제. 복구는 Git 이력 (결과 보고서 4절) | 없음 |
| `aidlc-docs/`, `docs/`, `screenshots/` | 개발 문서 · 증빙 · 캡처 (런타임 참조 없음) | 제외 (각 폴더 `.gdignore`) |

- 파일 · 폴더 이름은 소문자 snake_case. 대문자 ID 로 찾는 그림 (증강 `A01`, 도감 `F01` 등) 은 코드가 `to_lower()` 로 바꿔 찾는다.
- 선반 그림은 `environment/shelf/sprites/` (구 `source/`, STEP05-R01 에서 이름 변경). 런타임에서 쓰는 그림이며 원본이 아니다. 오버레이는 `r02/overlay_a~f.png` (소문자).
- 메타데이터: `.import` · `.uid` 는 저장소에 공유하고, 변환 결과물 `.godot/` 는 각자 만든다 (2026-12-21 대표 결정). 문서 · 캡처 폴더의 `.import` 는 공유하지 않는다.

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

## 3. 보존 · 예외

| 경로 | 이유 |
|---|---|
| `assets/art/ui/dungeon_bar/bar_01~10.png` | 던전 진행 바 동적 호출 (`bar_%02d.png`) |
| `assets/art/ui/menu_button/normal · focus · disabled.png` | 설정 하단 버튼 (`ui_style.gd`, `menu_button/%s.png`) |
| `assets/art/environment/floor/License.txt` | Kenney Tiny Dungeon (CC0) 라이선스 기록. 이 라이선스의 타일 (`floor_tile.png`, `delivery_tile.png`) 은 ART-CLEANUP-01 STEP 03 에서 삭제 (미사용). 파일은 기록용으로 보존 |
| `assets/art/environment/shelf/sprites/` | 선반 본체 · 잡동사니 오버레이 6종. 런타임 preload (`storage_facility.gd`) |
| (삭제) 원본 시트 10종 (`art_source/` 전체) | STEP05-R01 에서 삭제. 게임 · 도구 참조 없음. 복구 SHA · 경로는 결과 보고서 4절 |

삭제 이력: ART-CLEANUP-01 STEP 03 (미사용 53장, `docs/reports/ART-CLEANUP-01_inventory.csv` 의 DELETE-CANDIDATE), 선반 `License.txt` (직접 제작물이라 라이선스 없음).

## 4. 원본 보관 규칙

1. 게임에 쓰는 파일은 `assets/art/` 에 둔다. 제작 원본 · 시트는 저장소에 두지 않고 필요할 때 Git 이력에서 복구한다 (STEP05-R01 대표 결정).
2. 개발 자료 (`aidlc-docs/`, `docs/`, `screenshots/`) 는 `.gdignore` 로 임포트 · 배포에서 제외한다. 파일은 Git 추적을 유지한다.
3. 게임 코드는 개발 자료 폴더를 `res://` 로 읽지 않는다.
4. 원본을 옮길 때는 `git mv` 로 옮기고, 이동 전후 SHA-256 을 기록한다.
5. 과거 보고서 · `aidlc-docs/audit.md` 의 구 경로는 고치지 않는다.

## 5. 알려진 링크 문제 (미수정)

- `aidlc-docs/` 와 `TEST.md`, `docs/` 의 과거 문서에 구 경로 (`art/floor/delivery_zone/source/` 등) 가 남아 있다. 이번 작업에서는 수정하지 않았다 (지시 범위 밖, 과거 기록 보존).

## 6. 캐릭터 파일 이름 규칙 (assets/art/characters/keeper/player/)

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

### 6-3. 마법 시전 포즈 (assets/art/characters/keeper/player/magic/, CHAR-01-04-B02)

- 형식: `player_down_<스킬 ID>.png` (포즈 자리에 실제 스킬 ID 를 씀). 정면 전용 1장씩, 1312×1199 RGBA, 투명 배경
- 스킬 ID 와 파일: `find_same` → `player_down_find_same.png` · `auto_pick` → `player_down_auto_pick.png` · `auto_sort` → `player_down_auto_sort.png` · `time_stop` → `player_down_time_stop.png`
- 납품 ZIP 의 `player_down_auto_pickup.png` 는 스킬 ID (`auto_pick`) 에 맞춰 `player_down_auto_pick.png` 로 이름을 바꿔 등록했다.
- GIF · 비교 시트 · alignment.json 은 런타임에 넣지 않는다.
