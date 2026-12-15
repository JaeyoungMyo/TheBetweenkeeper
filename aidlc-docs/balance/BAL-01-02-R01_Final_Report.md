# BAL-01-02-R01 최종 보고서 (저장 격리 최종 보완 검증)

**기준 브랜치**: `claude/affectionate-bell-ncflrj` · **보고 기준 커밋**: `d2b7f2f` (확인 완료, 작업 트리 깨끗함)
**게임 버전**: 0.19.0 · **엔진**: Godot 4.7.2.stable (headless)
**코드 변경**: 없음 (검증 전용). 승인값·행동 모델 수치 변경 없음. master 병합·PR·버전 변경 없음. 대규모 캠페인 실행 없음.

## 1. 실행 명령과 격리 경로

| 항목 | 값 |
|---|---|
| 실행 명령 | `PERSONA=<regular\|beginner> CAMPAIGNS=<n> SEED=<s> [OUT=<f>] godot --headless --path . -s res://tools/balance/run_balance.gd` |
| 격리 HOME | `/tmp/claude-0/s/008298017593/scratchpad/r01/home` |
| 격리 XDG_DATA_HOME | `/tmp/claude-0/s/008298017593/scratchpad/r01/xdg` (사용자 데이터: `…/xdg/godot/app_userdata/아공간 관리인/`) |
| 격리 XDG_CONFIG_HOME | `/tmp/claude-0/s/008298017593/scratchpad/r01/cfg` |
| 실제 사용자 경로 확인 | `/root/.local/share/godot` 미생성 (전 실행 후 확인) |
| 가짜 실제 파일 | `save.dat`, `save.dat.bak`, `settlement.cfg`, `meta.cfg`, `settings.cfg` (내용은 `REAL-…` 문자열, 실제 저장 아님) |

## 2. 검증 결과

| # | 검증 | 방법 | 결과 | 판정 |
|---|---|---|---|---|
| V1 | 해시 불일치 → 종료 코드 3 | 실행 중(캠페인 1 완료 후) 가짜 `save.dat` 에 한 줄 추가 | exit=3, 메시지 `격리 위반: 실제 사용자 파일 변화 ["save.dat"]`, 접두사 잔여 0 | **통과** |
| V2 | 강제 종료 중 실제 파일 보존 | 캠페인 1 완료 후 Godot 프로세스 `kill -9` (PID 확인, 종료 확인) | 실제 5개 파일 md5 전후 동일. 접두사 파일 4개 잔존 | **통과** |
| V3 | 강제 종료 잔여물 다음 실행 정리 | V2 직후 정상 실행 | 시작 시 잔여 4개 정리 (실행 전 잔여 4 → 실행 후 0), 실제 파일 해시 동일 | **통과** |
| V4 | 삭제 대상 제한 | 유사 이름 4종 심기 (`sim_balanced.txt`, `sim_balance`, `xsim_balance_y.cfg`, `sim_balance_dir/` 디렉터리) | `sim_balance_` 접두사 **일반 파일**만 삭제. 나머지 3개와 디렉터리 유지 | **통과** |
| V5 | 동일 시드 반복 재현성 | 일반, 시드 20261600, 1캠페인 2회 | 출력 파일 `diff` 동일 (IDENTICAL) | **통과 (최소 사례)** |
| V6 | 동시 실행 충돌 | 같은 페르소나 두 실행 (A: 2캠페인, B: 1캠페인, 시드 20261600/20261601) 동시 | 둘 다 exit 0. A 리포트 표가 단독 2캠페인 실행과 동일 (경고 줄 제외). B 는 같은 파일 공유 | **부분 통과 (아래 잔여 위험 R-2)** |
| V7 | 실제 저장 경로 포괄 | 모든 실행의 해시 검사 (접두사 없는 최상위 일반 파일 전부) | 전체 실행에서 변화·신규 파일 0 (exit 0 마다 `변화 없음`) | **통과 (실행 경로 기준)** |
| V8 | 엔딩 기록 포함 | 엔딩 기록(`codex_endings`, `ending_fragments`)은 `meta.cfg` 에 저장, 정산 저널은 `settlement.cfg` | 두 경로 모두 `sim_balance_` 로 재지정 확인 (코드 `run_balance.gd`) | **코드 확인 + 실행 간접 확인** |

