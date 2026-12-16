# FONT-02-R01 후보 폰트 실물 검증 및 비교 시안 준비 (Claude 담당분)

- 기준: FONT-01 HEAD 566ab273b041cb9bcc1e1ce2fa57832c1429df77, FONT-02 기술 검증
- 작업 브랜치: claude/pensive-goldberg-ygj9ma
- 범위: 격리 환경 실물 검증, 기술 증거 수집, FONT-03 준비 샘플 1장. 제품 코드 · UI · 원화 · 폰트 리소스 변경 없음. master 병합 없음 (지시서)
- 실행 환경: Linux 컨테이너 (Godot 4.7.2 Compatibility, Xvfb). **Windows 실기 미실행**. 이 결과를 Windows 통과로 주장하지 않음
- 판정 게이트: 실물 검증이 끝난 후보는 Pretendard, Galmuri 두 개. 메이플스토리체, 던파 비트비트체 V2 는 파일 미확보로 게이트 미충족

## 1. 실물 검증 결과

| 항목 | 결과 | 구분 |
|---|---|---|
| Pretendard 실물 (공식 저장소 원본) | 확보. Regular · Bold OTF, 버전 1.309, SHA256 기록 | 확인 |
| Galmuri 실물 (공식 저장소 원본) | 확보. 11 · 11 Bold · 14 · 9 TTF, 버전 2.404 | 확인 |
| 메이플스토리체 | **미확보**. 배포처 차단 (6절) | 미확인 |
| 던파 비트비트체 V2 | **미확보**. 배포처 차단 | 미확인 |
| 의연체 | 지시에 따라 제외 | - |
| 공식 배포처 정책 원문 스냅샷 | 미확보. 저장소 LICENSE 로 대체 | 미확인 (세린 대조) |
| 파일명 · 버전 · SHA256 · 굵기 · cmap · fsType · name ID 1/2/5/6 · 라이선스 | 전부 기록 (analysis/analysis.json) | 확인 |

## 2. 엔진 내장 Open Sans 와 시스템 폴백

| 항목 | 결과 | 구분 |
|---|---|---|
| 엔진 내장 기본 폰트 | `Open Sans SemiBold` (FontFile 이름) | 확인 |
| 정확한 버전 | 엔진 바이너리에서 버전 문자열을 찾지 못함 (압축 저장으로 추정). 동봉 라이선스 텍스트도 바이너리 안에서 찾지 못함 | **미확인** |
| 한글 글리프 | 없음 (`has_char(0xAC00)` = false) | 확인 |
| 실제 시스템 폴백 명칭 | 런타임에서 Godot 이 실제 쓰는 파일명을 얻는 방법을 찾지 못함. fontconfig 기본은 `WenQuanYi Zen Hei` 로 조회됨 (추정) | **미확인** (확정 기준 미충족) |

## 3. 글리프 누락 검사

대상은 저장소 `scripts/ scenes/ data/ autoload/ art/ tools/` 의 185개 파일. 한글 음절 738종, 기타 비ASCII 21종이 쓰임.

| 폰트 | 한글 완성형 11172 | 자모 (현대 자모 대상) | ASCII 95 | 게임 사용 한글 738 누락 | 게임 사용 기타 21 누락 |
|---|---|---|---|---|---|
| Pretendard Regular | 11172 / 11172 | 53 / 350 | 95 / 95 | 0 | `─ ▦ ◈ ✔ ✦ ➜` (6종) |
| Pretendard Bold | 11172 / 11172 | 53 / 350 | 95 / 95 | 0 | 위와 동일 (6종) |
| Galmuri11 | 11172 / 11172 | 94 / 350 | 95 / 95 | 0 | `✔ ✦ ➜` (3종) |
| Galmuri14 | 11172 / 11172 | 94 / 350 | 95 / 95 | 0 | `↳ ✔ ✦ ➜` (4종) |

해석:
- 한글 음절은 Pretendard, Galmuri 모두 완성형 전부 포함. 현행 게임 문자열에는 자모 단독 사용이 없음 (0건)
- 기호 누락은 **폴백 필요**. 게임 위치: `✔` main_menu.gd:124, dungeon_ui.gd:456, settings/ui_text.gd:23 (완료 표시). `◈ ▦ ✦ ➜` augment_offer_card.gd:22 (증강 계열 기호). `─` save_service.gd:284 는 주석. `↳` debug_menu.gd:242 (디버그 메뉴)
- 지원 언어 외 문자 범위: 조사 미실시. 다국어 지원은 별도 기록 필요 (세린 목록)

## 4. 격리 Godot 검증

