# DOC-CLEANUP-01 최종 보고서 — 프로젝트 문서 통합 및 구조 정비

| 항목 | 값 |
|---|---|
| 업무 ID | DOC-CLEANUP-01 |
| 작성일 | 2026-12-23 |
| 기준 SHA (착수 시 origin/master) | `dd81f41` |
| 게임 버전 | `0.42.4` (유지. 게임 기능 변경 없음) |
| 최종 작업 브랜치 SHA | `879ad34` (DOC-CLEANUP-01 검증 대상). R01 · 최종 보완 커밋 SHA 는 §12 참고 |
| 상태 | 1차 master 병합 완료 (`75fcd1e0`). R01 · 최종 보완 (§12) 은 `ship.sh --master` 검증 · 병합 결과에 따라 확정 (확정 결과는 병합 커밋 본문과 최종 응답에 기재) |
| 담당 · 승인 | 개발 Claude · 대표 재영 (승인 전 병합 없음) |

## 1. 조사 결과 (STEP01)

| 구분 | 수 |
|---|---:|
| 저장소 추적 파일 (착수 시) | 2,125 |
| Markdown (.md) | 487 |
| 문서성 텍스트 · CSV · 문서 JSON | 10 (`txt` 3, `csv` 3, 문서용 `layout.json` 3, 기획 `skill-tree.json` 1) |
| 흩어진 문서 폴더 | 루트 2 · `docs/` 4 폴더 · `aidlc-docs/` 15 폴더 |
| 게임 데이터 (문서 아님, 건드리지 않음) | `data/`, `assets/` 리소스 JSON · 도구 설정 JSON |
| 이동 대상 (문서 폴더 안 전체) | 603 (md 470 · png 103 · zip 11 · 스크립트 · 로그 · csv · json 등) |
| 이동 대상이 아닌 문서 (유지) | 17 md + 라이선스 · 에셋 README |

분류 결과: 이동 603 · 경로 수정 필요 9 · 기존 위치 유지 17 · 보존 필요 ZIP 11 · 중복 후보 0 (내용 동일 확인 없음, 이동만 수행).

## 2. 분류별 이동 대응표 (STEP02)

| 이전 경로 | 이후 경로 | 수 |
|---|---|---:|
| 루트 `아공간_관리인_최종_게임_기획서_Godot_개발명세서.md` | `.docs/design/` | 1 |
| 루트 `PROJECT_CONTROL.md` | `.docs/tasks/` | 1 |
| `docs/design/` | `.docs/design/` | 12 |
| `docs/qa/` | `.docs/qa/` | 19 |
| `docs/reports/` | `.docs/reports/` | 30 |
| `docs/skill27/` (적용 완료 스크립트 · 백업 포함) | `.docs/archive/skill27/` | 7 |
| `docs/ART_INDEX.md`, `docs/ART_TASK.md` | `.docs/art/` | 2 |
| `docs/.gdignore` | `.docs/.gdignore` | 1 |
| `aidlc-docs/balance/` | `.docs/balance/` | 269 |
| `aidlc-docs/construction/` | `.docs/architecture/construction/` | 57 |
| `aidlc-docs/inception/` | `.docs/design/inception/` | 19 |
| `aidlc-docs/layout/` | `.docs/design/layout/` | 24 |
| `aidlc-docs/ending/` | `.docs/design/ending/` | 5 |
| `aidlc-docs/tutorial/` | `.docs/design/tutorial/` | 1 |
| `aidlc-docs/verification/` | `.docs/qa/verification/` | 44 |
| `aidlc-docs/play/` | `.docs/qa/play/` | 12 |
| `aidlc-docs/review/` | `.docs/qa/review/` | 6 |
| `aidlc-docs/reports/` | `.docs/reports/aidlc/` | 47 |
| `aidlc-docs/operations/` | `.docs/release/operations/` | 2 |
| `aidlc-docs/font/` | `.docs/art/font/` | 33 |
| `aidlc-docs/sound/` | `.docs/audio/sound/` | 2 |
| `aidlc-docs/def/` | `.docs/tasks/def/` | 6 |
| `aidlc-docs/backlog/` | `.docs/tasks/backlog/` | 3 |
| **합계** | | **603** |