참고: 수정하지 않은 행동 모델 결과 (일반 1캠페인, 시드 20261600) = 클리어, 판 6, 환생 5, 2.29 h. 이전 기준과 동일.

## 3. 해시 검사 대상과 제외

| 구분 | 포함 여부 | 규칙 |
|---|---|---|
| 사용자 디렉터리 최상위 일반 파일 (접두사 없음) | **검사** | 이름 → md5 (`FileAccess.get_md5`). 시작·종료 비교 |
| 접두사 `sim_balance_` 파일 | 제외 | 시뮬레이션 전용. 시작·종료 때 삭제 |
| 하위 폴더 (`logs/`, `objectdb_snapshots/`) | 제외 | 엔진이 쓰는 로그·캐시. 시뮬레이션 저장 아님 |
| 검사 실패 시 | exit 3 | 변화 목록을 출력. 접두사 파일은 먼저 정리 후 판정 |

검사 범위의 한계: 하위 폴더 안의 쓰기는 보지 않는다. 접두사 파일끼리의 충돌은 검사하지 않는다.

## 4. 동시 실행과 잔여 위험

| ID | 위험 | 근거 | 수준 |
|---|---|---|---|
| R-1 | 강제 종료 시 접두사 파일 잔여 | V2 (잔여 4개) | 낮음. 다음 실행 시 자동 정리 (V3) |
| R-2 | 같은 페르소나 동시 실행 시 한 실행의 시작 정리가 다른 실행의 살아 있는 파일을 지움 | 파일 이름이 페르소나별 고정 (`sim_balance_meta_<persona>.cfg`, 판 저장과 설정은 전역 고정). V6 에서는 결과 동일 | **중간**. 결과 오염이 안 나온 것은 한 시험의 결과일 뿐 보장이 아님 |
| R-3 | 다른 페르소나 동시 실행 시 설정 파일 (`sim_balance_settings.cfg`) 공유 | 설정 경로 전역 고정 | 낮음 (설정은 측정 결과에 영향 없음, 추정) |
| R-4 | 같은 HOME 의 실제 게임 실행과 시뮬레이션 동시 실행 | 실제 파일은 해시로 감시되지만 쓰기 중 충돌은 막지 않음 | 낮음 (실행 금지 권고) |
| R-5 | 검사 제외 하위 폴더 쓰기 | §3 | 낮음 (사용자 저장 아님, 추정) |

**제안 (수정 없음, 승인 후 적용)**: 실행마다 고유 접미사 (예: 프로세스 ID 또는 타임스탬프) 를 붙여 파일 이름을 나누고, 시작 정리는 자신의 접미사 파일만 지운다. 변경 범위: `run_balance.gd` 의 경로 생성과 `_clean_sim_files` 의 필터. 행동 모델과 무관. 적용 전 V6 재시험 필요.

## 5. 미검증 항목

| 항목 | 이유 |
|---|---|
| 강제 종료 시점별 (메타 쓰기 중, 저장 쓰기 중) 원본 무결성 | 원본 경로에 쓰지 않으므로 구조상 안전. 시점별 중단은 미실행 |
| 여러 캠페인 장시간 실행 중 쓰기 충돌 | 5캠페인 이상 미실행 (대규모 금지) |
| 동시 실행 충돌의 일반성 (R-2) | 1회 시험 |
| 하위 폴더 쓰기 (`logs/`) 의 영향 | 제외 정책 |
| 게임 UI 측 메인 메뉴 동작 (이어하기) | UI 미실행. 코드 근거만 |
| 실행 시간 | 측정 목적 아님 |

## 6. BAL-01-03 승인 준비 자료

### 6-1. 일반 페르소나 값 비교

