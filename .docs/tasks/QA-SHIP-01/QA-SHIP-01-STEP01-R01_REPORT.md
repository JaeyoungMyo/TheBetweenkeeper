# QA-SHIP-01-STEP01-R01 — Linux/Windows 줄바꿈 · Git 설정 차이 조사 보고

- 업무 ID: QA-SHIP-01 / STEP01-R01 (읽기 전용 조사 + 격리 복제본 재현)
- 작성일: 2026-12-24
- 기준: origin/master `ca08c747`, 게임 버전 0.44.0, Godot 4.7.2 (이 컨테이너, Linux), git 2.43.0
- 제한 준수: 실제 저장소 변경 없음, renormalize 는 격리 복제본에서만, Git 전역 설정 변경 없음, master 병합 없음
- 표기: **확정** = 저장소 기록 또는 재현 결과로 직접 확인 · **재현** = 격리 복제본 실행 결과 · **미확인** = 가설 · **PC 검수** = Windows 실물 환경에서만 확인 가능

## 0. 요약

| 대표 가설 항목 | 결론 | 구분 |
|---|---|---|
| LF/CRLF 차이가 import 파일 변경을 만든다 | **맞음.** CRLF 인 `.import` 가 들어오면 Godot 가 전체 자산 351개를 재import 하고 LF 로 다시 쓴다 (21s, 무변경 시 5s) | 재현 |
| LF/CRLF 차이가 리소스 로드 실패를 만든다 | **재현되지 않음.** CRLF 전환 전체 실행에서 `urgent_alarm` 7건 전부 통과. 실패는 `.gd` 의 CR 이 파일 끝에만 남은 경우 (복제 조작 탓) 2건 | 재현 |
| LF/CRLF 차이가 반복 검증 (P05 재검증 루프) 의 원인이다 | **아님 (확정 근거).** 루프의 원인인 `.uid` 는 LF 로 생성되고, 생성 원인은 신규 `.gd` 의 `.uid` 부재이다 | 확정 (코드 흐름) |
| Windows 에서 `core.autocrlf=true` 이면 셸 스크립트가 깨진다 | **재현됨.** `.sh` 가 CRLF 로 체크아웃되어 `bash -n` 이 5개 스크립트 전부 문법 오류 | 재현 (Git 설정은 PC 검수) |
| 캐시 누락 (P01) 과 LF/CRLF 를 같은 원인으로 볼 근거 | **없음.** 두 현상은 다른 메커니즘으로 보인다. 아래 4절 | 확정 |

## 1. 저장소 정책 및 설정 (확정)

| 항목 | 확인 결과 |
|---|---|
| `.gitattributes` | **없음** |
| `.gitignore` 의 Godot 항목 | `.godot/`, `*.import.bak`, `*.translation` 제외. `.import` · `.uid` 는 **공유 대상** (2026-12-21 대표 결정). `.docs/**/*.import`, `.docs/**/*.uid` 는 제외 |
| `git config core.autocrlf` (show-origin) | **값 없음** (system · global · local 모두 미설정, rc=1) |
| `git config core.eol` | **값 없음** |
| 저장소 내 줄바꿈 분포 (index) | `.gd` 312 · `.import` 351 · `.uid` 317 · `.tscn` 10 · `.tres` 47 · `.sh` 13 · `.md` 502 전부 **LF**. CRLF 는 `tools/coverage.cmd` 1개와 CSV 5개뿐. `.cmd` 는 6개가 LF |
| 바이너리 | `-text` 로 분류된 파일 약 600개 (png, ogg, ttf, zip 등). 속성 없음. Git LFS 설정 없음 |
| 대소문자 충돌 | 없음 (`git ls-files` 대소문자 무시 중복 0) |
| 경로 | 모두 저장소 상대 경로 (절대 경로 참조 없음) |

## 2. Import 관련 이력 분석 (확정)

`.import` · `.uid` 를 건드린 커밋 31개를 대상으로, 첫 부모 대비 차이를 **CR 무시 비교** (`git diff --ignore-cr-at-eol`) 로 분류했다.

