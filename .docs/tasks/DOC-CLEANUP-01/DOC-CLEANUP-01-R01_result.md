# DOC-CLEANUP-01-R01 결과 보고서 — 프로젝트 문서 통합 후속 보완

| 항목 | 값 |
|---|---|
| 업무 ID | DOC-CLEANUP-01-R01 (DOC-CLEANUP-01 하위 보완) |
| 작성일 | 2026-12-24 |
| 착수 기준 SHA | `75fcd1e0` (origin/master, DOC-CLEANUP-01 병합 SHA) |
| 게임 버전 | `0.42.4` (유지. `project.godot` 변경 없음) |
| 작업 브랜치 | `claude/adoring-ritchie-yz2on2` (커밋 SHA 는 최종 응답에 기재) |
| 상태 | 작업 브랜치 반영 완료 · **master 병합 대기** (대표 승인 + `verify_all.sh` + `ship.sh --master`) |

## 1. 항목별 판정

| 항목 | 판정 | 요지 |
|---|---|---|
| P01 공통 정책 공식 등록 | **PASS** | QA-POLICY-01, BALANCE-POLICY-01 등록. CLAUDE.md · `.docs/README.md` 참조 추가 |
| P02 ZIP 및 로그 조사 | **PASS** | 12개 전부 조사. 보존 판정. 임시 산출물로 확정된 파일 없음 |
| P03 업무 ID별 보고서 재배치 | **PARTIAL** | 75건 재배치. 업무 ID 불명확 보고서 2건은 보존 (임의 배정 금지) |
| P04 경로 참조 및 깨진 링크 정비 | **PARTIAL** | 깨진 링크 10건 → 9건 수정, 1건 미해결 (대응 대상 불명확) |
| P05 중복 문서 전수 조사 | **PASS** | 해시 · 정규화 · 제목 기준 조사 완료. 정리 대상 0건 |
| P06 문서 색인 및 최종 정비 | **PASS** | `.docs/README.md` 갱신. REP-QA-REGISTER-01 는 생성하지 않음 |

## 2. P01 — 공통 정책 공식 등록

| 파일 | 내용 | 비고 |
|---|---|---|
| `.docs/policies/QA-POLICY-01.md` | 지시서 적용 규칙 1~9 | 승인 2026-12-23 대표 재영 |
| `.docs/policies/BALANCE-POLICY-01.md` | 지시서 적용 규칙 1~12 | 정책 등록만. 밸런스 코드 · 수치 변경 없음 |

- 지시서 원문의 "확인 가능한 내용을 전달용으로 정리한 것" 조건을 각 파일 머리말에 명시했다. 임의 조항은 추가하지 않았다.
- 충돌 점검: CLAUDE.md 의 `ship.sh` · `verify_all.sh` 규칙과 QA-POLICY-01 2~7번은 충돌하지 않았다. 정비 변경 없음.
- CLAUDE.md 문서 관리 절에 두 정책의 공식 참조 한 줄을 추가했다. 기존 규칙은 그대로 둠.

## 3. P02 — ZIP 및 로그 조사

모든 파일은 같은 폴더 또는 다른 공식 보고서가 이름으로 참조한다. 내부에 매니페스트 · 라이선스 · 검수 이미지가 있다.