| 키 | 현재 구현값 | 문서값 | 근거 (문서 위치) | 비고 |
|---|---|---|---|---|
| multi_per | 0.8 | 0.15.13 규칙 (÷1.2) → 0.667 / §7 표 0.6 | persona-rules §0.15.13, §7 | 현재값은 ÷1.2 미적용. multi_drag 는 적용됨 |
| find (선반 찾기) | 0.6 | §7 선반 80% (+숙련도, 최대 95%) / 0.15.13 ×1.2 → 0.6 | persona-rules §7, §0.15.13 | 두 근거가 충돌 |
| mistake | 0.042 | §0-7 3% / 0.15.13 ÷1.2 → 0.042 | persona-rules §0-7, §0.15.13 | 0.15.13 이 최신 |
| mistake_cost | 2.5 | §0-7 2.0 초 / §7 → 12절 (2.5) | persona-rules §0-7, §7 | §7 이 12절을 따르므로 2.5 가 근거 |
| confuse | 0.083 | §7 헷갈림 5% / 0.15.13 ÷1.2 → 0.083 | persona-rules §7, §0.15.13 | 0.15.13 이 최신 |
| confuse_cost | 4.5 | 12-1 (+4.5 초) | beginner-behavior-rules 12-1 | 일치 |
| prof (숙련도) | 초보와 같음 | §7 "초보와 같음" / §6 표는 다른 값 | persona-rules §6, §7 | 문서 내부 충돌 |
| 스킬 우선순위 | 중복 있는 목록, floor_skill 부터 | §0-6 (2026-12-12 v2): fail_limit 부터 | persona-rules §0-6 | 순서 충돌 |
| 증강 우선순위 | floor_add, quest_time_add, boss_time_add | §0-5: 게임오버 완화 → 요청 시간 → SP 보너스 → 나머지 | persona-rules §0-5 | SP 보너스 단계 없음 |

**대표 승인 기록**: 별도 승인 기록 파일은 찾지 못했다. 위 표의 근거는 문서 내 버전 기록 (0.15.13 등) 이다. 대표 승인 여부는 확인되지 않았다.

### 6-2. 환생별 실수 · 헷갈림 (0~10회)

감소 규칙 (현재 구현): 확률 = max(0, 기준값 − 0.05 × k), k = 이번 캠페인 환생 수. 실수와 헷갈림 모두 `prof.mistake_rate` 0.05 를 쓴다.

| 항목 | 기준 | 0회 | 1회 | 2회 | 3회 | 4회 | 5회 | 6회 | 7회 | 8회 | 9회 | 10회 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 초보 실수 | 5.0% | 5.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| 초보 헷갈림 | 10.0% | 10.0% | 5.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| 일반 실수 (현재) | 4.2% | 4.2% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| 일반 헷갈림 (현재) | 8.3% | 8.3% | 3.3% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| 일반 실수 (문서 0-7 3%) | 3.0% | 3.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| 일반 헷갈림 (문서 §7 5%) | 5.0% | 5.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |

요약: 초보 실수는 1회, 헷갈림은 2회 환생 뒤 0%. 일반 실수·헷갈림도 각각 1회, 2회 뒤 0%. 문서 §11 "실수 -5%p, 최소 0%" 가 실수만 적용인지 헷갈림까지 적용인지 확정해야 한다.

### 6-3. 증강 V2.2 42종 대응표

현재 시뮬레이터는 구형 12종만 쓰므로 42종 모두 시뮬레이터 호출 없음. 수정 범위는 V2.2 모드 전환 (`reset_run(true)`), 효과 훅 연결, 우선순위 ID 교체.



'시뮬레이터 호출'은 전부 **없음**이다 (구형 12종 경로만 사용). 게임 참조는 `scripts/*`·`autoload/*` 에서 ID 문자열을 찾은 결과다. 참조가 있어도 수치·조건 정확성은 검증하지 않았다.

