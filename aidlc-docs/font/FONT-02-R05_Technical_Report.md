# FONT-02-R05 메이플스토리체 원본 외부 동봉 기술 검증

- 기준: 대표 결재 (원본 TTF 외부 동봉 방식 승인), 아트 디렉터 설백 R05 승인 전달
- 작성: 개발 담당 Claude, 2026-12-16
- 작업 브랜치: claude/pensive-goldberg-ygj9ma
- 검증 환경: Linux, Godot 4.7.2 stable, Compatibility, Xvfb 1280x720. **Windows 실기 미실행. Steam 배포 미실행**
- 검증 방식: 격리 프로젝트에서 검증 빌드 생성. 제품 저장소 코드, UI, 리소스, 타이틀 로고 변경 없음
- 결과: **외부 원본 로딩 방식은 Linux 빌드에서 동작 확인. 최종 게이트는 보류**

## 1. 승인 범위 대비 결과

| 요청 항목 | 결과 | 구분 |
|---|---|---|
| 원본 TTF 두 개를 `fonts/Maplestory/` 에 바이트 그대로 유지 | 빌드 전후 SHA256 일치 (3절) | 확인 |
| 실제 원본 파일명 유지 | `Maplestory Bold.ttf`, `Maplestory Light.ttf` | 확인 |
| 실행 파일 기준 경로로 외부 원본 로딩 | 작업 디렉터리를 `/tmp` 로 바꿔 실행해도 로드됨 | 확인 (Linux) |
| 작업 디렉터리 의존 금지 | 위 실행으로 확인 | 확인 (Linux) |
| 굵기 구분 | Bold 700, Light 300 로드, 샘플에서 굵기 차이 확인 | 확인 |
| 한글 · 영문 · 숫자 표시 | 샘플 행에서 모두 Maplestory 글리프로 표시 (한글 11172 포함) | 확인 |
| 원본 누락 시 오류 안내 및 안전한 대체 | 로그에 `MISSING_ORIGINAL` 기록, 게임은 계속 진행. **오류 안내 UI 는 없음. 기본 폰트로 조용히 대체됨** | **미충족** (구현 필요) |
| 저작권 안내 전문 동봉 | `licenses/Maplestory_License.txt` 는 11줄 **정책 전사본**이고 공식 저작권 안내 전문이 아님 | **미충족** |
| 패키지에 원본 외 변환 폰트 없음 | pck 에 원본 TTF 바이트 없음 (3절) | 확인 |
| Windows 실기 · Steam 검증 | 미실행 | 미실행 |
| 전체 게임 문자열 · 기호 · 폴백 · 13px 가독성 | 샘플 1장만 확인 (아래 4절) | 부분 |

## 2. 검증 빌드 구성

| 파일 | 위치 | 설명 |
|---|---|---|
| 실행 파일 · pck | 빌드 루트 | 검증용 `main.gd` 만 포함. 폰트 리소스 없음 |
| 원본 TTF | `fonts/Maplestory/` | 대표 ZIP 에서 그대로 복사 |
| 라이선스 텍스트 | `licenses/Maplestory_License.txt` | 정책 전사본 (전문 아님) |

## 3. 해시와 패키징 검사

| 항목 | 결과 |
|---|---|
| 원본 ZIP | 4aaa464d6d7a31d3f3d23dddeefada69064300087b5ea5ebc575952594b5755a |
| Bold 빌드 전후 | d57eaff48a793ff872a0f33bba2943d058d07c81ed64c68054858a287b85811a (일치) |
| Light 빌드 전후 | 6d51d8e576f77b01914095aa1f69f9d37c16d93fe940d748962867f218442ba9 (일치) |
| pck 크기 · 내용 | 3800 bytes. 원본 TTF 바이트 없음, `Maplestory` 문자열 없음 |
| 공식 서버 재다운로드 해시 대조 | **미실행** (R05 명시 미확보 상태) |

## 4. 화면 검증

- 증거: `FONT-02-R05_Visual_Evidence.zip` 의 `screens/r5_sheet.png`
- Bold 와 Light 행이 명확히 다른 굵기로 보임
- 13px 행은 **기본 폰트**로 그린 비교용이라 Maplestory 검증이 아님
- 이 샘플은 전체 UI 가 아님. 실제 화면, 긴 아이템명, 자동 축소, 숫자 타이머, 외곽선 영향은 **미확인**

## 5. 기호 누락 (앞선 검사 결과)

Maplestory 에 없는 게임 사용 기호: `✔ ✦ ➜ ↳ –`. 실제 게임 화면에서 이 기호가 쓰이는 위치는 FONT-02-R01 과 같다 (완료 표시, 증강 계열 기호). 폴백 명칭이 확정되지 않아 **폴백 결과는 미확인**.

## 6. 미충족 항목과 제품 구현 필요 사항

| No | 항목 | 필요 조치 | 담당 |
|---|---|---|---|
| I-1 | 원본 누락 시 오류 안내 | 제품 코드에 경고 표시. 시스템 폴백으로 성공 처리 금지 | 개발 (대표 승인 후 제품 반영) |
| I-2 | 저작권 안내 전문 | 공식 전문 확보 후 `licenses/` 교체 | 설백 / 앵보 |
| I-3 | 공식 서버 해시 대조 | 공식 배포본 SHA256 기록 | 대표 또는 설백 |
| I-4 | Windows 실기 | Windows 에서 외부 로딩 · 굵기 · 한글 확인 | 담당자 지정 필요 |
| I-5 | Steam 배포 구조 | 패키지 구조 · 설치 후 해시 확인 | 담당자 지정 필요 |
| I-6 | 전체 문자열 · 기호 · 폴백 · 13px | 실제 화면 캡처 세트 | 개발 |

## 7. 재현 방법

1. 검증 프로젝트: `evidence/src/` (main.gd, main.tscn, project.godot, export_presets.cfg)
2. `godot --headless --path <프로젝트> --export-release "Linux" <빌드 경로>/ms_r5_verify.x86_64`
3. 빌드 옆에 `fonts/Maplestory/` 와 `licenses/` 를 대표 ZIP 기준으로 배치
4. 다른 폴더에서 실행: `OUT=<폴더> xvfb-run -a -s "-screen 0 1280x720x24" <빌드>/ms_r5_verify.x86_64`
5. 로그에서 `LOAD_ERR 0` 과 `name=Maplestory` 확인. 폰트 폴더를 지우고 실행하면 `MISSING_ORIGINAL` 확인

## 8. 변경 파일과 브랜치

- 제품 저장소 변경: 없음
- 이번 산출물: `aidlc-docs/font/FONT-02-R05_Technical_Report.md`, `aidlc-docs/font/FONT-02-R05_Visual_Evidence.zip`, `aidlc-docs/audit.md`
- 브랜치: claude/pensive-goldberg-ygj9ma. master 병합 안 함 (승인 전)

## 9. 승인 범위 밖 (이번 보고서가 하지 않은 것)

- 최종 폰트 선정, 전체 UI 적용, FONT-03 본 시안 착수
- master 병합
