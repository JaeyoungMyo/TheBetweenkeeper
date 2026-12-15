# PRO-QA-01 프롤로그 실제 화면 캡처 (증거)

발신: 개발 담당 (Claude) · 대상: 중앙 총괄 후속 시각 검수

## 1. 기준 · 실행 환경

| 항목 | 값 |
|---|---|
| 저장소 | JaeyoungMyo/TheBetweenkeeper |
| 기준 브랜치 · 전체 SHA | `claude/tutorial-v2` @ `80d4498bfe396e5ee909d862557ecbdbf6f0a147` |
| 검수 브랜치 | `claude/prologue-visual-review` (신규, 80d4498 에서 생성). 기존 `claude/prologue-v1`, `claude/prologue-gallery-v1` 은 건드리지 않음 |
| 격리 | 별도 worktree (`git worktree`), 실행마다 새 HOME (사용자 데이터와 분리) |
| 엔진 | Godot 4.7.2.stable.official.ed1daf0bf |
| OS · 커널 | Linux 6.18.44-fc-v1782 |
| 렌더러 · 화면 | Xvfb 가상 X 서버, `--rendering-driver opengl3` (소프트웨어 렌더링), 오디오는 dummy 드라이버 |
| 창 해상도 | **1536×864** (project.godot 의 `window_width_override=1536`, `window_height_override=864`). 요구 기본 1280×720 과 **다름**. 임의 리사이즈하지 않음 |
| 캡처 방식 | 게임 내부 뷰포트 텍스처를 `RenderingServer.frame_post_draw` 시점에 PNG 저장. 창 전체 (1536×864) |

## 2. 실행 명령

```
# 1) 검수 worktree (저장소 밖 경로)
git worktree add -b claude/prologue-visual-review <wt> 80d4498
# 2) 임포트 2회 (1차 기존 class-cache 오류 23, 2차 0)
godot --headless --path <wt> --import
# 3) 정상 경로 (새 HOME)
HOME=<fresh> xvfb-run -a -s "-screen 0 1536x864x24" godot --path <wt> --rendering-driver opengl3 -s tools/capture_driver.gd -- normal qa/screenshots/prologue/normal
# 4) 스킵 경로 (새 HOME)
HOME=<fresh> xvfb-run -a -s "-screen 0 1536x864x24" godot --path <wt> --rendering-driver opengl3 -s tools/capture_driver.gd -- skip qa/screenshots/prologue/skip
```

드라이버: `tools/capture_driver.gd` (증거 도구, 게임 코드 아님).

## 3. 정상 / 디버그 구분

| 구분 | 설명 |
|---|---|
| 정상 경로 | 메인 메뉴 (`res://scenes/main_menu.tscn`) → 새 게임 `_new_game()` (메뉴 버튼과 같은 함수) → `prologue_host` → 완료 → 튜토리얼. 시간 조작 없음, 입력 없음 |
| 스킵 경로 | 위와 같고, 경과 3.0초에 ESC 를 보낸 뒤 3.05초에 ESC 를 한 번 더 보냄 (연속 입력) |
| 디버그 강제 진입 | **사용 안 함** (DebugPlay · 디버그 메뉴 · 시간 조작 없음) |
| 시간 | 벽시계 시간 (경과 시간은 프롤로그 플레이어의 `elapsed()` 로 기록) |

주의: 정상 경로 실행의 메뉴 진입은 버튼 클릭이 아니라 같은 함수 호출이다. 버튼 클릭 자체는 검증하지 않았다 (NOT_TESTED).

## 4. 오류 · 경고 로그

| 로그 | 판정 |
|---|---|
| `ALSA lib ...`, `audio drivers failed, dummy driver` | 환경 (사운드 카드 없음). 음향 검증 아님 |
| `Can't create shader cache folder: user://` | 환경 (캐시 쓰기 실패). 렌더 영향 없음 |
| `ERR_CANT_OPEN` (drivers/alsa) | 환경 (오디오) |
| `SCRIPT ERROR` | **0건** (정상 · 스킵 실행 모두) |
| 임포트 1차 class-cache 오류 23 | 기존 현상 (2차에서 0) |

## 5. 캡처 매트릭스 대조 (실제 타임라인 `data/prologue/timeline.json` 9개 구간)