| 분류 | 커밋 수 | 비고 |
|---|---|---|
| 줄바꿈만 바뀐 커밋 | **0** | 저장소 이력에 CR 만 바뀐 커밋 없음 |
| 실제 내용 변경 | 31 | 신규 자산 추가 (예: `c865205` 46 파일), 신규 `.uid` 추가 (예: `6efb8c0` 4 파일) 등 |

결론: 이력상 줄바꿈 때문에 생긴 import 변경은 없다. 지금까지 `.import` · `.uid` 의 변경은 모두 자산 추가 또는 수정이었다.

## 3. 격리 재현 결과

모든 재현은 `/tmp/claude-0/s/552270191606/scratchpad` 아래 복제본 (`repoA` · `repoB` · `repoC` · `repoD`) 에서 했다. 실제 저장소는 건드리지 않았다.

| 시나리오 | 조건 | 결과 | 구분 |
|---|---|---|---|
| A. 기준 (LF 클린 복제) | 새 복제 → `--import` → `urgent_alarm` 테스트 (격리 래퍼) | import rc 0, 오류 0, **git 변경 0**. `urgent_alarm` 7/7 PASS | 재현 |
| B. CRLF 전환 (`.gd` `.import` `.uid` `.tscn` `.tres` 전부) | 새 복제 후 CRLF 변환 → 격리 래퍼로 전체 실행 (`.godot` 없음 → 자동 import) | `git status` 686 M, 그러나 **CR 무시 시 실제 변경 1건** (아래 주석 ①). 전체 결과 `tests=1053 failed=2`. `urgent_alarm` 7/7 PASS. 실행 후 `.import` 351개가 **LF 로 바뀜** (재기록) | 재현 |
| C. 캐시 있음 + `.import` 만 CRLF | 기준 복제 (`.godot` 있음) 의 `.import` 351개를 CRLF 로 변환 → `--import` | **21s**, `Started (Re)Importing Assets (351 steps)`. 파일이 LF 로 재기록, git 변경 0 | 재현 |
| D. 대조군: 캐시 있음 + mtime 만 변경 (내용 LF) | `.import` 를 touch → `--import` | **5s**. 재import 없음 (no-op 비용과 같음) | 재현 |
| E. 대조군: 무변경 재실행 | `--import` 재실행 | 5s | 재현 |
| F. `core.autocrlf=true` 체크아웃 (Windows Git 기본값 재현) | `git -c core.autocrlf=true clone` → 체크아웃 CRLF | 체크아웃 직후 `.gd` · `.import` 전부 CRLF. `.sh` 도 CRLF. 로컬 설정을 `true` 로 두면 `--import` 후 `.import` 351개 `M` (내용 변경은 없음, 주석 ②) | 재현 (Git 설정 자체는 PC 검수) |
| G. `.sh` CRLF 실행 | F 상태에서 `bash -n` | **5개 전부 문법 오류**: `verify_all.sh` · `ship.sh` · `verify_parallel.sh` · `isolated_run.sh` · `isolation_lib.sh` (`$'{\r'`, `bash\r: No such file`) | 재현 |
| H. `.gitattributes` 시험 (renormalize) | 복제에 제안 규칙 적용 후 `git add --renormalize` | 변경 대상 **6개**: CSV 5 + `coverage.cmd` 1, 그리고 `.gitattributes` 추가. `.import` · `.uid` · `.gd` · `.sh` · 바이너리는 변경 0 | 재현 |

