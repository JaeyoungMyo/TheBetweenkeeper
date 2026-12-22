# 커버리지 측정 (TEST-RENEW-STEP01)

공식 테스트 실행기 (`tests/run_tests.gd`) 를 gdcov 실행기로 돌려 제품 GDScript 의 Line · Branch · Function 커버리지를 잰다.
일반 테스트 · 병합 검증 (`tools/ship.sh`, `tools/verify_all.sh`) 은 그대로이며, 측정은 따로 실행한다.

## 설치

따로 설치할 것은 없다. 처음 실행할 때 아래 파일을 받아 SHA-256 을 확인하고 `.coverage-tools/` (추적 제외) 에 둔다.

| 도구 | 버전 | 라이선스 | 받는 곳 |
|---|---|---|---|
| gdcov (패치된 Godot) | 4.7.2-stable | MIT | github.com `godot-gdunit-labs/gdUnit4-coverage` 릴리스 |
| gdUnit4 Coverage (네이티브 확장만 사용) | 1.0.1 | MIT | store.godotengine.org (파일은 fra1.digitaloceanspaces.com) |

필요한 것: Python 3.8 이상, x86_64 Linux 또는 Windows. gdUnit4 · Xvfb · git 은 필요 없다.
gdcov 는 Godot **minor 버전**이 프로젝트와 같아야 한다. Godot 을 올리면 `tools/coverage.py` 의 버전과 체크섬을 함께 바꾼다.

## 실행

    tools/coverage.sh                 # Linux
    tools\coverage.cmd                # Windows

| 환경 변수 | 뜻 | 기본값 |
|---|---|---|
| `TEST_ONLY` / `TEST_CATEGORY` | 공식 실행기와 같은 테스트 선택 | 전체 |
| `COVERAGE_INCLUDE` | 측정할 `res://` 경로 (쉼표 구분) | `res://autoload/,res://scripts/` |
| `COVERAGE_OUT` | 결과 폴더 (동시에 여러 개 돌릴 때는 다르게 준다) | `coverage-out` |
| `COVERAGE_TOOLS` | 도구 폴더 | `.coverage-tools` |
| `COVERAGE_TIMEOUT` | 실행 제한 (초) | 1800 |

예: 저장 모듈만 `TEST_ONLY=test_save COVERAGE_INCLUDE=res://scripts/save/ tools/coverage.sh`

## 결과

`summary.md` (전체 · 모듈별 · 파일별), `index.html`, `coverage.lcov` (저장소 상대 경로), `run.log`, `import.log`.

여러 실행 병합 (같은 소스에서 잰 결과만):

    python3 tools/coverage_report.py <출력 폴더> a/coverage.lcov b/coverage.lcov

## 종료 코드

| 코드 | 뜻 |
|---|---|
| 0 | 테스트 통과 + 측정 완료 |
| 1 | 테스트 실패 (`failed != 0`, `SCRIPT ERROR`, `LOAD FAIL`, `ISOLATION_FAIL` 등) |
| 2 | 사용 오류 (없는 `TEST_CATEGORY`, 일치하는 테스트 0개) |
| 3 | 측정 · 도구 · 환경 실패 (다운로드, 체크섬, import, 시간 초과, LCOV 없음) |

## 동작 방식

- 저장소 사본을 임시 폴더에 만들고 `user://` 도 그 안으로 돌린다. 원본 설정 · 저장 데이터는 건드리지 않는다.
- `tests/coverage/coverage_runner.gd` 가 `run_tests.gd` 를 상속하므로 테스트를 추가해도 도구를 고칠 필요가 없다.

## 범위와 제약

- 측정 대상: `autoload/`, `scripts/` 의 `.gd` 전부 (실행되지 않은 파일도 0 으로 들어간다).
- 제외: `tests/` (테스트 코드), `tools/` (개발 도구), `addons/` (측정 도구). `aidlc-docs/` 의 `.gd` 는 문서 첨부라 대상이 아니다.
- 개발 전용이지만 `autoload/` · `scripts/` 에 있는 코드 (디버그 메뉴, 테스트 격리 확인 등) 는 **포함**한다.
- 지원하지 않음: macOS (도구는 배포되지만 이 스크립트는 미지원), ARM, 커버리지 하한선 강제, 외부 서비스 업로드.