| ID | 계열 | 등급 | 이름 | 설명 (데이터) | 게임 참조 (상위 3) | 시뮬레이터 | 상태 |
|---|---|---|---|---|---|---|---|
| M01 | 이동 | 노말 | 빈손의 자유 | 빈손일 때 이동 속도가 25% 빨라집니다. | growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M02 | 이동 | 노말 | 가벼운 발걸음 | 새 물건을 적재하면 2초간 20% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M03 | 이동 | 노말 | 도움닫기 | 2초 이상 계속 걸으면 줍기 범위가 50% 넓어집니다. | growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M04 | 이동 | 레어 | 바람의 주머니 | 움직이며 주우면 주변 물건도 2개 더 줍습니다. | growth/augment_v22_draw.gd, growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M05 | 이동 | 레어 | 황금 동선 | 직전과 다른 선반에 적재하면 4초간 40% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M06 | 이동 | 에픽 | 질풍가도 | 걸어온 길에 있는 물건도 한 번에 5개까지 더 줍습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| M07 | 이동 | 에픽 | 공간 도약 | 가방이 가득 차면 마지막 선반에 한 번 원격 적재할 수 있습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C01 | 보자기 | 노말 | 끼워 담기 | 같은 품목을 주변에서 1개 더 줍습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C02 | 보자기 | 노말 | 만차 출발 | 가방을 채우면 5초간 30% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C03 | 보자기 | 노말 | 마지막 한 짐 | 가방에 하나만 남으면 두 배 거리에서 적재할 수 있습니다. | growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C04 | 보자기 | 레어 | 묶음 배송 | 가방에 이미 든 품목은 두 배 거리에서 주울 수 있습니다. | A:economy_manager.gd, growth/augment_v22_draw.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C05 | 보자기 | 레어 | 일괄 하역 | 같은 물건을 한 선반에 최대 4개 더 넣습니다. | growth/augment_v22_draw.gd, growth/augment_v22_effects.gd, storage/storage_room.gd 외 1 | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C06 | 보자기 | 에픽 | 직송 계약 | 가방이 가득 차도 선반에 있는 품목은 바로 그 선반으로 보낼 수 있습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| C07 | 보자기 | 에픽 | 아공간 하역장 | 가방이 가득 찼을 때 적재하면 주변 선반에도 최대 8개를 나눠 넣습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O01 | 정리 | 노말 | 분류의 미학 | 같은 물건이 있는 선반에는 50% 더 멀리서 적재합니다. | growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O02 | 정리 | 노말 | 진열 완료 | 선반을 가득 채우면 다음 줍기에서 2개 더 줍습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O03 | 정리 | 노말 | 정리의 리듬 | 같은 선반에 연이어 적재하면 3초간 25% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O04 | 정리 | 레어 | 전용 보관함 | 한 품목만 2개 이상 둔 선반은 같은 물건을 두 배 거리에서 받습니다. | growth/augment_v22_draw.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O05 | 정리 | 레어 | 정리의 정석 | 한 품목만 둔 선반에서는 두 배 거리에서 꺼낼 수 있습니다. | growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O06 | 정리 | 에픽 | 완벽한 진열 | 한 품목만 3개 이상 둔 선반에는 같은 물건을 어디서든 넣을 수 있습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| O07 | 정리 | 에픽 | 연결된 선반 | 같은 품목을 둔 선반끼리 빈칸을 공유합니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D01 | 배달 | 노말 | 긴급 출동 | 요청이 오면 4초간 35% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D02 | 배달 | 노말 | 선배송 | 요청 물건을 미리 들고 있었다면 배달 후 다음 줍기에서 3개 더 줍습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D03 | 배달 | 노말 | 업무 복귀 | 배달 성공 후 5초간 줍기 범위가 60% 넓어집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D04 | 배달 | 레어 | 정시 배송 | 제한시간 절반 안에 배달하면 다음 적재에서 최대 4개 더 넣습니다. | A:economy_manager.gd, growth/augment_v22_draw.gd, growth/augment_v22_effects.gd 외 1 | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D05 | 배달 | 레어 | 배송 전용 통로 | 요청 물건을 들고 있는 동안 45% 빨라집니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D06 | 배달 | 에픽 | 아공간 택배망 | 일반 요청 물건을 선반에서 꺼내는 즉시 배달합니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| D07 | 배달 | 에픽 | 단골 용사 | 두 번 연속 배달에 성공하면 다음 줍기와 적재가 각각 6개씩 추가됩니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A01 | 마법 | 노말 | 마력 회수 | 새 물건 5개를 적재할 때마다 스킬 하나의 대기시간이 2초 줄어듭니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/debug_menu.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A02 | 마법 | 노말 | 잔류 마력 | 액티브 스킬을 쓰면 다음 줍기에서 3개 더 줍습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A03 | 마법 | 노말 | 마법 자석 | 새 물건 6개를 주우면 다음 줍기 범위가 3배가 됩니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A04 | 마법 | 레어 | 마력 순환 | 다른 액티브 스킬을 쓰면 직전 스킬의 남은 대기시간이 20% 줄어듭니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, storage/storage_room.gd 외 1 | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A05 | 마법 | 레어 | 마법진 각인 | 새 물건 8개를 적재하면 선반 주변 바닥 물건도 3개까지 정리합니다. | A:economy_manager.gd, growth/augment_v22_draw.gd, growth/augment_v22_effects.gd 외 1 | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A06 | 마법 | 에픽 | 마법 도서관 | 새 물건 10개를 적재하면 다음 수거에서 원하는 품목을 거리 제한 없이 줍습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| A07 | 마법 | 에픽 | 아공간 공명 | 배달에 성공하면 다음 적재에서 가방 속 물건 최대 6개가 알맞은 선반을 찾아갑니다. | A:economy_manager.gd, growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R01 | 위기 | 노말 | 비상 근무 | 바닥 물건이 한계의 70% 이상이면 25% 빨라집니다. | growth/augment_v22_effects.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R02 | 위기 | 노말 | 낙하물 회수 | 쓰러져 떨어진 물건을 주우면 같은 사고 물건도 3개 더 줍습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R03 | 위기 | 노말 | 구조 신호 | 요청 시간이 25% 이하로 남으면 요청 물건을 두 배 거리에서 꺼냅니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R04 | 위기 | 레어 | 긴급 복구 | 쓰러진 물건을 적재하면 같은 사고 물건도 최대 3개 더 넣습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R05 | 위기 | 레어 | 비상 정리반 | 바닥 물건이 한계의 70% 이상이면 적재할 때 3개 더 넣습니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R06 | 위기 | 에픽 | 최후의 야근 | 바닥이 넘치면 한 판에 한 번, 8초의 마지막 정리 기회를 얻습니다. | A:economy_manager.gd, growth/augment_v22_effects.gd, ui/augment_offer_card.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |
| R07 | 위기 | 에픽 | 재난 복구 매뉴얼 | 쓰러진 물건을 직접 주우면 원래 선반으로 돌아갑니다. | growth/augment_v22_effects.gd, storage/storage_room.gd | 없음 (구형 12종 경로만 사용) | 참조 확인 · 수치 미검증 |