| 경로 | 크기 | 내부 구성 (요약) | 관련 업무 · 참조 | 분류 | 처리 |
|---|---:|---|---|---|---|
| `art/font/FONT-01-R01_Visual_Evidence.zip` | 14.2 MB | 매니페스트, 화면 캡처 28 | FONT-01-R01_Report, FONT-02-R01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-01_Visual_Evidence.zip` | 7.3 MB | 매니페스트, 화면 캡처 10 | FONT-01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-02-R01_Visual_Evidence.zip` | 0.07 MB | 매니페스트, 라이선스 원문, 렌더 결과 13 | FONT-02-R01_Report | 라이선스 · 출처 증빙 | 보존 |
| `art/font/FONT-02-R05_Visual_Evidence.zip` | 0.06 MB | 격리 프로젝트 소스, 폰트 SHA256 목록, 라이선스 | FONT-02-R05_Technical_Report | 라이선스 · 제작 원본 | 보존 |
| `art/font/FONT-07-01_Visual_Evidence.zip` | 17.1 MB | 매니페스트, 캡처 30 | FONT-07-01_Report | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Check_Cards_Storage.zip` | 5.4 MB | 카드 · 보관 캡처 14 | FONT-07-03_Final_Report | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Final_Captures.zip` | 2.4 MB | 최종 캡처 8 | FONT-07-03_Final_Report, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Light_Captures.zip` | 24.8 MB | 전후 비교 캡처 28 | FONT-07-03_Final_Report, Node_Table, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Seeded_Augment.zip` | 2.8 MB | 증강 카드 before/after 9 | FONT-07-03_Final_Report, Node_Table, Review_Request | 공식 증빙 | 보존 |
| `art/font/FONT-07-03_Visual_Evidence.zip` | 14.6 MB | 매니페스트, 브랜치별 캡처 20 | FONT-07-03_Report | 공식 증빙 | 보존 |
| `qa/play/TUT-PLAY-01-ART-01_검수자료.zip` | 1.9 MB | README, 검수 이미지 8 | TUT-PLAY-01-02-R01 보고서 | 공식 검수 증빙 | 보존 |
| `architecture/construction/build-and-test/logs/test-run-2026-12-01.log` | 0.02 MB | 튜토리얼 · 테스트 실행 로그 (`PBT seed=20261124 tests=172 failed=0`) | build-and-test-summary, code-generation-plan, phase-check-construction | 실행 근거 로그 | 보존 |

**판단 보류 1건 (대표 결정 필요):** `FONT-02-R05_Visual_Evidence.zip` 안에 Godot 실행 파일 `ms_r5_verify.x86_64` (검증용 빌드) 가 들어 있다. 증빙 재현에 쓰이므로 보존했다. 빌드 산출물을 저장소에 두는 것이 적절한지는 대표 판단이 필요하다.

**정리 대상 0건.** 명백한 임시 산출물이라는 근거가 없어 아무것도 정리하지 않았다. 합계 약 90.5 MB. 보존 위치는 참조하는 보고서와 같은 폴더다. 텍스트로만 참조되므로 `attachments/` 로 옮기면 참조가 깨져 옮기지 않았다.

## 4. P03 — 업무 ID별 보고서 재배치

| 구분 | 건수 | 내용 |
|---|---:|---|
| 재배치 (`git mv`, 내용 동일 R100) | 75 | 업무 ID 접두어 기준. 하위 디렉토리 포함 |
| 유지 — DOC-CLEANUP-01 보고서 | 2 | 이미 정규 위치 (`reports/DOC-CLEANUP-01/`) |
| 유지 — 업무 ID 불명확 | 2 | `reports/aidlc/마을_판매_문구_정리_최종보고서.md`, `reports/aidlc/설정창_해상도_확인버튼_수정_결과보고서.md` |

업무 ID별 집계: PLAY-FIX-01 26 · MAP-LAYOUT-01 9 · ART-CLEANUP-01 7 · DEBUG-DUNGEON-01 6 · CODEX-01 5 · UI-LAYOUT-02 4 · PLAY-FIX-03 4 · EPILOGUE-01 3 · TUT-V3-01 3 · FRAGMENT-01 3 · END-01 2 · PLAY-FIX-02 2 · QA-POLICY-01 1 (합계 75).

- 파일명은 일괄 변경하지 않았다. 같은 업무의 여러 차수 보고서는 같은 디렉토리에 두고 차수 식별자를 그대로 유지했다.
- `DEBUG-DUNGEON-01` 은 이동 중 `DEBUG-DUNGEON-01/DEBUG-DUNGEON-01/` 로 중첩되어 한 단계 평탄화했다 (6건).
- 이동 대응표: [`DOC-CLEANUP-01-R01_path_mapping.csv`](DOC-CLEANUP-01-R01_path_mapping.csv) (75행, 실제 `git` rename 기준)
- 이동된 보고서를 가리키는 Markdown 링크는 없었다 (재작성 0건). 텍스트로 가리키던 `TEST.md` 의 DEBUG-DUNGEON-01 실행 · 캡처 경로 2줄을 새 위치로 고쳤다.
- `reports/aidlc/` 에는 업무 ID 불명확한 보고서 2건만 남았다.

## 5. P04 — 경로 참조 및 깨진 링크 정비