| 항목 | 결과 | 구분 |
|---|---|---|
| Godot import (OTF · TTF) | 성공. `FontFile` 로 로드, `get_font_name()` 이 Pretendard · Galmuri11 반환 | 확인 |
| 원본 보존 | 격리 프로젝트의 사본만 import. 원본 SHA 는 분석 기록과 대조 | 확인 |
| 라이선스 고지 | 격리 프로젝트의 fonts/ 에 라이선스 사본 동봉 | 확인 (격리) |
| 변환 · 서브셋 | 하지 않음 | 확인 |
| 시스템 폴백 차단 | Pretendard 는 프로젝트 한글을 모두 담아 한글은 폴백 없이 그려짐 (샘플 A, B-b 행). 기호 6종은 폴백 발생 가능 | 한글 확인, 기호 **미확인** (폴백 명칭 미확정) |
| 수정 금지 준수 | 수정 · 리네임 없음. Pretendard 는 Reserved Font Name 'Pretendard' 때문에 수정본 배포 금지 | 확인 |

## 5. FONT-03 준비 샘플 (본 시안 아님)

| 기호 | 구성 | 샘플 파일 | 상태 |
|---|---|---|---|
| O | 현행 (엔진 Open Sans + 시스템 폴백) | render/font_sheet_1280x720.png 1행 | 완료 |
| A | Pretendard Regular 단일 | 2행 | 완료 |
| B | Pretendard + 메이플스토리체 | - | **미실시** (파일 없음) |
| B-b | Pretendard Bold (참고, B 아님) | 3행 | 완료 |
| C-1 | Pretendard + 던파 비트비트체 V2 | - | **미실시** (파일 없음) |
| C-2 | Pretendard + Galmuri | - | **미실시** (Galmuri 단독 행만 4행에 있음, 쌍 조합 미구성) |

샘플 조건: 1280x720, 같은 문구, 22px, 같은 색 (#f5ecdc), 같은 배경. 크기 · 외곽선 조정은 별도 비교로 분리 (지시서 3절). 기존 타이틀 로고는 건드리지 않음.

## 6. 미확보 · 미실시 목록

| No | 항목 | 사유 |
|---|---|---|
| U-1 | 메이플스토리체 · 던파 비트비트체 V2 실물 | 공식 배포처 (maplestory.nexon.com, dnf.nexon.com) 가 네트워크 정책으로 차단됨. 허용 여부는 사용자 결정 사항 |
| U-2 | 공식 배포처 정책 원문 스냅샷 | 같은 이유. 저장소 LICENSE 로 대체 |
| U-3 | Open Sans 정확한 버전과 동봉 라이선스 | 바이너리에서 확인 불가 |
| U-4 | 실제 시스템 폴백 파일명 | 런타임 증거 확보 방법 미확정 |
| U-5 | Windows 실기 검증 | 미실행 |
| U-6 | 지원 언어 외 문자 범위 | 미실시 |
| U-7 | 기호 6종 폴백 시 실제 화면 | 폴백 명칭 미확정, 시안 미구성 |
| U-8 | FONT-01-R01 의 증강 · 정산 · 게임오버 · 요청 · 엔딩 진행 캡처 | 이번 라운드에서 재시도하지 않음 (FONT-01-R01 보고서 3절 기준 미확보 상태 유지) |
| U-9 | 13px 가독성, 자동 축소 하한, 숫자 폭, 외곽선 영향의 정량 기록 | 이번 라운드 미실시 |
| U-10 | 엔딩 제목 겹침 정상 경로 재현 (P-3) | 이번 라운드 미실시 |

## 7. 산출물

- `FONT-02-R01_Report.md` (이 문서)
- `FONT-02-R01_License_Evidence.md` (라이선스 원문 위치, 메타데이터, OFL 조건 표)
- `FONT-02-R01_Visual_Evidence.zip` (MANIFEST.md, licenses/, analysis/, render/)
- `FONT-01-R01_Report.md`, `FONT-01-R01_Visual_Evidence.zip` (이전 라운드, 그대로 유지)
- `FONT-02_Technical_Review.md` (이전 라운드, 그대로 유지)

## 8. 재현 방법

1. `git clone --depth 1 https://github.com/orioncactus/pretendard`, `git clone --depth 1 https://github.com/quiple/galmuri`
2. `pip install fonttools`, `python3 analysis/analyze.py <폰트 경로들> > analysis.json`
3. 격리 Godot 프로젝트에 폰트 복사 후 `godot --import`, `OUT=<폴더> xvfb-run -a -s "-screen 0 1280x720x24" godot --resolution 1280x720 --path <프로젝트> -s res://sheet.gd`

## 9. 다음 게이트

- 세린: `FONT-02_License_Review.md` 완성 (공식 원문 스냅샷, 메이플 · 던파 확보 시 포함)
- 차단 해소 (메이플 · 던파 배포처 허용) 후 U-1 재시도
- 게이트 충족 후 FONT-03 본 시안 착수 승인 요청 (중앙 총괄과 조율)