### 6-4. 영구 스킬 대응표와 누락 효과



| ID | 이름 | 종류 | 선행 | 레벨 | 총 SP | 게임 소비처 | 시뮬레이터 반영 |
|---|---|---|---|---|---|---|---|
| sp_gain | 획득 SP 증가 | passive | — | 3 | 13 | bank 정산 (MetaService 내부) | 간접 반영 |
| speed | 이동 속도 | passive | sp_gain | 3 | 24 | move_bonus / speed_bonus | 반영 (balance_sim.gd:499) |
| dash | 대시 (Shift) | active | speed | 2 | 24 | player_controller.gd (대시) | 미반영 (문서 명시) |
| pickup_skill | 줍기 범위 | passive | speed | 4 | 40 | pickup_bonus (storage_service, V2.2) | 미반영 (문서 명시) |
| find_same | 같은 아이템 찾기 (1) | active | pickup_skill | 3 | 32 | storage_room.gd (쿨타임) | 미반영 (문서 명시) |
| quest_mark | 요청 물건 표시 | passive | find_same | 1 | 16 | dungeon_ui.gd (표시) | 미반영 (표시 전용, 문서 명시) |
| light_step | 경쾌한 발걸음 | passive | dash | 2 | 30 | light_step_seconds · move_bonus(dash_recent) | 미반영: ctx 에 dash_recent 를 넘기지 않음 (문서 미기재) |
| swift_delivery | 신속한 배달 | passive | light_step | 3 | 36 | move_bonus(quest) | 반영 (quest ctx) |
| fail_limit | 쓰러짐 피해 감소 | passive | sp_gain | 3 | 72 | collapse_drop_ratio (dungeon_ui) | 반영 (balance_sim.gd:274) |
| time_bonus | 요청 제한시간 증가 | passive | fail_limit | 3 | 36 | quest_time_bonus (dungeon_flow) | 자동 반영 (게임 코드 호출) |
| floor_skill | 게임오버 완화 | passive | fail_limit | 3 | 60 | floor_limit_bonus (dungeon_manager) | 자동 반영 (게임 코드 호출) |
| sleep_time | 수면 시간 증가 | passive | floor_skill | 3 | 48 | dungeon_flow.start_sleep | 자동 반영 (게임 코드 호출) |
| boss_time | 보스 요청 시간 증가 | passive | time_bonus | 5 | 60 | boss_time_bonus (dungeon_flow) | 자동 반영 (게임 코드 호출) |
| guard | 기적의 보호막 | passive | sleep_time | 1 | 30 | dungeon_manager.try_guard | 반영 (balance_sim.gd:303) |
| time_stop | 시간 정지 | active | boss_time | 3 | 80 | use_time_stop · has_time_stop | 반영 (balance_sim.gd:313) |
| bag_skill | 가방 확장 | passive | sp_gain | 3 | 48 | item_manager.gd (capacity) | 자동 반영 (추정: capacity() 경유) |
| shelf_skill | 선반 추가 | passive | bag_skill | 2 | 36 | add_shelf 레벨 | 반영 (balance_sim.gd:152) |
| slot_skill | 선반 칸 추가 | passive | shelf_skill | 3 | 48 | add_slot 레벨 | 반영 (balance_sim.gd:391) |
| sort_master | 정리의 달인 | passive | bag_skill | 3 | 36 | move_bonus(sort_fast) | 미반영: ctx 에 sort_fast 를 넘기지 않음 |
| auto_sort | 자동 정리 | active | sort_master | 1 | 12 | has_auto_sort · bag_to_shelves | 반영 (balance_sim.gd:641) |
| auto_sort_cd | 자동 정리 쿨타임 | passive | auto_sort | 3 | 36 | auto_sort_cooldown | 반영 (balance_sim.gd:656) |
| temp_store | 임시 보관함 | passive | slot_skill | 3 | 72 | dungeon_manager.try_temp_store | 미반영: 시뮬레이터가 호출하지 않음 |
| auto_pick | 자동 줍기 | active | sp_gain | 1 | 12 | has_auto_pick | 반영 (balance_sim.gd:620) |
| auto_pick_count | 자동 줍기 개수 | passive | auto_pick | 3 | 60 | auto_pick_count | 반영 (balance_sim.gd:621) |
| auto_pick_cd | 자동 줍기 쿨타임 | passive | auto_pick | 4 | 48 | auto_pick_cooldown | 반영 (balance_sim.gd:673) |
| sell_auto | 판매 자동화 | passive | sp_gain | 3 | 60 | sell_auto_count (dungeon_ui) | 반영 (balance_sim.gd:436) |
| reroll_free | 리롤 무료 | passive | sp_gain | 3 | 48 | free_rerolls (reset_run) | 부분: 리롤 자체가 숙련만 사용 (초보·일반 0) |