전체 대응표: [`DOC-CLEANUP-01_path_mapping.csv`](DOC-CLEANUP-01_path_mapping.csv) (이동 603행). 이동은 모두 `git mv` 로 수행해 Git 이력 추적이 된다 (`git status` 의 `R` 603건).

## 3. 신규 · 이동 · 수정 · 삭제 · 보존

| 구분 | 대상 | 비고 |
|---|---|---|
| 신규 | `.docs/README.md` | 공식 문서 색인 (DOC-POLICY-01 4번 항목 전부) |
| 신규 | `.docs/policies/DOC-POLICY-01.md` | 대표 제공 원문 보존 |
| 신규 | `.docs/tasks/DOC-CLEANUP-01/DOC-CLEANUP-01_instruction.md` | 업무 지시서 보존 |
| 신규 | `.docs/reports/DOC-CLEANUP-01/` (본 보고서, 대응표 CSV) | 공식 최종 보고서 경로 |
| 이동 | 603건 | 2절 참조 |
| 수정 | `CLAUDE.md` | DOC-POLICY-01 참조 절 추가, 기획서 · 밸런스 결과 경로 갱신. 기존 규칙 유지 |
| 수정 | 상대 링크 5건 (`PROJECT_CONTROL.md`, `TEST.md` 2 파일) | 이동 후 위치 기준으로 재계산 |
| 수정 | `TEST.md` 2줄 | 실행 예시 · 캡처 경로 (`DEBUG-DUNGEON-01`). 과거 감사 기록은 그대로 둠 |
| 수정 | `tools/bump_version.py` | 기획서 경로만 변경 (`.docs/design/`). 버전 올리기 동작 동일 |
| 수정 | `tools/balance/README.md`, `tools/balance/personas.json` (`_note` 문자열) | 밸런스 규칙 경로 |
| 수정 | `.gitignore` | `/docs/**` 제외 규칙 → `/.docs/**` |
| 수정 | `scripts/ui/main_menu.gd`, `scripts/storage/player_controller.gd` | 주석의 문서 경로만 변경 (실행 코드 없음) |
| 삭제 | 없음 | 빈 `docs/` 폴더만 제거 |
| 보존 (유지) | 17 md · 라이선스 · 에셋 README · ZIP 11 | 4절 · 5절 참조 |

## 4. 중복 문서 처리

| 대상 | 처리 | 근거 |
|---|---|---|
| 중복 후보 | 확인된 완전 중복 없음 | 같은 이름 · 같은 내용 파일 비교 없이 이동만 수행. 승인 이력이 다른 문서는 중복으로 보지 않음 |
| `reports/` 평면 구조 | 이동 후에도 평면 유지 (`aidlc/` 하위만 추가) | 업무 ID 하위 폴더 재배치는 파일 수가 많아 후속 작업으로 분리 |
| 과거 감사 기록의 옛 경로 표기 | 변경하지 않음 | 사실 기록 (DOC-CLEANUP-01 4절) |

## 5. 기존 위치 유지 문서와 사유

| 경로 | 사유 |
|---|---|
| `CLAUDE.md` | 도구가 루트에서 읽는 규칙 파일 |
| `TEST.md` | `tools/ship.sh`, `tools/bump_version.py` 가 루트 경로로 테스트 수 · 버전 갱신 |
| `aidlc-docs/code-map.md`, `aidlc-docs/.gdignore` | CLAUDE.md 토큰 절약 규칙의 지정 경로. `.gdignore` 는 Godot 제외 |
| `audio/LICENSE_NOTICE.md`, `fonts/Maplestory/LICENSE_NOTICE.md`, `assets/art/environment/floor/License.txt` | 외부 라이선스 고지 위치 |
| `audio/bgm/source/README.md`, `assets/art/**/README*.md` | 같은 폴더 에셋의 출처 · 배치 설명 |
| `tools/**/README.md`, `tools/coverage/PC_VERIFY.md` | 도구와 함께 두는 사용법 |
| `screenshots/**/REPORT.md` (5건) | 같은 폴더 캡처 PNG 를 상대 경로로 참조 |

