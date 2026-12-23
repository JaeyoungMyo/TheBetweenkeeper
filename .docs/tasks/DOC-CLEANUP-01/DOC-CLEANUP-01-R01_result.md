# DOC-CLEANUP-01-R01 결과 보고서 — 프로젝트 문서 통합 후속 보완

| 항목 | 값 |
|---|---|
| 업무 ID | DOC-CLEANUP-01-R01 (DOC-CLEANUP-01 하위 보완) |
| 작성일 | 2026-12-24 (정정 2026-12-24) |
| 착수 기준 SHA | `75fcd1e0` (origin/master, DOC-CLEANUP-01 병합 SHA) |
| 게임 버전 | `0.42.4` (유지. `project.godot` 변경 없음) |
| 작업 브랜치 | `claude/adoring-ritchie-yz2on2` (R01 커밋 `74ca7fae`, 후속 커밋 SHA 는 최종 응답 기재) |
| 상태 | 작업 브랜치 반영 완료 · 대표 승인 보완 적용 · master 병합은 `DOC-CLEANUP-01-R01-MERGE` 절차에서 진행 |

## 0. 정정 이력 (2026-12-24)

정정은 실제 파일 측정으로 확인한 값만 반영했다. 정정 전 기록은 이 표에 남긴다.

| # | 정정 전 기록 | 정정 후 기록 | 근거 |
|---|---|---|---|
| C1 | `FONT-02-R05` ZIP 안에 실행 파일 `ms_r5_verify.x86_64` 와 라이선스 원문이 들어 있다 | ZIP 에는 실행 파일이 없고 라이선스 원문도 없다. 9개 파일 (소스 4, 빌드 SHA256 매니페스트 1, 매니페스트 1, 로그 2, 캡처 1) 만 있다. 실행 파일 · TTF · 라이선스 이름은 매니페스트 안의 기재일 뿐이다 | `unzip -l` · SHA 대조. 저장소 전체 검색 결과 `ms_r5_verify` 0건 |
| C2 | ZIP 개수별 내부 구성 (캡처 수 등) | 파일 수를 실제 `unzip -Z1` 로 다시 집계 (§3 표) | 표의 캡처 수 대부분이 틀렸음 |
| C3 | ZIP 및 로그 합계 약 90.5 MB | ZIP 11개 90,542,519 bytes (153 파일) + 로그 22,789 bytes = 90,565,308 bytes. 10^6 bytes 기준 90.57 MB (소수 둘째 자리 반올림). ZIP 만 90.54 MB | 실제 파일 크기 합계 |
| C4 | `summary-beginner-0.15.10.md` 와 `0.15.11.md` 는 게임 버전 표기가 다르다 | **본문은 같다.** 두 파일 모두 본문에 `게임 0.15.10` 이라고 적혀 있다. 버전 차이는 파일명에만 있다. `0.15.11` 문자열은 `0.15.11` 파일 본문에 없다 | `grep` 및 SHA256 동일 확인 |
| C5 | 완전 동일 쌍 각각 "다른 문서가 참조" | 요약 쌍 2개는 **다른 공식 문서가 참조하지 않는다.** 대응표 CSV 와 R01 보고서만 이름을 언급한다. 매트릭스 3쌍은 `comparison.md` 와 `comparison-5seeds.md` 가 각각 참조한다 | `git grep` 결과 |
| C6 | 매트릭스 쌍은 "5시드 실행 vs 단일 매트릭스 로 실험 묶음이 다름" | 매트릭스 쌍은 SHA256 이 같고 본문도 같다 (`게임 0.17.0`). 차이는 폴더 위치뿐이다. 각 폴더가 서로 다른 비교 문서에 연결되어 있어 둘 다 보존한다 | SHA256 및 본문 확인 |
| C7 | 추적 파일 HEAD 2,128 → 2,130 | master 2,128 → 작업 브랜치 2,132 (+4: 정책 2, R01 결과 보고서 1, R01 대응표 CSV 1). 이동 75건은 `R100` 으로 누락 0 | `git ls-tree` 집계 |
| C8 | P02 ZIP 원본 보존 판단 | 변경 없음. 제거 대상이 없어 ZIP 을 수정하지 않았다 (§3) | 원본 백업 대비 SHA256 동일 |
| C9 | P04 `main_bg.png` 미해결 | **해소.** 대표 승인 안건 1 (1안) 에 따라 메인 메뉴 코드가 실제 쓰는 경로로 연결 | `scripts/ui/main_menu.gd` 의 `ART` 상수와 `_texture("background/main_bg")` |

