# PC Claude 검증 지시서: Windows 커버리지 측정 (TEST-RENEW-STEP01-R01 · STEP02)

Linux 컨테이너에서는 Windows 실행을 확인할 수 없다. 이 문서는 Windows PC 의 Claude Code 가 확인할 항목이다.
대표의 직접 실행은 필요하지 않다. 게임 코드 · 버전 · master 는 바꾸지 않는다.

## 준비
- 브랜치 `claude/busy-curie-7g3m8p` (또는 병합 뒤 master) 최신, Python 3 (`python --version`).
- github.com, store.godotengine.org, fra1.digitaloceanspaces.com 접속.

## 확인 항목 (각각 PASS / FAIL / NOT RUN 과 실제 출력 기록)

| ID | 명령 (cmd) | 기대 |
|---|---|---|
| W01 | `tools\coverage.cmd` | 도구 내려받기 · 체크섬 통과, `tests=` 가 W02 와 같고 종료 코드 0, `coverage-out\summary.md` 생성 |
| W02 | `tools\isolated_run.cmd -s res://tests/run_tests.gd` | 공식 실행기 테스트 수 · failed=0 |
| W03 | `set TEST_ONLY=test_save` 후 `tools\coverage.cmd` | 선택한 테스트만, 종료 코드 0 |
| W04 | `set TEST_ONLY=nomatch_zz` 후 `tools\coverage.cmd` | 종료 코드 2 |
| W05 | `set COVERAGE_TIMEOUT=2` 후 `tools\coverage.cmd` | 종료 코드 3 |
| W06 | 전후 `%APPDATA%\Godot\app_userdata\아공간 관리인` 비교 | 측정이 실제 저장 파일을 만들거나 바꾸지 않음 |
| W07 | `coverage-out\coverage.lcov` 의 `SF:` 줄 | 저장소 상대 경로, 파일 수가 Linux 결과와 같음 |
| W08 | `tools\coverage.cmd --all` | 러너 4종 통과, 종료 코드 0, 통합 `summary.md` 와 러너별 폴더 생성 |

종료 코드는 `echo %ERRORLEVEL%` 로 확인하고, 항목이 끝날 때마다 `set` 한 변수를 지운다.

## 보고
항목별 판정, Line · Branch · Function 수치, 실행 시간, 실패 시 `coverage-out\run.log` 의 `FAIL` · `SCRIPT ERROR` 줄.