구매 가능 여부는 `MetaService.upgrade`·`can_upgrade`·`requirement_met` 로 시뮬레이터가 그대로 쓴다 (선행 1레벨 이상, 포인트 확인). 구매 순서는 `personas.json` 의 `skills` 목록과 나머지 무작위 순서다.


**누락 효과 목록 (구매 가능하지만 시뮬레이터에 효과 없음)**

| 스킬 | 실제 게임 호출 경로 | 시뮬레이터 누락 이유 | 수정 범위 |
|---|---|---|---|
| temp_store (임시 보관함) | `autoload/dungeon_manager.gd` `try_temp_store` (358~373행) | 시뮬레이터가 호출하지 않음 | 임시 보관 판정을 판 정리 흐름에 연결 |
| sort_master (정리의 달인) | `meta_service.gd` `move_bonus` 의 `sort_fast` (직접 적재 3개/5초) | ctx 에 `sort_fast` 를 넘기지 않음 | 직접 적재 횟수 추적 후 ctx 전달 |
| light_step (경쾌한 발걸음) | `player_controller.gd` 의 `light_step_seconds`, `move_bonus` (`dash_recent`) | 대시를 모델링하지 않아 ctx 가 항상 거짓 | 대시 모델 추가 또는 구매 제외 명시 |
| dash (대시) | `player_controller.gd` | 문서상 '반영 안 함' | 명시 유지 |
| pickup_skill (줍기 범위) | `pickup_bonus` (storage_service, V2.2) | 문서상 '반영 안 함' | 명시 유지 |
| find_same (같은 아이템 찾기) | `storage_room.gd` | 문서상 '반영 안 함' | 명시 유지 |
| quest_mark (요청 물건 표시) | `dungeon_ui.gd` | 표시 전용, 문서상 '반영 안 함' | 명시 유지 |
| reroll_free (리롤 무료) | `free_rerolls` (`reset_run`) | 리롤 자체는 숙련만 사용 | 초보·일반에 무의미함을 명시 |