## 1. 항목별 판정

| 항목 | 판정 | 요지 |
|---|---|---|
| P01 공통 정책 공식 등록 | **PASS** | QA-POLICY-01, BALANCE-POLICY-01 등록. CLAUDE.md · `.docs/README.md` 참조 추가 |
| P02 ZIP 및 로그 조사 | **PASS** | 12개 전부 조사. 보존 판정. 임시 산출물로 확정된 파일 없음. 실행 파일 제거 대상은 부재 확인 (C1) |
| P03 업무 ID별 보고서 재배치 | **PASS** | 75건 재배치. 업무 ID 불명확 보고서 2건은 대표 승인에 따른 보존 예외 |
| P04 경로 참조 및 깨진 링크 정비 | **PASS** | 깨진 링크 10건 전부 해소 (`main_bg` 는 2026-12-24 승인 후 해소) |
| P05 중복 문서 전수 조사 | **PASS** | 해시 · 본문 비교 완료. 정리 대상 0건 (C4~C6 정정) |
| P06 문서 색인 및 최종 정비 | **PASS** | `.docs/README.md` 갱신. REP-QA-REGISTER-01 는 생성하지 않음 |

## 2. P01 — 공통 정책 공식 등록

| 파일 | 내용 | 비고 |
|---|---|---|
| `.docs/policies/QA-POLICY-01.md` | 지시서 적용 규칙 1~9 | 승인 2026-12-23 대표 재영. 전달용 재구성 문서임을 머리말에 명시 |
| `.docs/policies/BALANCE-POLICY-01.md` | 지시서 적용 규칙 1~12 | 정책 등록만. 밸런스 코드 · 수치 변경 없음 |

- 임의 조항은 추가하지 않았다.
- 충돌 점검: CLAUDE.md 의 `ship.sh` · `verify_all.sh` 규칙과 QA-POLICY-01 2~7번은 충돌하지 않았다.
- CLAUDE.md 문서 관리 절에 두 정책의 공식 참조 한 줄을 추가했다. 기존 규칙은 그대로 둠.

## 3. P02 — ZIP 및 로그 조사