주석:
- ① 실제 내용 변경 1건은 `tests/integration/test_tutorial_slice.gd` 의 **파일 끝 줄**이다. 원본은 마지막 줄에 개행이 없는데, 복제 조작 (`sed`) 이 CR 을 붙였다. 이것이 B 의 `Stray carriage return` 파싱 오류 2건 (`test_tutorial_slice.gd`, `test_tutorial_practice_a.gd`) 의 원인이다. **CRLF 체크아웃 자체가 GDScript 를 깨뜨린다는 근거는 아니다.** CRLF 의 나머지 `.gd` 1,050여 개는 정상 파싱되었다.
- ② F 에서 `git status` 의 351 `M` 은 CR 무시 비교로는 내용 변경이 없다 (`git diff --ignore-cr-at-eol --quiet` 통과). git 이 "다음에 Git 이 건드리면 LF 가 CRLF 로 바뀐다" 경고를 낸다. Godot 가 LF 로 쓴 결과와 autocrlf 기대값이 어긋나는 것이다.

## 4. 원인 구분 (LF/CRLF 가설 vs 캐시 누락)

| 현상 | 확인된 원인 | 근거 | LF/CRLF 와의 관계 |
|---|---|---|---|
| `.import` 내용이 CRLF 로 바뀜 | Godot 가 CRLF `.import` 를 **내용 변경으로 판정** → 전체 재import 후 LF 로 재기록 | B · C (재현) | **직접 원인** (재import 시간 · git 변경) |
| 신규 `.gd` 의 `.uid` 생성 (P05 재검증 루프) | 신규 `.gd` 에 `.uid` 가 없으면 검증 중 Godot 가 생성. 생성 파일은 LF | 저장소 `.uid` 317개 모두 LF, QA-PERF-01 기록 (1~3차) | **무관** (LF 로 생성되므로 CRLF 가 아님) |
| 신규 자산 (`urgent_alarm.ogg`) 관련 실패 (P01, 보고 5건) | 미확인. 기존 `.godot` 캐시가 신규 리소스를 반영하지 못한 것으로 가정. 이번 재현에서 재현 안 됨 | A · B · F 모두 `urgent_alarm` PASS (캐시 없는 상태에서 시작) | **관계 없음으로 보임.** 재현하려면 "캐시 있음 + 신규 리소스 추가" 조건이 필요하며 이번 조사에서는 실행하지 않음 |

따라서 **P01 의 원인을 LF/CRLF 로 돌리면 안 된다.** 두 현상은 별개로 다룬다.

## 5. 원래 가설 항목별 답

| 항목 | 답 |
|---|---|
| 1. `.gitattributes` · `.gitignore` 정책 | `.gitattributes` 없음. `.gitignore` 는 `.import` · `.uid` 를 공유하도록 설정됨 |
| 2. `core.autocrlf` | 어디에도 미설정. 컨테이너 기준 |
| 3. `core.eol` | 미설정 |
| 4. `git ls-files --eol` | 4절 · 1절 참조. 기록 대상 파일은 LF |
| 5. `git check-attr` | 속성 없음 (`eol`, `text` 모두 `unspecified`). 제안안 적용 시 3절 H 로 확인 |
| 6. 줄바꿈만 바뀐 사례 vs 설정 변경 사례 | 이력상 줄바꿈 단독 변경 0건 (2절). 설정 변경 사례도 없음 |
| 7. `git diff --ignore-cr-at-eol` | 2절과 3절 주석 ②에서 사용. CR 외 차이 없음 확인 |
| 8. 신규 UID 4개 vs 기존 UID 줄바꿈 | 6efb8c0 의 `.uid` 4개는 **신규 추가**이며 LF. 기존 `.uid` 의 줄바꿈 변경 이력은 없음. 두 문제는 별개 |
| 9. Godot 버전 · 대소문자 · 경로 · 캐시 | Godot 4.7.2 (project `config/features` 4.7). 대소문자 충돌 0. 경로 문제 없음. 캐시 영향은 4절 |
| 10. 동일 SHA 에서 LF/CRLF 만으로 로드 실패 · 재import | **재import 는 발생** (3절 C, 21s). **로드 실패는 재현되지 않음** (3절 B, `urgent_alarm` 7/7) |

## 6. 개선안 검토

### 6.1 `.gitattributes` 제안안 (격리 시험 H 기준)

