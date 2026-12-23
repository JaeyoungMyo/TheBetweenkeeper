# 공식 문서 색인 (.docs/)

- 정책: [DOC-POLICY-01](policies/DOC-POLICY-01.md) (문서 관리 원칙의 단일 원본)
- 최근 정비: [DOC-CLEANUP-01 지시서](tasks/DOC-CLEANUP-01/DOC-CLEANUP-01_instruction.md) · [최종 보고서](reports/DOC-CLEANUP-01/DOC-CLEANUP-01_final_report.md) · [이동 대응표](reports/DOC-CLEANUP-01/DOC-CLEANUP-01_path_mapping.csv)

## 1. 디렉토리별 목적

| 디렉토리 | 목적 | 주요 내용 |
|---|---|---|
| `policies/` | 공통 개발 · QA · 밸런스 정책 | DOC-POLICY-01 |
| `design/` | 게임 기획 및 시스템 설계 | 공식 기획서, 메인 메뉴 · 스킬 책 설계, inception 요구사항 · 스토리, 엔딩 · 튜토리얼 · 레이아웃 설계 |
| `architecture/` | 기술 설계 및 코드 구조 | construction (빌드 · 테스트 로그 포함) |
| `balance/` | 밸런스 · 페르소나 · 시뮬레이션 | 날짜별 밸런스 결과, BAL 보고서, 페르소나 규칙 |
| `art/` | 아트 및 에셋 제작 기준 | ART_INDEX · ART_TASK, 폰트 설계 · 검증 자료 |
| `audio/` | 음악 및 효과음 설계 | 사운드 수정 · 검증 보고서 |
| `qa/` | 테스트 계획 · 검수 기준 · 보존 결과 | verification, play, review, 수동 검증 근거 |
| `tasks/` | 업무 지시서 및 진행 기록 | PROJECT_CONTROL, DEF 시리즈, 백로그, DOC-CLEANUP-01 지시서 |
| `reports/` | 최종 완료 보고서 · 업무별 보고서 | 업무 ID 보고서 (평면), `aidlc/` 에 AIDLC 시절 보고서 |
| `release/` | 배포 · 출시 · 라이선스 증빙 | deployment · performance 문서 |
| `archive/` | 대체 · 폐기된 과거 문서 | skill27 (적용 완료된 1회성 스크립트와 백업) |

규칙상 `.docs/` 는 Godot 가 읽지 않도록 `.docs/.gdignore` 로 제외된다. 게임 리소스가 아니므로 배포 패키지에 들어가지 않는다.

## 2. 진행 업무 및 최종 보고서 찾기

- 현재 중앙 현황: [`tasks/PROJECT_CONTROL.md`](tasks/PROJECT_CONTROL.md)
- 업무별 최종 보고서: `reports/` 아래 `<업무ID>_..._보고서.md` 파일 이름으로 찾는다 (업무 ID 접두어로 정렬됨)
- AIDLC 시절 보고서: `reports/aidlc/`
- 밸런스 결과: `balance/<날짜>/`
- 문서 ID 검색: 저장소에서 업무 ID (예: `DOC-CLEANUP-01`) 로 검색한다

## 3. 공식 기획서 · 정책 링크

- 공식 게임 기획서 (개발 명세 포함): [아공간_관리인_최종_게임_기획서_Godot_개발명세서.md](design/아공간_관리인_최종_게임_기획서_Godot_개발명세서.md)
- 문서 관리 정책: [DOC-POLICY-01](policies/DOC-POLICY-01.md)
- 밸런스 정책 (페르소나 규칙): [persona-rules.md](balance/persona-rules.md)
- QA-POLICY-01 · BALANCE-POLICY-01 원문: 아래 "미해결 사항" 참고

## 4. 기존 위치 유지 문서와 사유

| 경로 | 유지 사유 |
|---|---|
| `CLAUDE.md` | 개발 도구가 저장소 루트에서 읽는 규칙 파일 (DOC-POLICY-01 6절) |
| `TEST.md` | `tools/ship.sh`, `tools/bump_version.py` 가 루트 경로로 테스트 수 · 버전을 갱신 |
| `aidlc-docs/code-map.md`, `aidlc-docs/.gdignore` | CLAUDE.md 의 "토큰 절약 규칙" 이 이 경로를 지정. `.gdignore` 는 Godot 제외 설정 |
| `audio/LICENSE_NOTICE.md`, `fonts/Maplestory/LICENSE_NOTICE.md`, `assets/art/environment/floor/License.txt` | 외부 라이선스가 요구하는 고지 위치 |
| `audio/bgm/source/README.md`, `assets/art/**/README*.md` | 같은 폴더의 에셋과 함께 있어야 하는 출처 · 배치 설명 |
| `tools/**/README.md`, `tools/coverage/PC_VERIFY.md` | 도구 사용법은 도구와 함께 둔다 (`tools/balance/README.md` 등) |
| `screenshots/**/REPORT.md` | 같은 폴더의 캡처 PNG 를 상대 경로로 참조하므로 이동하면 증빙이 깨진다 |

## 5. 문서 작성 및 갱신 규칙

1. 새 문서를 만들기 전에 이 색인과 `git grep` 으로 같은 주제 문서가 있는지 확인한다.
2. 파일명은 영문 소문자 snake_case 를 기본으로 하고, 업무 ID · 정책 ID 는 기존 대문자 식별자를 유지한다.
3. 업무 문서에는 업무 ID, 작성일, 기준 버전 · SHA, 상태를 적는다.
4. 확정 · 제안 · 미검증 사항을 구분해서 적는다.
5. 기능을 바꾸면 해당 문서도 같이 고친다.
6. `final`, `final2`, `real_final` 같은 복사본을 만들지 않는다.
7. 감사 기록과 과거 승인 이력은 삭제하거나 임의로 고치지 않는다. 과거 기록의 옛 경로 표기도 그대로 둔다.
8. 임시 캡처 · 검수용 ZIP · 로그는 저장소 밖에 두는 것이 원칙이다.

## 6. 미해결 사항 (DOC-CLEANUP-01 기준)

- QA-POLICY-01 · BALANCE-POLICY-01 의 승인 원문은 독립 파일로 저장소에 없다. QA-POLICY-01 은 `qa/` 쪽 보고서와 CLAUDE.md 에만 흔적이 있다. 원문이 확정되면 `policies/` 에 추가한다.
- `aidlc-docs/aidlc-state.md` 가 저장소에 없다. `tools/ship.sh` · `tools/bump_version.py` 가 이 파일을 갱신하려 하므로 대표 확인이 필요하다.
- `.docs/` 안의 ZIP 11개 (`art/font`, `qa/play`) 와 `.log` 1개는 임시 산출물에 해당할 수 있으나 삭제하지 않았다. 대표 확인 후 처리한다.
- `reports/` 는 DOC-POLICY-01 의 `reports/<업무ID>/` 구조가 아니라 평면 구조다. 하위 디렉토리 정리는 후속 작업이다.
- 기존 깨진 상대 링크 10개: `art/ART_TASK.md` 가 옛 `art/` 경로를 가리킨다 (이동 전부터 있던 문제).