| 경로 | 크기 (bytes) | 파일 수 | 내부 구성 (실제 목록 기준 요약) | 관련 참조 | 분류 | 처리 |
|---|---:|---:|---|---|---|---|
| `art/font/FONT-01-R01_Visual_Evidence.zip` | 14,158,931 | 26 | 매니페스트, 화면 캡처 | FONT-01-R01_Report, FONT-02-R01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-01_Visual_Evidence.zip` | 7,337,993 | 9 | 매니페스트, 화면 캡처 | FONT-01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-02-R01_Visual_Evidence.zip` | 69,307 | 10 | 매니페스트, 라이선스 원문, 렌더 결과 | FONT-02-R01_Report | 라이선스 · 출처 증빙 | 보존 |
| `art/font/FONT-02-R05_Visual_Evidence.zip` | 57,536 | 9 | 격리 프로젝트 소스 4, 빌드 SHA256 매니페스트, 매니페스트, 실행 로그 2, 캡처 1 | FONT-02-R05_Technical_Report | 제작 원본 · 검증 증빙 | 보존 (C1, C8) |
| `art/font/FONT-07-01_Visual_Evidence.zip` | 17,058,313 | 27 | 매니페스트, 캡처 | FONT-07-01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Check_Cards_Storage.zip` | 5,382,348 | 12 | 카드 · 보관 캡처 | FONT-07-03_Final_Report | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Final_Captures.zip` | 2,421,718 | 5 | 최종 캡처 | FONT-07-03_Final_Report, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Light_Captures.zip` | 24,783,829 | 26 | 전후 비교 캡처 | FONT-07-03_Final_Report, Node_Table, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Seeded_Augment.zip` | 2,839,248 | 5 | 증강 카드 before/after | FONT-07-03_Final_Report, Node_Table, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Visual_Evidence.zip` | 14,552,982 | 16 | 매니페스트, 브랜치별 캡처 | FONT-07-03_Report | 공식 증빙 | 보존 |
| `qa/play/TUT-PLAY-01-ART-01_검수자료.zip` | 1,880,314 | 8 | README, 검수 이미지 | TUT-PLAY-01-02-R01 보고서 | 공식 검수 증빙 | 보존 |
| `architecture/construction/build-and-test/logs/test-run-2026-12-01.log` | 22,789 | — | 튜토리얼 · 테스트 실행 로그 (`PBT seed=20261124 tests=172 failed=0`) | build-and-test-summary, code-generation-plan, phase-check-construction | 실행 근거 로그 | 보존 |

ZIP 11개 합계 90,542,519 bytes, 파일 153개. 로그 포함 12개 합계 90,565,308 bytes.

**C1 정정 — `FONT-02-R05_Visual_Evidence.zip`**

- 대표 승인 안건 2 (2안) 의 제거 대상 `ms_r5_verify.x86_64` 는 **ZIP 안에 없다.** 저장소 전체와 다른 ZIP 에서도 찾지 못했다.
- 매니페스트 `SHA256_build_manifest.txt` 가 이 파일과 `ms_r5_verify.pck`, 폰트 TTF 2개, 라이선스 파일 1개를 SHA256 과 함께 기재하고 있다. 이것은 과거 빌드 기록이며 실제 파일은 포함되지 않았다.
- 따라서 제거할 항목이 없고, 원본 ZIP 은 수정하지 않았다. 백업 대비 SHA256 `fc46e053…c84c203` 동일, 용량 57,536 bytes 동일, `unzip -t` 무결성 정상.
- 매니페스트 기재 파일이 ZIP 에 없다는 사실 자체가 잔여 위험이다. 원본 기록을 바꾸지 않고 여기에 명시한다.

**정리 대상 0건.** 명백한 임시 산출물이라는 근거가 없다. 보존 위치는 참조하는 보고서와 같은 폴더다. 텍스트로만 참조되므로 `attachments/` 로 옮기면 참조가 깨져 옮기지 않았다.

## 4. P03 — 업무 ID별 보고서 재배치

| 구분 | 건수 | 내용 |
|---|---:|---|
| 재배치 (`git mv`, 내용 동일 R100) | 75 | 업무 ID 접두어 기준. 하위 디렉토리 포함 |
| 유지 — DOC-CLEANUP-01 보고서 | 2 | 이미 정규 위치 (`reports/DOC-CLEANUP-01/`) |
| 유지 — 업무 ID 불명확 (대표 승인 보존 예외) | 2 | `reports/aidlc/마을_판매_문구_정리_최종보고서.md`, `reports/aidlc/설정창_해상도_확인버튼_수정_결과보고서.md` |

업무 ID별 집계: PLAY-FIX-01 26 · MAP-LAYOUT-01 9 · ART-CLEANUP-01 7 · DEBUG-DUNGEON-01 6 · CODEX-01 5 · UI-LAYOUT-02 4 · PLAY-FIX-03 4 · EPILOGUE-01 3 · TUT-V3-01 3 · FRAGMENT-01 3 · END-01 2 · PLAY-FIX-02 2 · QA-POLICY-01 1 (합계 75).

- 파일명은 일괄 변경하지 않았다. 같은 업무의 여러 차수 보고서는 같은 디렉토리에 두고 차수 식별자를 유지했다.
- `DEBUG-DUNGEON-01` 은 이동 중 중첩되어 한 단계 평탄화했다 (6건). `TEST.md` 의 실행 · 캡처 경로 2줄을 새 위치로 고쳤다.
- 대응표: `DOC-CLEANUP-01-R01_path_mapping.csv` (`.docs/tasks/DOC-CLEANUP-01/` 아래, 75행, `git` rename 기준)
- 이동 보고서를 가리키는 Markdown 링크는 없었다 (재작성 0건).

## 5. P04 — 경로 참조 및 깨진 링크 정비

| # | 기존 링크 대상 | 처리 | 근거 |
|---|---|---|---|
| 1 | `art/ending/h01/cut_03.png` | 수정 → `assets/art/illustrations/ending/h01/cut_03.png` | 대상 존재. ART-CLEANUP-01 대응표 KEEP |
| 2 | `art/cat_guide/guide.png` | 수정 → `assets/art/characters/keeper/guide/guide.png` | 대응표 KEEP. 코드(`tutorial_guide_pose.gd`)가 같은 파일을 사용 |
| 3 | `art/main_bg/main_bg.png` | **수정 (2026-12-24 승인, 안건 1 1안)** → `assets/art/ui/main_menu/background/main_bg.png` | `scripts/ui/main_menu.gd` 의 `ART` 상수 `res://assets/art/ui/main_menu/` + `_texture("background/main_bg")` 로 실제 사용 확인. 대상 존재 |
| 4 | `art/ending/n00/cut_01.png` | 수정 → `assets/art/illustrations/ending/n00/cut_01.png` | 대응표 KEEP, 대상 존재 |
| 5 | `art/ending/n00/cut_02_special.png` | 수정 → `assets/art/illustrations/ending/n00/cut_02_special.png` | 대응표 KEEP, 대상 존재 |
| 6 | `art/ending/n00/cut_04_special.png` | 수정 → `assets/art/illustrations/ending/n00/cut_04_special.png` | 대응표 KEEP, 대상 존재 |
| 7 | `art/prologue/` | 수정 → `assets/art/illustrations/prologue/` | 대응표 (cut_01~03 이동 확인), 폴더 존재 |
| 8 | `art/ending/g00/` | 수정 → `assets/art/illustrations/ending/g00/` | 폴더 존재 |
| 9 | `art/ending/n00/` | 수정 → `assets/art/illustrations/ending/n00/` | 폴더 존재 |
| 10 | `art/ending/h01/` | 수정 → `assets/art/illustrations/ending/h01/` | 폴더 존재 |