### 6-5. 엔딩 실제 조건과 측정 연결 설계



| ID | 이름 | 종류 | 조건 (데이터 `endings.json` · 판정 `ending_rules.gd`) | 획득 방식 | 시뮬레이터 측정 | 측정 가능성 |
|---|---|---|---|---|---|---|
| G00 | 살려줘냥! | 게임오버 | 정상 게임오버 (바닥 한도 초과) | 자동 (outcome=gameover) | 미평가 (판정 미호출) | 측정 가능 · 조건 단순 |
| N00 | 퇴사합니다! | 일반 | 최초 정상 D10 클리어 | 자동 (첫 클리어) | `cleared` 로 근사 (판정 아님) | 측정 가능 (판정 연결 후) |
| H01 | 아공간 상회 | 히든 | 판매 ÷ 입고 ≥ 60% (정수 비교, 입고 0이면 불판정) | 판정 후보 (N00 보유 후 판에서) | 미평가 | 측정 가능 · run_stats intake·sold 는 game 쪽에서 나옴 |
| H02 | 최고의 파트너 | 히든 | 긴급 요청 성공+실패 ≥ 20, 성공률 ≥ 95% | 판정 후보 | 미평가 | 측정 가능 · 초보 성공률 64% 라 도달 희박 |
| H03 | 완벽한 관리인 | 히든 | 완벽 정리 던전 ≥ 6 (던전당 최대 1, 불완전 판 제외) | 판정 후보 | 미평가 | 측정 가능 · record_perfect 는 게임 쪽 자동 |
| H04 | 이제 저 필요 없죠? | 히든 | 최초 자동 적재 ÷ 입고 ≥ 20% | 판정 후보 | 미평가 · record_store 호출 경로 미검증 | **미검증 (F-08 과 같은 축)** |
| H05 | 아공간의 비밀 | 히든 | 아공간 조각 5종 누적 (영구) | 누적 (판정 후 영구) | 미평가 | 측정 가능 · 조각 5개 조건 |
| T00 | 우리들의 다음 모험 | 진엔딩 | H01~H05 전부 보유 후 **새 판** D10 정상 클리어 (동일 판 불가). ENTRY_ENABLED=true | 진엔딩 절차 (INTRO→REQUEST→CONFIRMED→POST) | 미구현 (절차 미호출) | 측정 가능하나 절차·정산 포함 여부를 범위로 결정 필요 (대표 승인) |
| F01 | 기억의 조각 | 조각 | D2 완벽 정리 달성 | 판정 후보 (N00 보유 판만) | 미평가 (checkpoint 자동) | 측정 가능 |
| F02 | 신뢰의 조각 | 조각 | D4 종료까지 긴급 요청 성공 ≥2, 실패 ≤2 | 체크포인트 D4 | 미평가 | 측정 가능 |
| F03 | 열정의 조각 | 조각 | D6 종료까지 주문서 ≥3 사용 | 체크포인트 D6 | 미평가 (scroll 은 sim stat) | 측정 가능 |
| F04 | 비밀의 조각 | 조각 | D8 증강 선택 완료까지 서로 다른 계열 ≥4 (V2.2 계열) | 체크포인트 D8 | 구형 증강 경로에서 계열 없음 → **측정 불가 (F-08)** | V2.2 모드 전환 후 측정 가능 |
| F05 | 자유의 조각 | 조각 | D10 최종 입고 직전 바닥+가방+임시 보관 합계 ≤10 | 최종 꼬리 기록 (자동) | 미평가 | 측정 가능 |