## 6. 경로 참조 점검 및 영향 범위

| 점검 | 결과 |
|---|---|
| 코드 · 스크립트 · 테스트의 `docs/`, `aidlc-docs/` 경로 의존성 | 실행 경로 의존은 `bump_version.py`(기획서), `.gitignore`, 주석 2건. 테스트 코드 참조 없음 |
| `res://` 리소스 로드 중 문서 폴더 참조 | 없음 (`docs/` 는 원래도 `.gdignore` 로 제외) |
| Godot 가져오기 (`--import`) | 종료 코드 0. `.docs` 아래 `.gd` 가 스크립트로 잡히지 않음 |
| 상대 Markdown 링크 | 전체 490 md 중 링크 29건 검사. 깨짐 11건 중 10건은 이동 전부터 있던 문제 (아래 7절), 1건은 최종 보고서 링크로 이 파일 생성으로 해결 |
| 파일 수 대조 | 착수 2,125 = 현재 추적 2,125. 이동 603 중 누락 0 |
| 게임 리소스 · 데이터 · 밸런스 | 변경 없음. `data/`, `assets/` 리소스는 이동 대상 아님 |
| 배포 패키지 | `.docs/.gdignore` 로 Godot 제외. `export_presets.cfg` 는 `all_resources` + `fonts/Maplestory/*` 만 포함하므로 변경 불필요 |

## 7. STEP별 검증 결과

| 검증 | 실행 | 결과 |
|---|---|---|
| 이동 전 링크 기준선 | 487 md | 깨짐 10건 (`docs/ART_TASK.md` 의 옛 `art/` 경로, 이동 전부터 존재) |
| 이동 후 링크 | 490 md (보고서 포함) | 깨짐 10건 (위와 동일 원인). 신규 깨짐 0 |
| 관련 Godot 테스트 `TEST_ONLY=balance` | 밸런스 · 페르소나 단위 테스트 | `tests=18 failed=0` |
| Godot 가져오기 | `godot --headless --import` | 종료 0 |
| `tools/bump_version.py` | `py_compile` + 기획서 경로 존재 확인 | 통과 (실제 버전 올리기는 실행하지 않음) |
| `tools/tests/ship_gate_test.sh` | 미실행 | `ship.sh` 는 수정하지 않았으나, 게이트 시나리오 전체 확인은 병합 단계에서 수행 |

## 8. 최종 공식 전체 검증

| 항목 | 결과 |
|---|---|
| `tools/verify_all.sh` (일반 · 저장 안전 · 재시작 · 장면 체인) | 1차: 통과 (검증 대상 `879ad34`). 2차 (§12): 병합 절차에서 실행 |
| `tools/ship.sh --master` 병합 | 1차: 완료 (`75fcd1e0`). 2차 (§12): 병합 절차에서 실행 |
| 게임 기능 · 리소스 · 밸런스 데이터 변경 없음 | 확인 (`data/`, `assets/`, `scripts/` 실행 코드 변경 없음. 주석 2건만 변경) |

## 9. Claude Rules 및 공식 정책 반영

| 항목 | 결과 |
|---|---|
| DOC-POLICY-01 원문 보존 | 완료 (`.docs/policies/DOC-POLICY-01.md`) |
| CLAUDE.md 참조 절 추가 | 완료 (기존 규칙 유지) |
| AGENTS.md | 저장소에 없음. 해당 없음 |
| QA-POLICY-01 · BALANCE-POLICY-01 최신 승인 내용 반영 | **미반영.** 독립 정책 원문이 저장소에 없음 (QA-POLICY-01 은 `reports` 보고서와 CLAUDE.md 에 흔적만 있음). 원문 확인 후 `policies/` 에 추가 필요 |
| 오래된 문구 · 충돌 | CLAUDE.md 의 기존 규칙과 충돌 없음 |

## 10. 병행 작업 보호

