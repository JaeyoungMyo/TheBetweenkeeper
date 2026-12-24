# 커버리지 측정 (TEST-RENEW-STEP01 · STEP02)

공식 검증 러너를 gdcov 실행기로 돌려 제품 GDScript 의 Line · Branch · Function 커버리지를 잰다.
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

    tools/coverage.sh                        # 일반 자동 테스트만 (Linux)
    tools/coverage.sh --all                  # 공식 전체 검증 통합
    tools/coverage.sh --stage save_safety    # 러너 선택 (general, save_safety, restart, scene_chain; 쉼표로 여러 개)
    tools\coverage.cmd --all                 # Windows (옵션 동일)

`--all` 은 `TEST_ONLY` · `TEST_CATEGORY` · `SAVE_SAFETY_ONLY` 와 함께 쓸 수 없다 (일부만 잰 값이 통합값이 되지 않게).
러너는 `verify_all.sh` 와 같은 순서로 돌고, 하나라도 실패하면 거기서 멈추며 통합 결과를 만들지 않는다.

CI 에는 연동하지 않는다. 필요할 때 수동으로 실행한다 (정책: `TEST.md` 의 "테스트 운영 정책").

| 환경 변수 | 뜻 | 기본값 |
|---|---|---|
| `TEST_ONLY` / `TEST_CATEGORY` | 일반 테스트의 선택 (공식 실행기와 같음) | 전체 |
| `COVERAGE_INCLUDE` | 측정할 `res://` 경로 (쉼표 구분) | `res://autoload/,res://scripts/` |
| `COVERAGE_OUT` | 결과 폴더 (동시에 여러 개 돌릴 때는 다르게 준다) | `coverage-out` |
| `COVERAGE_TOOLS` | 도구 폴더 | `.coverage-tools` |
| `COVERAGE_TIMEOUT` | 프로세스별 실행 제한 (초) | 1800 |

예: 저장 모듈만 `TEST_ONLY=test_save COVERAGE_INCLUDE=res://scripts/save/ tools/coverage.sh`

## 결과

`summary.md` (전체 · 모듈별 · 파일별), `index.html`, `coverage.lcov` (저장소 상대 경로), `run.log`, `import.log`.

러너를 2개 이상 돌리면 `<결과>/summary.md` · `index.html` · `coverage.lcov` 가 통합 결과이고 (맨 위에 러너별 표),
러너별 결과는 `<결과>/general/`, `save_safety/`, `restart/`, `scene_chain/` 에 있다.
통합은 줄 · 분기 · 함수 단위 합집합이며 비율을 더하거나 평균하지 않는다. "고유 L / B / F" 는 함께 잰 러너 중 그 러너에서만 적중한 수다.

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
- `tests/coverage/*_runner.gd` 가 공식 러너를 상속하므로 테스트를 추가해도 도구를 고칠 필요가 없다.
- `verify_all.sh` · `verify_parallel.sh` 의 러너 목록이 도구와 다르면 종료 코드 3 으로 멈춘다. 이때 `tools/coverage.py` 의 `STAGES` 를 고친다.
  재시작 검증의 모드 목록은 `verify_all.sh` 에서 읽는다.

## 재현성

테스트 환경 (`tests/support/test_env.gd`) 이 테스트마다 전역 난수와 `EconomyManager.rng` 를 PBT 시드로 고정한다 (제품 코드는 그대로).
그래도 `dungeon_rules.gd` 분기 1개, 전체 합계의 줄 · 분기 1개 안팎이 실행마다 달라질 수 있다. 감소를 보고할 때는 같은 SHA 를 두 번 재서 흔들림과 구분한다.

## 범위와 제약

- 측정 대상: `autoload/`, `scripts/` 의 `.gd` 전부 (실행되지 않은 파일도 0 으로 들어간다).
- 제외: `tests/` (테스트 코드), `tools/` (개발 도구), `addons/` (측정 도구). `.docs/` 의 `.gd` 는 문서 첨부라 대상이 아니다.
- 개발 전용이지만 `autoload/` · `scripts/` 에 있는 코드 (디버그 메뉴, 테스트 격리 확인 등) 는 **포함**한다.
- 지원하지 않음: macOS (도구는 배포되지만 이 스크립트는 미지원), ARM, 커버리지 하한선 강제, 외부 서비스 업로드.