추가 사실: 엔딩 자격은 판 시작 시 보유로 고정된다 (`EconomyManager.true_eligible`). 영구 기록은 정산 확정 때만 바뀐다. `ending.incomplete` 인 옛 저장은 조각 · 히든 판정을 하지 않는다. 조각 판정은 N00 을 가진 상태에서 시작한 판만 한다 (`ending_rules.gd:` 조각 블록).


**측정 연결 설계 (구현 안 함, 승인 후)**

| 단계 | 내용 |
|---|---|
| 1 | 판 끝마다 `EndingRules.evaluate` 를 호출하는 함수를 시뮬레이터에 추가 (입력: outcome, run_stats, ending, owned, fragments). 화면 호출과 같은 입력 구성 |
| 2 | 판 시작 때 보유 목록을 `MetaService.codex_endings`, `ending_fragments` 에서 읽고, 판 끝에 결과를 `bank` 의 `grants` 로 반영 (정산 흐름 포함 여부는 범위 결정 필요) |
| 3 | `EndingStats` 의 `record_store` 호출 경로 (H04) 를 시뮬레이터 적재 흐름에 연결 후 확인 |
| 4 | F04 (계열 4종) 는 V2.2 모드 전환 뒤에만 측정 가능 |
| 5 | 기록: 엔딩별 최초 획득 판 번호, 모델 시간, 달성 여부 (달성 안 하면 미완료) |

## 7. 잔여 위험 요약

| 위험 | 수준 | 대응 |
|---|---|---|
| 같은 페르소나 동시 실행 충돌 (R-2) | 중간 | 실행마다 고유 접미사 (승인 후) |
| 강제 종료 잔여 | 낮음 | 다음 실행 자동 정리 확인됨 |
| 행동 모델 미승인 상태에서 결과 해석 | 높음 | BAL-01-03 승인 전 결과를 승인값으로 쓰지 않음 |
| 측정 결과가 게임과 다름 (V2.2 미전환, 엔딩 미연결) | 높음 | BAL-01-03 에서 처리 |

## 8. 결론

- 저장 격리는 실제 파일 보호 측면에서 검증 통과 (V1 ~ V5, V7).
- 동시 실행 (R-2) 은 한 번의 시험에서 결과가 같았을 뿐이므로 보장으로 보지 않는다. 고유 접미사 적용을 권고한다.
- BAL-01-03 승인 항목은 6장에 정리했다. 승인 전 행동 모델 수치는 바꾸지 않았다.