| 항목 | 결과 |
|---|---|
| 작업 브랜치 | `claude/adoring-ritchie-yz2on2` 에서만 작업. master 직접 변경 없음 |
| 기존 미커밋 변경 | 착수 시 작업 트리 깨끗함 |
| 진행 업무 브랜치 침범 | 없음. 다른 브랜치 파일 미수정 |
| 착수 후 master 변동 | 착수 시점 `dd81f41` 기준. 병합 전 재확인 필요 |

## 11. 미해결 사항 및 병합 가능 여부

| 번호 | 미해결 사항 | 필요한 결정 |
|---|---|---|
| 1 | QA-POLICY-01 · BALANCE-POLICY-01 승인 원문 없음 | 원문 제공 또는 저장 위치 지정 |
| 2 | `aidlc-docs/aidlc-state.md` 가 저장소에 없음. `tools/ship.sh` · `bump_version.py` 가 이 파일을 갱신하려 함 | 파일 복구 또는 도구 경로 정리 결정 |
| 3 | ZIP 11개 (`art/font` 10, `qa/play` 1) 와 `.log` 1개가 저장소에 있음 (임시 산출물 가능성) | 보존 또는 저장소 밖 이관 결정. 이번 업무에서는 삭제하지 않음 |
| 4 | `reports/` 평면 구조 | 업무 ID 하위 폴더 재배치 (후속) |
| 5 | 과거 문서의 옛 경로 표기 (`aidlc-docs/...`, `docs/...`) | 감사 기록은 유지. 살아 있는 안내 문서만 필요 시 추가 수정 |
| 6 | 깨진 링크 10건 (`.docs/art/ART_TASK.md` 옛 `art/` 경로) | 이동 전부터 있던 문제. 별도 정리 |
| 7 | 작업 브랜치 SHA 기재 | 커밋 후 최종 응답에 기재 |

**병합 가능 여부:** 작업 브랜치 반영은 가능. master 병합은 아래 조건을 모두 충족한 뒤 진행한다.

1. 대표 승인
2. `tools/verify_all.sh` 전체 통과 (미실행)
3. `tools/ship.sh --master` 절차 (최신 master 재확인 포함)
4. 위 미해결 1~3번에 대한 결정

## 12. 후속 조정 (2026-12-23, 대표 지시)

대표가 `aidlc-docs/` 를 삭제했다. 이에 따라 다음을 조정했다 (새 문서는 찾지 않았고, 삭제된 문서는 복구하지 않았다).

| 구분 | 변경 | 비고 |
|---|---|---|
| 삭제 | `aidlc-docs/code-map.md`, `aidlc-docs/.gdignore` (Git 추적 제거) | 대표 지시. 이력은 Git 에 남음 |
| 도구 | `tools/ship.sh`, `tools/bump_version.py`: `aidlc-state.md` 갱신 제거 | 해당 파일이 저장소에 없었음 |
| 도구 | `tools/tests/ship_gate_test.sh`: 삭제된 폴더 · 파일 fixture 제거 | 게이트 시나리오 13/0 통과 |
| 도구 | `tools/mutation.py`, `tools/coverage/README.md`: 제외 경로 `aidlc-docs/` → `.docs/` | |
| 설정 | `.gitignore`: `/aidlc-docs/**` 규칙 제거 | |
| 규칙 | `CLAUDE.md`: 예외 목록 · 버전 · 테스트 수 · 코드 찾기 규칙에서 삭제된 경로 제거 | 기존 규칙 유지 |
| 생성기 | `.docs/balance/generate.py` 안내 경로 5곳 → `.docs/` | 기준 경로 계산은 자기 위치 기준이라 동작 불변 |

미해결 사항 2번 (`aidlc-state.md` 부재) 은 해소되었다. 미해결 5번 (`code-map` 경로) 은 해당 파일 삭제로 해소되었다.
과거 기록은 바꾸지 않았다: `TEST.md` 의 감사 기록 (159, 1518행), `screenshots/**/REPORT.md`, 생성 문서 본문.

## 12. R01 및 최종 보완 이력 (DOC-CLEANUP-01-R01-MERGE, 2026-12-24)

