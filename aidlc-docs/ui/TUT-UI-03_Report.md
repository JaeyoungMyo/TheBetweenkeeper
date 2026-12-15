# TUT-UI-03 튜토리얼 UI 적용 보고

## 1. 기준
- 브랜치: `claude/tutorial-v2`, 기준 HEAD `6c022d6` (origin 과 일치)
- master 병합 없음, PR 없음, 버전 변경 없음, force push 없음

## 2. 바뀐 파일
| 파일 | 변경 |
|---|---|
| `scripts/storage/tutorial_storage.gd` | 안내 패널 · 꼬리 · 목표 배너 · 안내 캐릭터 배치 (튜토리얼 전용) |
| `scripts/ui_dungeon/dungeon_ui.gd` | `apply_tutorial_skin()` 추가 (튜토리얼에서만 호출, 의뢰 패널 스킨) |
| `art/ui/tutorial/dialogue_panel.png` (+ `.import`) | 승인 ZIP 원본 그대로 (sha256 30fbe7d3…) |
| `art/ui/tutorial/dialogue_tail.png` (+ `.import`) | 승인 ZIP 원본 그대로 (sha256 c097e757…) |
| `art/ui/tutorial/goal_plate.png` (+ `.import`) | 승인 ZIP 원본 그대로 (sha256 34cc4e49…) |
| `art/ui/tutorial/request_panel.png` (+ `.import`) | 승인 ZIP 원본 그대로 (sha256 4e9a7939…) |

## 3. 적용 좌표 · 리소스
| 대상 | 적용 값 | 리소스 |
|---|---|---|
| 안내 패널 | 위치 (28, 86), 최소 폭 318, 내용 여백 좌우 18 / 상하 12 | dialogue_panel (9-slice, margin 16) |
| 안내 꼬리 | 절대 위치 (132, 251), 50×22 | dialogue_tail |
| 안내 본문 | 폭 282, 글자 19px, 줄간격 11 | — |
| 안내 캐릭터 | 기준 위치 (40, 282), 크기 250×339 | 기존 캐릭터 |
| 목표 배너 | 위치 (435, 8), 410×50, 글자 23px 중앙 | goal_plate (9-slice, margin 16) |
| 의뢰 패널 (튜토리얼만) | 위치 (1008, 76), 최소 254×142, 글자 20px | request_panel (margin 16) |

## 4. 검증 (코드 · 회귀)
| 항목 | 결과 |
|---|---|
| import 1차 | exit 0 |
| import 2차 | exit 0, SCRIPT ERROR 0 |
| 전체 회귀 (격리 HOME) | tests=630, failed=0, exit 0 |
| 로그 ERROR / SCRIPT ERROR | 0 / 0 |

## 5. R02 대비 차이
- 목표 문구는 23px 한 줄만 사용 (별도 15px 라벨 없음)
- 수량 22px · 타이머 24px 는 별도 설정하지 않음 (해당 텍스트 생성 위치가 다름)
- 긴 안내 문구는 패널 높이가 168 을 넘을 수 있음
- 캐릭터 영역은 250×339 로 맞춤
- 의뢰 패널 스킨은 튜토리얼 씬에서만 적용 (일반 플레이 HUD 변경 없음)

## 6. 해결되지 않은 것
- 목표 문구 60자 이상이면 410px 배너에서 잘릴 수 있음 (clip_text)
- 가운데 정렬 페이지는 기존 동작 유지
- 실제 화면 시각 검수는 TUT-UI-04 에서 진행 (이번 작업에서 캡처하지 않음)

## 7. 커밋
- 커밋 SHA: 커밋 후 기록 (아래 표 참조)