```
* text=auto eol=lf
*.cmd text eol=crlf
*.bat text eol=crlf
*.png binary
*.jpg binary
*.ogg binary
*.wav binary
*.ttf binary
*.otf binary
*.zip binary
*.webp binary
```

| 항목 | 평가 |
|---|---|
| Godot 권장 | Godot 공식 문서는 `.import` · `.uid` · 텍스트 리소스를 LF 로 유지하도록 권한다 (웹 확인 안 함, 일반 권고로 기술). 이 저장소는 이미 전부 LF 이므로 **규칙 추가가 이 시점의 형식을 바꾸지 않는다** |
| 정규화 범위 | 기존 파일 중 index 가 바뀌는 것은 **6개** (CSV 5 · `coverage.cmd` 1). 이 6개는 CRLF 를 LF 로 바꾸는 것이라 내용 의미는 같다. 바이너리와 `.import` · `.uid` · `.gd` · `.sh` 는 변경 0 |
| Windows 예외 | `.cmd` · `.bat` 는 CRLF 가 필요하므로 `eol=crlf` 예외를 둔다. `.sh` 는 LF 가 필요하므로 규칙을 `*` 에 맡긴다 (`*.sh` 예외 불필요) |
| 바이너리 · LFS | `binary` 로 보존. 저장소는 LFS 를 쓰지 않음. 바이너리 자산 (`.png` 558 · `.ogg` 18 등) 은 renormalize 대상 아님 |
| 효과 (예상) | Windows `autocrlf` 설정과 무관하게 `.sh` · `.gd` · `.import` 가 LF 로 체크아웃됨 → F·G 문제 제거. Godot 재import 의 CRLF 유입 제거 → C 문제 제거 |
| 기존 저장소 영향 | 커밋 필요 (`.gitattributes` 추가 + renormalize 6개). **실제 저장소 renormalize 는 이번 조사에서 금지** |
| 주의 | 이미 체크아웃된 PC 의 작업 트리는 다음 체크아웃 전까지 CRLF 로 남을 수 있음. 적용 후 `git add --renormalize` 와 재체크아웃 절차를 문서화해야 함 |

### 6.2 Windows 전용 스크립트 예외

| 파일 | 필요 줄바꿈 | 조치 |
|---|---|---|
| `tools/*.cmd` (7개) | CRLF 권장 (cmd.exe) | `*.cmd text eol=crlf` 예외 |
| `tools/*.sh` (13개 중 `tools/` 5개 포함) | LF 필수 (bash) | 기본 `eol=lf` 로 충분 |
| `.gd` `.import` `.uid` `.tscn` `.tres` | LF 권장 (Godot 재import 판정) | 기본 `eol=lf` |

### 6.3 기존 수정 권고안 재검토 (STEP01 보고서 대비)

| 권고 (STEP01) | 재검토 결과 |
|---|---|
| P01 (a) dev 모드 `ship.sh` 에 import 단계 추가 | **유지.** LF/CRLF 와 무관한 캐시 문제에 해당. 단 `.gitattributes` 적용 후에도 캐시 문제는 남음 |
| P01 (b) `isolated_run.sh` 존재 검사를 표식 검사로 변경 | **유지.** 재현은 미완 |
| P05 `.uid` 를 검증 전 커밋에 포함 | **유지.** `.uid` 는 LF 로 생성되므로 `.gitattributes` 와 충돌 없음 |
| P02 6efb8c01 정정 | **유지.** 줄바꿈 원인 아님이 확인됨 |
| R01 Windows | **갱신.** 실행 불가 원인 중 하나로 `autocrlf=true` 의 `.sh` CRLF 가 확인됨 (3절 G). `.gitattributes` 로 해결 가능 |

## 7. 정책 충돌 표시

| 항목 | 분류 |
|---|---|
| `.gitattributes` 추가 및 renormalize 6개 | 저장소 정책 변경 (새 규칙). 승인 필요. 검증 기준 변경 없음 |
| 게이트 (`ship.sh`) 에 import 단계 추가 | 검증 흐름 변경. 기준 완화 아님. 승인 필요 |
| 줄바꿈 규칙이 Godot 재import 를 줄이는 효과 | 정책 충돌 없음 |