| # | 기존 링크 대상 | 처리 | 근거 |
|---|---|---|---|
| 1 | `art/ending/h01/cut_03.png` | **수정** → `assets/art/illustrations/ending/h01/cut_03.png` | 대상 존재. ART-CLEANUP-01 대응표 KEEP |
| 2 | `art/cat_guide/guide.png` | **수정** → `assets/art/characters/keeper/guide/guide.png` | 대응표 KEEP. 코드(`tutorial_guide_pose.gd`)가 같은 파일을 사용 |
| 3 | `art/main_bg/main_bg.png` | **미해결** (보존) | 대응표에 `art/main_bg/` 항목 없음. `art/main_menu/background/main_bg.png` 만 확인됨. 임의 연결 금지 |
| 4 | `art/ending/n00/cut_01.png` | **수정** → `assets/art/illustrations/ending/n00/cut_01.png` | 대응표 KEEP, 대상 존재 |
| 5 | `art/ending/n00/cut_02_special.png` | **수정** → `assets/art/illustrations/ending/n00/cut_02_special.png` | 대응표 KEEP, 대상 존재 |
| 6 | `art/ending/n00/cut_04_special.png` | **수정** → `assets/art/illustrations/ending/n00/cut_04_special.png` | 대응표 KEEP, 대상 존재 |
| 7 | `art/prologue/` | **수정** → `assets/art/illustrations/prologue/` | 대응표 (cut_01~03 이동 확인), 폴더 존재 |
| 8 | `art/ending/g00/` | **수정** → `assets/art/illustrations/ending/g00/` | 폴더 존재 |
| 9 | `art/ending/n00/` | **수정** → `assets/art/illustrations/ending/n00/` | 폴더 존재 |
| 10 | `art/ending/h01/` | **수정** → `assets/art/illustrations/ending/h01/` | 폴더 존재 |