| 구간 (초) | 컷 | 캡처 | 고유 UI · 상태 |
|---|---|---|---|
| 0–4 | cut_01 | normal 000–005, transitions (fade 0.1 · 0.3 · 0.5) | 자막 "언젠가 나도 모험가가 되고 싶었다." (즉시 표시, 타이핑 없음) |
| 4–10 | cut_02 | normal 006–008 | 게시판 본문 · 주석, 자막 없음 |
| 10–14 | cut_03 | normal 009–011 | 자막 "드디어 나도 용사의 동료가 되었다!", 도장 장면 |
| 14–18 | cut_04 | normal 012–017, transitions (flash 14.1 · 14.2 · 14.3) | 흰 플래시, BGM stop (14s) |
| 18–20 | cut_05a | normal 018–023, transitions (shake 18.1 · 18.3 · 18.5) | 쏟아짐, 흔들림, drop SFX (18s) |
| 20–23 | cut_05b | normal 024–026 | 자막 없음 |
| 23–26.2 | cut_06 | normal 027–032, transitions (contract 23.2 · 23.4 · 26.0 · 26.4) | 계약서 2줄 (제3조. 담당 업무 / 아공간 관리인) |
| 26.2–27.1 | black | normal 033, 035, 036 | "…냥?" |
| 27.1–28 | logo | normal 037–041, transitions (logo hold 27.4 · 27.6) | 로고 (logo_ko) |
| 튜토리얼 진입 | — | normal 042 | 튜토리얼 씬 첫 화면, 하단 '튜토리얼 건너뛰기' 버튼 (튜토리얼 UI) |
| 스킵 | — | skip 000–002 | 스킵 전 · 직전 · ESC 후 튜토리얼 진입 |

**누락 · 미확보 항목**

| 항목 | 상태 | 사유 |
|---|---|---|
| 타이핑 중 입력, 타이핑 완료 상태 | **N/A** | 코드에 타이핑 효과 없음 (자막이 즉시 전체 표시) |
| 프롤로그 버튼 · 스킵 확인 UI | **N/A** | 프롤로그에 버튼 · 확인 창 없음. ESC · Enter · keypad Enter 가 즉시 스킵 |
| Enter · KP_Enter 스킵 | NOT_TESTED | 이번 실행은 ESC 만 보냄 |
| 스킵 중 경과 0.3초 유예 입력 무시 | NOT_TESTED | 유예 구간 입력 미실행 |
| 창 포커스 잃음 · 일시정지 | NOT_TESTED | 미실행 |
| 정상 재생 영상 (동영상) | 누락 | 필수 아님. 시간 추정 대신 PNG 로 대체 |
| 음향 | **NOT_TESTED** | dummy 오디오 드라이버. 화면만으로 검증하지 않음 |
| 컷 간 페이드 세부 (cut_01 0.6s 페이드인 전 구간) | 부분 | 0.1 · 0.3 · 0.5 · 0.6 근처 캡처 (0.6 은 cut_01 mid 로 대체) |
| 튜토리얼 진입 후 자막 · 1초 전환 | 부분 | 진입 0.3 · 1.2초 캡처 1장 |

## 6. 원화 · 해상도 관찰

| 항목 | 관찰 |
|---|---|
| 원화 해상도 | cut_01 1672×941, cut_02 1672×941, cut_03 1672×941, cut_04 1671×941, cut_05a 1671×941, cut_05b 1670×941, cut_06 1670×941. 비율은 약 16:9 (1.777), 원화 간 1–2px 차이 있음 |
| 창 대비 | 1536×864 창에 keep-aspect 로 맞춤. 원화 비율 유지 확인 (원본 확인 프레임) |
| logo_ko | 592×198 RGBA |

## 7. 원본 확인 (직접 열어 본 프레임)

004 (cut_01 자막), 007 (cut_02 게시판), 010 (cut_03 도장 자막), 031 (cut_06 계약서), 042 (튜토리얼 진입). 나머지는 contact_sheet.png 기준 썸네일 확인이며 세부 글자 · 겹침은 NOT_TESTED 로 남긴다.

## 8. 파일

| 경로 | 설명 |
|---|---|
| `normal/` | 정상 경로 PNG 43장 (시간순 000–042) |
| `skip/` | 스킵 경로 PNG 3장 |
| `transitions/` | 전환 PNG 38장 (normal · skip 에서 복사, fade · flash · shake · contract · black · logo · 경계) |
| `manifest.csv` | 84행. 경로, 컷 ID, 대사 · 상태, 경과 시간, 판정 근거, 해상도, SHA256 |
| `contact_sheet.png` | 정상 경로 43장 썸네일 (탐색용, 원본 대체 아님) |
| `tools/capture_driver.gd` | 캡처 드라이버 |

## 9. 판정 요약 (실제 창 · 캡처 기준)

| 항목 | 판정 |
|---|---|
| 캡처 실패 · 검은 화면 · 잘림 | 없음 (원본 확인 프레임) |
| 전환 정상 진행 (fade · flash · shake · contract · black · logo) | PASS (썸네일) |
| 원화 비율 · 자막 위치 (원본 확인 5장) | PASS |
| 자막 글자 세부 · 겹침 | NOT_TESTED (썸네일만) |
| 음향 · 도장 SFX 타이밍 | NOT_TESTED |
| 스킵 (ESC) · 튜토리얼 진입 | PASS |
| 스킵 Enter · 유예 입력 · 포커스 | NOT_TESTED |
| 메뉴 버튼 클릭 자체 | NOT_TESTED (같은 함수 호출로 대체) |