- `.docs/art/ART_TASK.md` 의 깨진 링크는 0건이다 (C9).
- 안내 문서 (`CLAUDE.md`, `.docs/README.md`, `tools/**` 문서, `scripts`, `autoload`, `tests`, 도구 스크립트) 에 구 경로 `docs/`, `aidlc-docs/` 는 남아 있지 않다.
- 과거 감사 기록 (`TEST.md` 감사 줄, 과거 보고서 본문, `screenshots/**/REPORT.md`) 은 변경하지 않았다.

## 6. P05 — 중복 문서 전수 조사

| 단계 | 대상 | 결과 |
|---|---|---|
| 1. 파일 바이트 완전 동일 (SHA256) | 문서성 파일 497 (md · txt · csv) | 4쌍 |
| 2. 줄 공백 · 줄바꿈 정규화 후 동일 | 동일 대상 | 1쌍 이상의 **추가** 정규화 동일 쌍 0 (완전 동일 4쌍은 정규화에서도 같음) |
| 3. 제목 기준 유사 후보 | 제목 동일 그룹 108 | 시드 · 캠페인 · 버전이 다른 시리즈 문서. 중복 아님 |

완전 동일 4쌍 (모두 **보존**):

| 쌍 | SHA256 (앞 12자리) | 본문 | 참조 | 판단 |
|---|---|---|---|---|
| `balance/2026-12-10/summary-beginner-0.15.10.md` ↔ `summary-beginner-0.15.11.md` | `f053fa3e86c7` | 두 파일 모두 `게임 0.15.10` | 두 파일 모두 공식 문서가 참조하지 않음 (R01 보고서 · 대응표만 언급) | **C4 정정.** 버전 차이는 파일명에만 있다. 어느 쪽이 정본인지 기록으로 확정할 수 없어 둘 다 보존 |
| `balance/2026-12-12/matrix-5seeds/A_master_beginner_s0.md` ↔ `matrix/A_master_beginner.md` | `a5e1924b319c` | 두 파일 모두 `게임 0.17.0` | `comparison-5seeds.md` ↔ `comparison.md` 가 각각 참조 | 각 비교 문서가 다른 폴더를 가리키므로 보존 |
| `…/A_master_master_s0.md` ↔ `…/A_master_master.md` | `725fe8f87d3b` | 동일 | 위와 동일 | 보존 |
| `…/A_master_regular_s0.md` ↔ `…/A_master_regular.md` | `3922a51e3663` | 동일 | 위와 동일 | 보존 |

