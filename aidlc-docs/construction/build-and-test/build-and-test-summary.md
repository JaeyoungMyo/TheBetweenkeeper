# Build and Test 요약 (v1.3)

**대상**: U1 창고 · 조작, U2 성장 · 경제 · 도감, U3 던전 · 요청, U4 마을 · 판매, U5 저장 · 설정
**기준**: `requirements.md` (v1.3), `code-generation-plan.md`

## 1. 빌드 안내

- 엔진: Godot 4.7 (헤드리스 실행으로 검증)
- 빌드: `GODOT --headless --path . --import` (클래스 캐시 갱신)
- 전체 테스트: `timeout 900 $GODOT --headless --path . -s res://tests/run_tests.gd`
- 성공 기준: 마지막 줄 `PBT seed=20261124 tests=N failed=0`, `SCRIPT ERROR` 없음

## 2. 자동 테스트 결과

### 2026-12-01 (추적 점검 보완 후)

| 항목 | 결과 |
| --- | --- |
| 전체 테스트 | 172개, failed=0 (2026-12-02 FR-31 판 종료 구현 후) |
| 실행 로그 | `logs/test-run-2026-12-01.log` |
| 추가 | `test_story_gaps.gd` (AC 20개 · NFR-03 · NFR-04), `test_mouse_allowed_only_when_menu_open`, `test_closed_delivery_zone_refuses_and_drops_outside` |
| 삭제 | `test_third_failure_is_game_over` (v1.3 과 모순) |
| NFR-03 코드 검사 | EconomyManager 밖 run_sp 직접 대입 0건 (테스트로 검사) |
| NFR-07 | 자동 부분 통과. 전체 루프 수동 확인은 보류 (TEST.md B-2 미체크, 사용자 수동 테스트 대기) |

### 2026-11-30

| 항목 | 결과 |
| --- | --- |
| 전체 테스트 | 143개, failed=0 |
| SCRIPT ERROR | 0 |
| 실행 시드 | 20261124 |

### unit 별 테스트 (주요 파일)

| unit | 테스트 파일 | 확인 내용 |
| --- | --- | --- |
| U1 | `test_carry_capacity.gd`, `test_storage_flow.gd`, `test_multi_take.gd`, `test_behavior_input.gd` | 기본 1, 최대 15, 칸 적재, 여러 개 꺼내기, 무게 거부 |
| U2 | `test_economy.gd`, `test_meta.gd`, `test_codex.gd`, `test_augment_rarity.gd` | 증강 가격, 상한, 등급, 스킬, 적립, 도감 기록 |
| U3 | `test_quest_fit.gd`, `test_junk_policy.gd`, `test_quest_rules.gd`, `test_game_over_flow.gd` | 요청 시작 판정 (경계, 단조성), 구성 (물약 1, 잡템 제외, 수량 초과 없음), 대기, 흩뿌림, 게임오버 |
| U4 | `test_village_rules.gd`, `test_village_flow.gd` | 던전별 최소치, 판매 SP, 안내 문구 |
| U5 | `test_save_flow.gd`, `test_save_codec.gd`, `test_save_properties.gd`, `test_continue_flow.gd` | 저장 왕복, 형식 검사, 이어하기 |

## 3. 속성 기반 테스트 (NFR-05)

| 대상 | 확인 |
| --- | --- |
| 요청 구성 | 수량 초과 없음, 물약 1개 포함, 잡템 없음, 개체 중복 사용 없음 |
| 요청 시작 판정 | 경계 (같을 때 시작), 남은 전투가 줄수록 시작 가능성이 줄지 않음 |
| 운반 개수 | 증강과 스킬을 합쳐도 15를 넘지 않음 |
| 저장 왕복 | 아이템 수와 상태가 동일하게 복원 |
| 판 적립 | 같은 판은 한 번만 적립 |

## 4. 수동 점검 (자동 테스트로 보장하지 않음)

TEST.md 의 항목 중 다음은 실제 플레이로 확인한다.

- 키보드 입력 (방향키, X, Z, E, Space, 1~6, Shift, Q, B, R, P)
- 긴급 요청이 던전 끝 무렵에 나오지 않는지
- 흩뿌림 연출과 마을 판매 화면 문구
- 마을 종료 후 저장과 이어하기 (다음 던전 시작)
- 도감 화면 (탭, 스크롤, 획득 수)
- 조작 안내 표 (스크롤)

## 5. 알려진 한계 · 제외

- 웹 빌드, 브라우저 저장, 저장 파일 내보내기 · 불러오기: 이번 범위 제외 (RQ3 A)
- 커버리지 측정: 도구 없음. 기존 보류 (coverage-hold.md)
- 성능 (FPS) 측정: 이번 변경은 성능에 영향이 없다고 보고 제외 (Performance Validation SKIP)
- 판매 퀘스트, 구매품 입력공간: 향후 (RQ4 A)
- 엔딩, 대량 구매 입고, 전용 시설: 미정 (RQ8 A)

## 6. 결론

- 자동 테스트 143개 전부 통과
- 실행 오류 없음
- 남은 확인은 수동 점검 항목 (4절)으로 넘긴다