| 항목 | 내용 |
|---|---|
| 착수 기준 | origin/master `75fcd1e0`, 게임 버전 `0.42.4` (유지. 버전 상승 없음) |
| R01 작업 커밋 | `74ca7fae` (작업 브랜치). 결과 보고서: `.docs/tasks/DOC-CLEANUP-01/DOC-CLEANUP-01-R01_result.md` (정정 이력 C1~C9 포함) |
| 정책 등록 | QA-POLICY-01, BALANCE-POLICY-01 공식 등록. 전달용 재구성 문서임을 머리말에 명시 |

### 12.1 대표 승인 사항 처리 결과

| 안건 | 승인 | 처리 결과 |
|---|---|---|
| 1. 메인 배경 깨진 링크 | 1안 | `.docs/art/ART_TASK.md` 의 `art/main_bg/main_bg.png` → `../../assets/art/ui/main_menu/background/main_bg.png` 로 수정. 근거: `scripts/ui/main_menu.gd` 의 `ART = res://assets/art/ui/main_menu/` 와 `_texture("background/main_bg")`. 대상 존재 확인. 아트 리소스 미수정 |
| 2. ZIP 내부 검증용 실행 파일 제거 | 2안 | **제거 대상 없음.** `FONT-02-R05_Visual_Evidence.zip` 안에 `ms_r5_verify.x86_64` 가 없고, 저장소 전체와 다른 ZIP 에서도 찾지 못함. ZIP 은 수정하지 않음 |
| 3. 업무 ID 불명확 보고서 2건 | 1안 | `reports/aidlc/` 에 기존 위치 · 파일명 유지. 보존 예외로 처리. 색인에 사유 기록 |

### 12.2 ZIP 수정 전후 기록

| 항목 | 수정 전 | 수정 후 |
|---|---|---|
| 경로 | `.docs/art/font/FONT-02-R05_Visual_Evidence.zip` | 동일 (변경 없음) |
| 용량 | 57,536 bytes | 57,536 bytes |
| SHA256 | `fc46e053c775f46404da814ab058b6914f03356ccedb0b0225af82d64c84c203` | 동일 |
| 내부 파일 | 9개 (소스 4, 매니페스트 2, 로그 2, 캡처 1) | 동일 |
| 무결성 (`unzip -t`) | 정상 | 정상 |

- 매니페스트 `SHA256_build_manifest.txt` 는 과거 빌드 기록으로 원문 그대로 보존. 기재된 실행 파일 · `.pck` · TTF 2개 · 라이선스 1개는 ZIP 에 포함되어 있지 않음을 잔여 위험으로 기록.

### 12.3 나머지 검수 증빙 보존 확인

| 구분 | 수 | 상태 |
|---|---:|---|
| ZIP | 11 (내부 파일 153개) | 전부 보존 · 변경 없음 |
| 로그 | 1 | 보존 · 변경 없음 |
| 합계 | 90,565,308 bytes (10^6 기준 90.57 MB) | 로그 포함. ZIP 만 90.54 MB |

### 12.4 미분류 보고서 확인

| 파일 | 상태 |
|---|---|
| `reports/aidlc/마을_판매_문구_정리_최종보고서.md` | 위치 · 파일명 유지 (보존 예외) |
| `reports/aidlc/설정창_해상도_확인버튼_수정_결과보고서.md` | 위치 · 파일명 유지 (보존 예외) |

### 12.5 R01 보고서 기록 정정 내역

| 항목 | 정정 |
|---|---|
| FONT-02-R05 ZIP 내용 | 실행 파일 · 라이선스 원문이 ZIP 에 있다는 기록은 틀림. 실제 9개 파일 |
| ZIP 파일 수 · 캡처 수 | 실제 `unzip -Z1` 집계로 대체 (153개) |
| ZIP 합계 | 약 90.5 MB → 90,565,308 bytes (로그 포함) |
| 요약 쌍 버전 차이 | 본문은 동일 (`게임 0.15.10`). 차이는 파일명에만 있음 |
| 완전 동일 쌍의 참조 | 요약 쌍은 공식 문서 참조 없음. 매트릭스 쌍은 `comparison.md` · `comparison-5seeds.md` 가 각각 참조 |
| 추적 파일 수 | 2,128 → 2,132 (정책 2, R01 보고서 1, R01 CSV 1) |
| `main_bg` 링크 | 미해결 → 해소 |