- 정리 대상 0건. 완전 동일이라도 참조 또는 버전 기록이 남아 있으므로 원본을 모두 보존한다.
- 이전 보고서의 "중복 후보 0건" 은 내용 비교를 하지 않은 결과였다. 이번 조사로 실제 비교를 수행했다.

## 7. P06 — 문서 색인 및 최종 정비

| 항목 | 결과 |
|---|---|
| `.docs/README.md` | 정책 3종 링크, 기획서 · 밸런스 기준, 디렉토리 목적, 보고서 업무 ID 탐색, 첨부 보존 기준, 기존 위치 유지 사유, 작성 규칙, 예정 경로, 미해결 사항. 업무 ID 불명확 보고서 2건의 보존 예외 사유 기재 |
| REP-QA-REGISTER-01 | 생성 · 이관하지 않음. 예정 위치만 기재 |
| `.docs/.gdignore` | 유지 (Godot 제외 확인) |
| 배포 패키지 제외 | `.docs/` 는 `.gdignore` 로 Godot 제외. `export_presets.cfg` 는 `all_resources` + `fonts/Maplestory/*` 만 포함하므로 변경 불필요 |
| `.gitignore` 추적 방해 | 없음. `git check-ignore` 로 확인 |

## 8. 검증 결과 (변경 영향 범위 중심)

| 검증 | 결과 |
|---|---|
| 추적 파일 수 | master `75fcd1e0` 2,128 → 작업 브랜치 2,132 (+4: 정책 2, R01 결과 보고서 1, R01 대응표 CSV 1) |
| 이동 전후 | 75건 전부 `R100`, 누락 0 |
| Markdown 상대 링크 | 문서 492, 링크 34 (P04 수정 후). 깨짐 0 |
| 삭제 파일 | 없음 (`git rm` 0건) |
| ZIP 무결성 | `unzip -t` 정상 (FONT-02-R05 대상. 원본 미수정) |
| 관련 스크립트 · 테스트 | 코드 변경 없음. 실행 필요 테스트 없음 |
| 게임 기능 · 리소스 · 밸런스 데이터 미변경 | 확인. 변경 파일은 `.docs/`, `CLAUDE.md`, `TEST.md` 뿐 |
| 최종 공식 전체 검증 (`verify_all.sh`) | 병합 절차에서 실행 (`DOC-CLEANUP-01-R01-MERGE` 6절) |

## 9. 병행 업무 영향

| 항목 | 결과 |
|---|---|
| AUGMENT-BALANCE-01 · ITEM-ASSET-01 · BALANCE-POLICY-01-AUDIT | 코드 · 밸런스 데이터 미변경. 정책 파일만 추가. 범위 침범 없음 |
| 진행 중 업무의 보고서 경로 | 75건이 `reports/<업무ID>/` 로 이동. 파일명으로만 참조하는 문서는 영향 없음. 경로를 기록한 문서는 P04 기준으로 확인함 |
| 기존 승인 이력 | 보고서 내용 · 파일명 변경 없음 |

## 10. 미해결 사항 및 잔여 위험

| 번호 | 항목 | 상태 |
|---|---|---|
| 1 | `FONT-02-R05` 매니페스트가 기재한 파일 (실행 파일 2, TTF 2, 라이선스 1) 이 ZIP 에 없음 | 잔여 위험. 원본 기록은 유지. 필요 시 별도 업무에서 원본 자료 확보 |
| 2 | 요약 쌍 `summary-beginner-0.15.10.md` ↔ `0.15.11.md` 의 정본 여부 | 대표 확인 필요. 현재 둘 다 보존 |
| 3 | 과거 감사 기록의 옛 경로 표기 | 변경하지 않음 (감사 기록) |
