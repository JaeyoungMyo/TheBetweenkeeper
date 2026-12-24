# CLEAN-01-STEP02 사운드 · 폰트 리소스 경로 정리 보고서

## 7.1 기본 정보
- 착수 SHA · 버전: origin/master a9dd0ab3 (0.44.13)
- 작업 브랜치: claude/clean01-step02-assets (신규, origin/master 기준)
- 최종 SHA · 버전: 커밋 후 기록 (0.44.14)
- commit · push: 예 (작업 브랜치)
- master 병합: 아니오 (이 지시에 병합 승인 없음)

## 7.2 이동 전후 디렉터리 구조
| 전 | 후 |
|---|---|
| `audio/` (bgm 14 · bgm/t00 6 · bgm/source 2 · alarm 2 · alarm/source 포함 · sfx 14 · LICENSE_NOTICE) | `assets/audio/` (같은 구조) |
| `fonts/Maplestory/` (TTF 2 · import 2 · LICENSE_NOTICE) | `assets/fonts/Maplestory/` (같은 구조) |
| `assets/art/` | 변경 없음 |

## 7.3 P04 사운드 이동
- 이동 파일 수: 46 (전후 동일). `git mv` 사용, git 이 46건 rename 으로 추적
- 파일명 · 하위 폴더 · 음원 내용 변경 없음
- import 메타데이터: UID 유지 확인 (`main_theme.ogg.import` `uid://djkhhnqmdx1i5`). `source_file` 경로 갱신. Godot import 후 캐시 경로 해시만 갱신
- 라이선스 · 출처: `audio/LICENSE_NOTICE.md`, `audio/bgm/source/README.md` 이동 보존. 내부 경로 표기만 갱신
- 재생 방식 · 볼륨 · 반복 설정: 변경 없음 (`.import` 의 params 는 그대로)

## 7.4 P05 폰트 이동
- 이동 파일 수: 5 (TTF 2 · import 2 · 고지 1)
- 폰트 파일명 · 내부 구조 · 크기 · fallback 설정 변경 없음. UID `uid://xpxnrvlkcuaw` 유지
- 라이선스 고지 보존 (내용 변경 없음)

## 7.5 갱신된 참조 파일
| 파일 | 갱신 내용 |
|---|---|
| autoload/bgm_service.gd | 음원 경로 · 주석 |
| autoload/font_service.gd | `FONT_DIR` · `PROJECT_FONT_PATH` · 주석 |
| scripts/prologue/prologue_player.gd | 음원 경로 |
| scripts/ending/t00_music.gd | T00 음원 경로 |
| tests/unit/test_font_service.gd | 폰트 경로 기대 |
| export_presets.cfg | 내보내기 include_filter (`assets/fonts/Maplestory/*`). 누락 시 폰트가 빌드에서 빠지므로 필수 |
| tools/render_bgm.py | 기본 참조 음원 경로 |
| tools/setup_fonts.cmd | 폰트 복사 대상 경로 |
| `.import` 파일 (21) | `source_file` 경로 |
| `assets/audio/bgm/source/README.md` · `assets/audio/LICENSE_NOTICE.md` | 내부 경로 표기 |
| bgm_service.gd 외 | 주석 경로 |
- 과거 보고서 · 감사 기록 · TEST.md 의 역사적 경로 표기는 보존 (미변경)

## 7.6 검증
| 명령 · 대상 | 결과 |
|---|---|
| 이동 전후 파일 수 · 활성 참조 잔류 grep (`res://audio`, `res://fonts`, 옛 상대 경로) | 0건 |
| `godot --headless --path . --import` | 오류 없이 종료 (exit 0) |
| sfx_events | 12 PASS |
| urgent_alarm | 7 PASS |
| t00_music | 3 PASS |
| font_service | 3 PASS |
| prologue | 37 PASS |
| sim_runtime | 10 PASS |
- 공식 verify_all: 이번 STEP 의무 실행 아님 (master 병합 직전 정책 유지)

## 7.7 미검증 범위
- 실제 음원 청취 · 폰트 화면 확인: 모바일 환경에서 불가 (NOT RUN)
- 내보낸 Windows 빌드에서 폰트 포함 여부: export 실행 불가 (NOT RUN). include_filter 경로만 갱신 확인

## 7.8 추가 정리 후보
- `tools/setup_fonts.cmd` 의 줄바꿈 (LF/CRLF) 경고: 기존 상태, 이번 변경과 무관 (보고만)
- 0건 외 추가 후보 없음

## 7.9 최종 권고
- P04 · P05: 이동 완료. 실기 청취 · 빌드 폰트 확인 후 종결 권고
- master 병합: 대표 승인 후 판단