### 12.6 문서 및 파일 집계

| 항목 | 값 |
|---|---|
| master `75fcd1e0` 추적 파일 | 2,128 |
| 작업 브랜치 R01 커밋 `74ca7fae` 추적 파일 | 2,132 |
| 이동 (`git mv`, R100) | DOC-CLEANUP-01 603건 + R01 75건 = 678건. 누락 0 |
| 신규 정책 · 결과 파일 | 정책 2 · DOC-CLEANUP-01 지시서 1 · R01 보고서 1 · R01 CSV 1 · 본 보고서 갱신 |
| 삭제 | 0건 (`git rm` 없음) |

### 12.7 변경 영향 범위 검증

| 검증 | 결과 |
|---|---|
| 승인 사항 P01~P03 처리 | 완료 (12.1) |
| Markdown 상대 링크 | 깨짐 0 (`ART_TASK.md` 포함). 신규 깨짐 0 |
| ZIP 무결성 · 해시 | 정상 · 동일 |
| 제거 대상 실행 파일 부재 | 확인 (ZIP · 저장소 전체) |
| 업무 ID 불명확 보고서 2건 미변경 | 확인 |
| 색인 · 정책 참조 | 정상 (`CLAUDE.md`, `.docs/README.md`) |
| 게임 기능 · 리소스 · 밸런스 데이터 미변경 | 확인. 변경 범위는 `.docs/`, `CLAUDE.md`, `TEST.md` |
| 임시 산출물 혼입 | 없음 |

### 12.8 공식 전체 검증 및 병합

| 항목 | 결과 |
|---|---|
| 검증 방식 | `tools/ship.sh --master` (최신 master 반영 → `tools/verify_all.sh` → 검증 SHA 기록 → fast-forward push) |
| 검증 대상 SHA | 2차 병합 직전 작업 브랜치 HEAD (본 보고서 커밋). 실제 값은 병합 커밋 본문 `검증 SHA` 로 기록됨 |
| `verify_all.sh` | 2차 병합 절차에서 실행. 결과는 최종 응답에 기재 |
| 최종 master SHA | 2차 병합 완료 후 `git ls-remote` 로 확인한 값을 최종 응답에 기재 |
| 우회 · 수동 병합 · 강제 push | 없음 |

### 12.9 미해결 사항 및 잔여 위험

| 번호 | 항목 | 상태 |
|---|---|---|
| 1 | `FONT-02-R05` 매니페스트가 기재한 실행 파일 · `.pck` · TTF 2 · 라이선스 1 이 ZIP 에 없음 | 잔여 위험. 원본 기록 유지. 필요 시 별도 업무 |
| 2 | 요약 쌍 `summary-beginner-0.15.10.md` ↔ `0.15.11.md` 의 정본 여부 | 대표 확인 필요. 둘 다 보존 |
| 3 | 과거 감사 기록의 옛 경로 표기 | 변경하지 않음 (감사 기록) |
| 4 | `reports/` 업무별 파일명 · 차수 체계 정비 | 이번 범위 밖 |
| 5 | REP-QA-REGISTER-01 | 별도 착수 지시 대기. 이번 업무에서 생성 · 이관 없음 |

### 12.10 최종 업무 종결 판정

| 종결 조건 | 상태 |
|---|---|
| 대표 승인 사항 3건 처리 | 완료 |
| 변경 영향 범위 검증 | 통과 (§12.7) |
| 공식 전체 검증 (`verify_all.sh`) | 2차 병합 절차에서 실행 |
| master 공식 병합 · push | 2차 병합 절차에서 실행 (1차: `75fcd1e0`) |
| 최종 완료 보고서 | 본 보고서 |

**판정: 2차 병합 (`ship.sh --master`) 이 검증을 통과하고 master 에 반영되면 DOC-CLEANUP-01 및 하위 R01 업무를 종결한다.** 검증이 실패하면 병합하지 않고 실패 사유를 보고한다. 대표 승인에 따른 보존 예외는 미완료 항목으로 집계하지 않는다. REP-QA-REGISTER-01 은 별도 착수 지시로 진행한다.