- 수정 후 `.docs/art/ART_TASK.md` 깨진 링크는 1건 (#3, 미해결).
- 현재 안내 문서 (`CLAUDE.md`, `.docs/README.md`, `tools/**` 문서, `scripts`, `autoload`, `tests`, 도구 스크립트) 에서 구 경로 `docs/`, `aidlc-docs/` 는 남아 있지 않다.
- 과거 감사 기록 (`TEST.md` 감사 줄, 과거 보고서 본문, `screenshots/**/REPORT.md`) 은 변경하지 않았다.
- 신규 깨진 링크: 0건.

## 6. P05 — 중복 문서 전수 조사

| 단계 | 대상 | 결과 |
|---|---|---|
| 1. 파일 해시 완전 동일 | 문서성 파일 497 (md · txt · csv) | 4쌍 |
| 2. 공백 · 줄바꿈 무시 내용 비교 | 동일 대상 | 추가 0쌍 |
| 3. 제목 · 본문 기준 유사 후보 | 제목 동일 그룹 108 | 전부 시드 · 캠페인 · 버전이 다른 시리즈 문서. 중복 아님 |

완전 동일 4쌍 처리 (모두 **보존**):

| 쌍 | 판단 근거 |
|---|---|
| `balance/2026-12-10/summary-beginner-0.15.10.md` ↔ `…-0.15.11.md` | 게임 버전 표기가 다름 (0.15.10 vs 0.15.11). 버전 기록이 다른 문서는 중복으로 보지 않음. 각각 다른 문서가 참조 |
| `balance/2026-12-12/matrix-5seeds/A_master_*_s0.md` ↔ `balance/2026-12-12/matrix/A_master_*.md` (3쌍) | 실험 묶음이 다름 (5시드 실행 vs 단일 매트릭스). 각각 다른 문서가 참조. 기록의 출처가 다르므로 보존 |

- 정리 대상 0건. 완전 중복이라도 참조 · 버전 이력이 있으므로 원본 모두 보존한다는 규칙을 따랐다.
- 이전 보고서의 "중복 후보 0건"은 내용 비교를 하지 않은 결과였다. 이번 조사로 실제 비교를 수행했다.

## 7. P06 — 문서 색인 및 최종 정비

| 항목 | 결과 |
|---|---|
| `.docs/README.md` | 정책 3종 링크, 기획서 · 밸런스 기준, 디렉토리 목적, 보고서 업무 ID 탐색, 첨부 보존 기준, 기존 위치 유지 사유, 작성 규칙, 예정 경로, 미해결 사항 |
| REP-QA-REGISTER-01 | 생성 · 이관하지 않음. 예정 위치만 기재 |
| `.docs/.gdignore` | 유지 (Godot 제외 확인) |
| 배포 패키지 제외 | `.docs/` 는 `.gdignore` 로 Godot 제외. `export_presets.cfg` 는 `all_resources` + `fonts/Maplestory/*` 만 포함하므로 변경 불필요 |
| `.gitignore` 추적 방해 | 없음. `git check-ignore` 로 `.docs/README.md`, 보고서 경로가 무시되지 않음을 확인 |
| 도구 · 스크립트 문서 경로 의존성 | 검사. 구 경로 의존 없음 (P04 참고) |

## 8. 검증 결과 (변경 영향 범위 중심)

| 검증 | 결과 |
|---|---|
| 이동 전후 파일 수 | 추적 파일 HEAD 2,128 → 2,130 (증가 2 = 정책 문서 2). 이동 75건 전부 `R100`, 누락 0 |
| Markdown 상대 링크 | 문서 492, 링크 34. 깨짐 1 (미해결 #3). 신규 깨짐 0 |
| 삭제 파일 | 없음 (`git rm` 0건) |
| 중복 조사 결과 검증 | 해시 · 정규화 비교 재실행으로 확인 |
| 경로 참조 검증 | 활성 문서의 구 경로 0건. TEST.md 실행 경로 갱신 |
| 관련 스크립트 · 테스트 | 코드 변경 없음 (주석 · 스크립트 · 게임 파일 미변경). 실행 필요 테스트 없음. 이전 `TEST_ONLY=balance` 18/0 은 DOC-CLEANUP-01 시점 결과 |
| 게임 기능 · 리소스 · 밸런스 데이터 미변경 | 확인. 변경 파일은 `.docs/` 와 `CLAUDE.md`, `TEST.md` 뿐 |
| 최종 공식 전체 검증 (`verify_all.sh`) | **미실행.** master 병합 직전 실행 대상 |
| `ship.sh --master` | **미실시.** 대표 승인 후 진행 |

변경 파일 범위: `.docs/` (신규 · 이동 · 수정), `CLAUDE.md` (정책 참조 1줄), `TEST.md` (DEBUG-DUNGEON-01 경로 2줄).

## 9. 병행 업무 영향

| 항목 | 결과 |
|---|---|
| AUGMENT-BALANCE-01 · ITEM-ASSET-01 · BALANCE-POLICY-01-AUDIT | 코드 · 밸런스 데이터 미변경. 정책 파일만 추가. 범위 침범 없음 |
| 진행 중 업무의 보고서 경로 | 75건이 `reports/<업무ID>/` 로 이동. 보고서를 텍스트로 가리키는 다른 업무 문서는 파일명으로만 참조하므로 파일명이 같으면 영향 없음. 경로 기록을 가진 문서는 P04 기준으로 확인함 |
| 기존 approval 이력 | 보고서 내용 · 파일명 변경 없음 |

## 10. 미해결 사항 및 대표 결정 필요 항목

| 번호 | 항목 | 필요한 결정 |
|---|---|---|
| 1 | `art/main_bg/main_bg.png` 링크 (ART_TASK.md) | 대응 대상 확인 또는 링크 제거. 현재 보존 |
| 2 | `FONT-02-R05_Visual_Evidence.zip` 안의 검증용 실행 파일 (`ms_r5_verify.x86_64`) | 증빙으로 계속 보존할지, 제거할지 |
| 3 | 업무 ID 없는 보고서 2건 (`reports/aidlc/` 한글 파일명) | 업무 ID 지정 여부 |
| 4 | 과거 감사 기록의 옛 경로 표기 | 변경하지 않음 (감사 기록) |
| 5 | DOC-CLEANUP-01 최종 보고서 R01 이력 반영 | master 병합 완료 후 반영 |

## 11. master 병합 가능 여부

| 조건 | 상태 |
|---|---|
| 작업 브랜치 반영 | 완료 (커밋 · push) |
| 대표 승인 | **대기** |
| `tools/verify_all.sh` 전체 검증 | **미실행** |
| `tools/ship.sh --master` | **미실시** |

**판정:** 작업 브랜치 반영은 완료. master 병합은 대표 승인과 공식 전체 검증 이후 진행한다.
