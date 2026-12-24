# UX-GATE-RANGE-FIX-01 결과 보고서

## 1. 착수 · 최종 정보
| 항목 | 값 |
|---|---|
| 착수 기준 | origin/master `876a1ff` (착수 중 `2cd5182` → `876a1ff` 로 갱신, 버전 `0.44.3`) |
| 작업 브랜치 | `claude/happy-pasteur-oqzu4h` |
| 구현 commit | `575dac7` |
| 최종 버전 | `0.44.4` (patch) |

## 2. 변경 파일 및 구현
| 파일 | 내용 |
|---|---|
| `scripts/storage/storage_room.gd` | `KEEPER_TEXT["shelf_far"]` 추가. `_inventory_drop` 선반 분기에서 보관 실패 원인이 거리뿐인 경우 (칸에 자리 있음 + `_store_ok` 거짓) 기록 후 한 번 표시. `keeper_say_in_window()` 추가 |
| `tests/integration/test_augment_v22_remaining.gd` | V01 · V02 · V03 테스트 3건 추가 |
| `.docs/design/아공간_관리인_최종_게임_기획서_Godot_개발명세서.md` | 3.3 선반 절에 거리 · 창 유지 · 금색 외곽선 · 거리 부족 안내 사양 명문화. 변경 기록 0.44.4 |
| `project.godot`, `TEST.md` | 버전 0.44.4 (bump_version.py) |

## 3. 말풍선 발생 조건과 반복 방지
- 발생: 선반 창 열림 + 보관 시도 + 대상 칸에 자리 있음 + 현재 보관 거리 판정 실패. 칸 가득, 빈 손, 꺼내기, 정상 보관, 창 열기 · 금색 외곽선만으로는 표시하지 않음.
- 문구: "선반에 조금 더 가까이 가야겠어!"
- 반복 방지: 기존 `KeeperBubble.say()` 의 "같은 문구가 떠 있으면 다시 띄우지 않음" 규칙을 그대로 사용. 지속시간은 기존 `_age` 기반 자동 소멸을 따름.
- 예외 1건: 기존 `keeper_say()` 는 창이 열려 있으면 출력을 막는다. 이 문구만 `keeper_say_in_window()` 로 우회했다. 다른 문구의 정책은 바꾸지 않았다.
- 보관 거리 계산은 새로 만들지 않고 기존 `_store_ok()` 결과를 그대로 사용.

## 4. 기획서 명문화
기획서 3.3 에 기본 48px, 경계 포함, 창 열기 조건, 창 유지 한도 (P06-R01) 저장 · 판정 방식, 창 유지 중 보관 거리 별도 판정, 금색 외곽선의 의미 (보장 아님), 거리 부족 안내 조건을 적었다. C03 은 "48px 초과 ~ 96px 이내" 로 정정 반영. B2 발생 조건은 "현재 보관 가능 거리 초과" 로 명시.

## 5. 검증 결과
| 검증 | 범위 | 결과 |
|---|---|---|
| V01 | 창 유지 중 거리 부족 실패 시 말풍선 | PASS (테스트 `test_ux_gate_far_store_failure_says_the_keeper_line_while_window_stays_open`) |
| V02 | 유효 거리 정상 보관 시 새 말풍선 없음 | PASS (`test_ux_gate_valid_distance_stores_without_a_new_keeper_line`) |
| V03 | 칸 가득 실패 시 거리 문구 없음 | PASS (`test_ux_gate_other_failures_and_repeats_show_no_distance_line`) |
| 연속 입력 반복 | 같은 문구 중복 표시 방지 | 코드 확인 (`KeeperBubble.say` 중복 규칙). 연속 입력 전용 테스트는 추가하지 않음 |
| 회귀 `test_augment_v22_remaining` | 선반 거리 · 창 유지 · M07 · O06 | PASS (tests=30, failed=0) |
| 회귀 `test_gameplay_step05` | 선반 거리 합산 · 보관 실패 | PASS (tests=34, failed=0) |
| 회귀 `keeper` | 말풍선 | PASS (tests=17, failed=0) |
| 회귀 `storage` | 창고 | PASS (tests=10, failed=0) |

## 6. 실행하지 못한 검증과 사유
| 항목 | 결과 | 사유 |
|---|---|---|
| 실기 말풍선 가독성 · 위치 · 반복 (1920×1080 창 / 전체화면) | NOT RUN | 헤드리스 환경, 화면 확인 불가 |
| 실제 화면 캡처 | NOT RUN | 위와 같음 |
| BALANCE-POLICY-01-PC-QA-01 G-1/G-2 중복 대조 | 미완료 | 해당 문서를 저장소에서 찾지 못함 |
| 전체 회귀 · 커버리지 · Mutation · 역순 검증 | 제외 | 지시서 6절 |

나은의 실기 검수 재현 절차:
1. 증강 C03 획득 후 선반 앞 96px 거리에서 E 로 창 열기.
2. 보자기에 물건 1개를 넣어 두고 그 위치에서 보관 (창 유지).
3. 보자기에 물건 1개를 추가로 든 뒤 (C03 소멸) 같은 거리에서 선반 칸으로 끌어 놓기.
4. 기대: 창은 열린 채, 뚱냥이 말풍선 "선반에 조금 더 가까이 가야겠어!" 표시. 끌어 놓기를 반복해도 깜빡이지 않음.

## 7. 실제 화면 캡처
미제출 (헤드리스 환경).

## 8. 기존 승인 사양 유지 여부
| 항목 | 유지 |
|---|---|
| 기본 거리 48px · 거리 배율 · 합연산 | 유지 (코드 미변경) |
| 창 유지 한도 저장 방식 | 유지 (B3 미적용) |
| M07 · O06 원격 조작 | 유지 |
| OBS-LAST-SHELF 우선순위 | 유지 |
| 금색 · 초록색 외곽선 조건 | 유지 (코드 미변경) |
| 꺼내기 동작 · 피드백 | 유지 |
| 금색 외곽선 활성화 안내 (B1) · 창 유지 재계산 (B3) | 미적용 |
| 튜토리얼 | 미변경 |

## 9. commit · push · merge
- commit: 있음 (`575dac7`, 작업 브랜치)
- push: 있음 (`origin/claude/happy-pasteur-oqzu4h`)
- master 병합: 없음. 결과 검토 및 별도 병합 승인 후 진행.
- 이 보고서 파일은 아직 commit 하지 않음 (작업 트리에만 존재).
- 커밋 메시지에는 모델 식별자를 넣지 않았다 (시스템 규칙). Claude-Session 줄만 넣었다.

## 10. 나은 · 지누 검토 요청
- 나은: 3절 재현 절차로 실기 가독성 · 반복 확인 및 독립 UX 판단
- 지누: `keeper_say_in_window` 우회 범위 (창 열림 중 말풍선 허용) 검토