## 8. 미확인 사항 및 PC 검수 항목

| 번호 | 항목 | 구분 |
|---|---|---|
| U1 | Windows Godot 가 `.import` · `.uid` 를 CRLF 로 읽을 때의 재import 여부 (이 조사는 Linux Godot 4.7.2 만 확인) | PC 검수 |
| U2 | Windows Godot 가 생성하는 `.uid` 의 줄바꿈 (LF 가정) | PC 검수 |
| U3 | 재영 PC 의 실제 `core.autocrlf` 값 (`git config --show-origin --get core.autocrlf`) 과 Git for Windows 버전 | PC 검수 |
| U4 | PC 에서 `tools/verify_all.sh` 를 실행하는 방식 (Git Bash, WSL, 기타) | PC 검수 |
| U5 | 이 Linux 체크아웃 (작업 컨테이너) 의 설정: `core.autocrlf` · `core.eol` 미설정, `.gitattributes` 없음, 작업 트리 전부 LF (`.sh` · `.gd` · `.import` · `.uid` 포함, CRLF 는 CSV 5 · `coverage.cmd` 1), git 2.43.0, Linux 6.18. 대표 모바일 앱의 체크아웃 설정은 이 컨테이너와 같은지 별도 확인 필요 | 확인 (이 컨테이너) · 모바일 앱은 미확인 |
| U6 | P01 (5건 실패) 의 실제 재현 — "캐시 있음 + 신규 자산 추가" 조건 | 미확인 (STEP02 계획) |
| U7 | 2절 이력 분석은 첫 부모 기준. 병합 커밋 내부 CR 변화는 별도 확인 안 함 | 미확인 (낮음) |

## 9. 수정 권고안

| 순위 | 권고 | 근거 | 승인 필요 |
|---|---|---|---|
| 1 | `.gitattributes` 추가 (6.1 안) + renormalize 6개 커밋 | B · C · F · G · H | 예 |
| 2 | P01 (a) dev 모드 import 단계 추가 | 4절 (캐시 문제는 별개) | 예 |
| 3 | P05 `.uid` 검증 전 커밋 | QA-SHIP-01-STEP01 | 예 |
| 4 | U1~U4 PC 검수 후 6.1 의 `.cmd` 예외 확정 | 8절 | 예 (검수 결과 필요) |
| 5 | 적용 후 기존 PC 작업 트리 재체크아웃 절차 문서화 | 6.1 주의 | 아니오 (절차 문서) |

## 10. 검증 계획

| 단계 | 내용 | 판정 |
|---|---|---|
| 1 | P01 재현: 캐시 있음 + 신규 `.ogg` 추가 + `--import` 없이 `urgent_alarm` 실행 | 실패 재현 여부 |
| 2 | 6.1 적용 시험: 격리 복제본에서 `.gitattributes` 추가 → `bash -n` · `--import` · `urgent_alarm` · git status 0 | 전부 통과 |
| 3 | `core.autocrlf=true` 복제에서 2단계 반복 (체크아웃 CRLF → 규칙 적용 후 LF) | `.sh` 문법 오류 제거 |
| 4 | PC 검수 U1~U4 (대표 PC, 실제 Git 설정) | 결과 기록 |

## 11. 변경 사항

- 저장소 파일 변경: 본 보고서 1개 추가 (`.docs/tasks/QA-SHIP-01/QA-SHIP-01-STEP01-R01_REPORT.md`)
- 제품 · 도구 코드: 변경 없음
- Git 전역 · 저장소 설정: 변경 없음 (`autocrlf` 는 `-c` 옵션 또는 복제본에만 설정)
- 실제 저장소 renormalize · `.gitattributes` 추가: 없음 (복제본에서만 시험)
- master 병합: 없음
- 격리 복제본 (scratchpad 아래 `repoA` ~ `repoD`, `isoC` 등) 은 보고 후 정리 대상
