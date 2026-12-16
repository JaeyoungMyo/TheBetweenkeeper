# FONT-02 기술 검증 (Claude 담당)

- 기준: FONT-01, HEAD 566ab273b041cb9bcc1e1ce2fa57832c1429df77
- 확인 환경: Godot 4.7.2-stable (official), 렌더러 Compatibility, Linux 컨테이너, Xvfb
- 확인 방법: 엔진 런타임 스크립트 (ThemeDB.fallback_font 조회), 바이너리 문자열 검색, fontconfig 조회, 실제 캡처
- 범위 밖: 라이선스 원문 검증 (세린 담당 FONT-02_License_Review.md), Windows 실기 (미실행)

## 1. 엔진 내장 폰트

| 항목 | 확인 결과 | 구분 |
|---|---|---|
| 기본 폰트 명칭 | `Open Sans SemiBold` (FontFile). `ThemeDB.fallback_font` 과 `Label` 기본 `font` 가 같은 객체 | **확인** (런타임 조회) |
| 엔진 내장 근거 | 엔진 바이너리에 "Open Sans font", "2020, The Open Sans Project Authors" 문자열 존재. Godot 소스의 `thirdparty/fonts/OpenSans*.woff2` 경로 | **확인** (바이너리 문자열). 파일 원본은 이 컨테이너에 없음 |
| 라이선스 | Open Sans 는 SIL Open Font License 1.1 로 배포되는 것으로 알려져 있음 | **추정** (원문 대조 필요, FONT-02 공식 검증 대상) |
| 한글 글리프 | `has_char(0xAC00)` (가) = **false**, `has_char(0x41)` (A) = true | **확인** |
| 영문 · 숫자 · 기호 | 기본 폰트로 표시됨 (캡처 c10 확인) | **확인** |
| 굵기 파일 | Open Sans 기본 Regular 가 아니라 SemiBold 가 기본. 굵은 변형은 FontVariation embolden 으로만 흉내 (main_menu_row.gd) | **확인** |

결론: 엔진 기본 폰트는 **한글을 담고 있지 않다.** 게임 화면의 한글은 전부 시스템 폴백 폰트가 그린다.

## 2. 캡처 환경의 한글 폴백

| 항목 | 확인 결과 | 구분 |
|---|---|---|
| fontconfig 기본 한글 폰트 | `fc-match :lang=ko` → `WenQuanYi Zen Hei` (`/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc`) | **확인** (fontconfig 조회) |
| 실제 캡처에 쓰인 폰트 | 캡처 글자 모양은 WenQuanYi 보다 Noto 계열 고딕에 가까워 보임. Godot 이 어떤 파일을 골랐는지 직접 기록하지 못함 | **추정 · 미확인** |
| 굵은 한글 | 튜토리얼 대화창의 굵은 "Ctrl + 클릭" 등은 한글 굵은 글꼴로 표시됨. 굵은 파일을 어디서 가져왔는지 미확인 | **확인** (화면), 출처 **미확인** |
| 다른 PC (Windows · macOS) 동작 | 조사 안 함. 실기 미실행 | **미확인** |

결론: 현재 한글 표시는 **이 컨테이너의 시스템 폰트에 의존**한다. 배포 PC 에서 같은 글꼴이 나온다는 근거가 없다. 한글 전용 폰트 파일을 게임에 넣거나 Theme 기본 폰트로 지정하기 전까지 글꼴은 정해지지 않은 상태다.

## 3. 기술적 제약 (폰트 후보 적용 시 확인할 것)

| 항목 | 현황 | 적용 시 주의 |
|---|---|---|
| 폰트 리소스 연결 방식 | 저장소에 Theme · FontFile 없음. 코드가 `add_theme_font_size_override` 만 사용 | 기본 Theme 리소스 (project.godot 또는 신규 .tres) 로 한 번에 지정 가능 |
| 자동 축소 로직 | `main_menu_row.gd`, `skill_panel.gd:580-586`, `augment_offer_card.gd:79-84` 가 `get_theme_font("font")` 로 폭을 재고 크기를 줄임 | 폰트를 바꾸면 폭 계산이 자동으로 따라감. 축소 하한 (1, 13 등) 재확인 |
| 외곽선 | outline_size 5 · 6 (4곳) | 외곽선 두께는 폰트와 독립. 시안에서 같이 비교 |
| 혼합 영문 · 한글 | c12 캡처에서 영문과 한글이 한 줄에 섞여도 정상 정렬 | 기본 폰트에 한글이 없어 한글 글자 폭은 폴백 기준. 후보 폰트가 한글을 모두 담으면 폭이 바뀜 |
| 숫자 · 타이머 | c13 캡처 (`00:59`, `12초`) 정상 | 등폭 숫자 필요 여부는 아트 판단 |
| 작은 글자 | c14 13px 캡처 가독성 낮음 (스트레스 샘플) | 후보 폰트 시안에서 13px 판독성 비교 필요 |

## 4. 후보 폰트 기술 검증 (세린 목록)

이 저장소에는 후보 폰트 파일이 없다. 후보 (메이플스토리체, 프리텐다드, 던파 비트비트체 V2, 갈무리, 온글잎 의연체) 의 파일 · 굵기 · 글리프 범위는 세린 담당 FONT-02_License_Review.md 와 파일 확보 후 검증한다. 이번 단계에서 후보를 다운로드하거나 적용하지 않았다.

| 검증 항목 | 상태 |
|---|---|
| 한글 · 영문 · 숫자 · 기호 글리프 | 미확인 (파일 미확보) |
| 굵기 파일 수 | 미확인 |
| Godot 임포트 (ttf · otf · woff2) | 미확인 |

## 5. 확인된 제한

- 엔진 기본 폰트는 한글을 담고 있지 않아, 한글을 쓰는 게임은 **반드시 한글 폰트를 별도로 지정해야 한다** (현재는 시스템 폴백에 의존).
- 현재 기준 "폰트 적용" 은 0건이다. 후보 적용은 FONT-03 승인 이후에만 한다.
