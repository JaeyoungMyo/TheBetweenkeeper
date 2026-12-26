# UI-POPUP-01-STEP04-FIX-01 결과 (POP-QA-01)

| 항목 | 내용 |
|---|---|
| 대상 | 승인 구현 `74224b3b` (브랜치 HEAD 와 게임 코드 동일) |
| 판정 | **재현 안 됨 · 원인 미확인 · 판정 보류** (제품 결함인지 환경 문제인지 가르지 못함) |
| 수정 | 없음 (지시 §3: 원인 확인 전에는 바꾸지 않음) |
| 받지 못한 자료 | UI-POPUP-01-STEP04-CODEX-QA-01_deliverables.zip (REPORT.md · evidence/*). 대조하지 못함 |

## 1. 재현 시도 (POP-001, X11 화면 `import -window root` + 뷰포트)

| 조건 | 녹색 · 자홍색 화소 |
|---|---|
| 1920x1080x24, llvmpipe: 4회 반복 · 마우스 올림 | 0 |
| 화면 1280x720x24 | 0 |
| 화면 깊이 16 | 0 |
| 화면 2560x1440 | 0 |
| llvmpipe 1 스레드 (LP_NUM_THREADS=1) | 0 |
| softpipe 렌더러 | 0 |
| 창 6회 열고 닫은 뒤 | 0 |
| --single-window + LIBGL_ALWAYS_SOFTWARE=1 | 0 |
| OpenGL ES (opengl3_es) · 화면 깊이 8 | 실행 불가 (NOT RUN) |

| 환경 | 값 |
|---|---|
| 렌더러 | gl_compatibility, llvmpipe (LLVM 20.1.2), Mesa 25.2.8, Godot 4.7.2 |
| 검사 범위 | 팝업 영역 화소 (녹색: g 가 r · b 보다 25 초과, 자홍: r · b > 200 이고 g < 90) |
| 9개 팝업 뷰포트 캡처 | 별도 검사에서도 해당 화소 0 |

## 2. 원인 후보 (확인 안 됨, 적용 안 함)

| 후보 | 근거 | 확인 방법 |
|---|---|---|
| popup_frame.gd `_build_wood()` 의 `clip_children` | 호환 렌더러에서 별도 버퍼를 거치는 경로이고 버튼이 그 안에 그려짐 | 검수 환경에서 `clip.clip_children` 한 줄만 끄고 비교 |
| popup_style.gd `skin()` 의 3분할 그리기 | 버튼 주변이라는 증상 위치 | 같은 환경에서 `_sync` 만 건너뛰고 비교 |

## 3. 판정에 필요한 것

| 필요 | 내용 |
|---|---|
| 검수 ZIP | 특히 POP-001-X11.png · popupqa.gd · screen-repeat.log |
| 검수 환경 값 | Mesa · Godot 버전, xvfb-run 인자, 실행 명령 |
| Windows 실기 | NOT RUN |
