# CREDIT-TEXT-FIX-01: 크레딧 한글 줄바꿈 개선 (2026-12-26)

**"포 / 인트", "열정 / 의 조각" 수정 완료.** master 병합 안 함 (별도 승인 필요).

## 1. 착수 · 버전

| 항목 | 값 |
|---|---|
| 착수 master | `61a2b75f` (0.45.19), 병행 업무 없음 |
| 작업 브랜치 | `claude/awesome-ride-g0zjt1` (FEEL-01-MERGE 보고서 · 검증 로그 `15f3c3b6` 보존 위에 작업) |
| 작업 SHA | 이 보고서가 담긴 커밋 (제출 메시지에 기재) |
| 버전 | 0.45.20 (제품 수정, 패치) |

## 2. 원인

| 조사 항목 | 결과 |
|---|---|
| 표시 코드 | `scripts/ending/ending.gd` 의 `_build_credits` (씬 배치 없이 코드로 만든 `Label`) |
| 폭 · 글자 | 패널 360 (라벨 328, 1280x720 기준), 24pt, `AUTOWRAP_WORD_SMART` |
| 문구의 강제 줄바꿈 | 없음 (줄마다 `\n` 으로만 나눔) |
| 해상도 | 기준 해상도에서 배치 후 확대라 1920x1080 에서도 같은 자리에서 끊김 |
| **원인** | 줄바꿈 엔진이 한글은 **음절 사이 어디서나** 끊을 수 있는 것으로 본다. 언어 설정 `ko@lw=keepall` 로는 바뀌지 않았다 |

## 3. 수정

| 파일 | 내용 |
|---|---|
| `scripts/ending/ending.gd` | `keep_words()`: 화면에 넣을 때 낱말 안 글자 사이에 보이지 않는 연결 문자 (U+2060). `_credits_text()` 내용은 그대로 |
| `tests/unit/test_credit_wrap.gd` (신규), `tests/run_tests.gd` | 검증 2건 |
| `tests/integration/test_settle_failure_flow.gd` | "이전 정산이 남지 않음" 검사가 연결 문자를 뺀 글자로 비교하게 수정 (그대로 두면 항상 통과하게 되는 것을 막음) |
| 기획서 · `project.godot` · TEST.md · 원장 비고 | 버전 · 기록 |

글자 크기 · 패널 폭 · 전역 글꼴 · 다른 UI 는 바꾸지 않았다. 크레딧 라벨을 쓰는 클리어 · 게임오버 · 진엔딩 크레딧에 모두 적용된다.

## 4. 확인

| # | 항목 | 결과 |
|---|---|---|
| 1 | 문제 재현 | 수정 전 코드에서 같은 줄바꿈 재현, 신규 테스트 FAIL |
| 2 · 3 | 포인트 · 열정의 조각 | 낱말 단위로 넘어감 (`shots/compare_base.png`) |
| 4 · 5 | 9자리 수치 · 조각 5개 | 잘림 · 겹침 · 이탈 없음 (`shots/compare_long.png`). 한 줄보다 긴 낱말은 패널 안에서 글자 단위로 끊김 |
| 6 | 지원 언어 | **한국어만 지원** (번역 파일 없음, fallback `ko`). 영문 · 숫자 낱말의 줄바꿈 방식은 같음. 다른 언어 화면은 대상 없음 |
| 7 | 속도 · 시간 | 아래 표: 전후 같음 |
| 8 | 정산 내용 · 계산 | 연결 문자를 빼면 같은 글자. 계산 코드 변경 없음 |
| 9 · 10 | 전후 비교 · 영상 | `shots/`, `video/before.mp4` · `after.mp4` (진엔딩 후반부 전체) |

| 같은 조건 (전 = 후) | 재생 | 라벨 높이 · 줄 수 | 속도 |
|---|---|---|---|
| 기본 정산 | 52.0초 | 772 · 25줄 | 29.46 px/s |
| 긴 정산 | 52.0초 | 834 · 27줄 | 30.65 px/s |

속도 계산식은 그대로다. 문구에 따라 줄 수가 한 줄 늘어나는 조합이 있으면 그만큼 이동 거리가 늘어 속도가 약간 달라질 수 있다 (위 두 조건에서는 없었다).

띄어쓰기에서는 여전히 줄이 바뀐다. 조각이 5개면 "비밀의 / 조각" 처럼 이름이 두 줄에 걸칠 수 있다.

## 5. 테스트

`TEST_ONLY=<이름> tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd` (결과 `logs/tests.txt`)

| 필터 | 결과 |
|---|---|
| credit_wrap · run_stats · settle_failure_flow | PASS |
| test_ending · true_ending · epilogue · codex | PASS |
| 공식 전체 검증 | NOT RUN (master 병합 직전 실행) |

## 6. RQA-0468

줄바꿈 증빙만 추가했다. 실제 가독성 체감 · 연출 적합성 평가가 남아 **출시 전 사용성 평가 이관 · 잔여 유지**. 집계 변동 없음 (AI 27 · 대표 77 · 전체 104).

## 7. 미검증

Windows 실제 PC, 배포 빌드, 사람의 가독성 체감. 화면은 Xvfb 1920x1080 (영상은 가로 960 압축, 크레딧의 SP · 조각은 예시 값).

## 8. 병합 시도 1차: 실패 (2026-12-26)

| 항목 | 내용 |
|---|---|
| 검증 SHA | `0b67c3ef` · `tools/ship.sh --master` |
| 결과 | 일반 회귀 1219건 중 1건 FAIL, 뒤 단계 미실행, master 미반영 |
| 실패 | `test_debug_ending_entry::test_clear_source_shows_credits_and_gameover_does_not`: gameover credits include the settlement lines |
| 원인 | 이번 수정의 연결 문자 때문에 글자 비교가 어긋남. 관련 테스트를 고를 때 이 파일을 빠뜨렸다 |
| 조치 | 해당 비교만 연결 문자를 빼고 하도록 수정 (검사 내용 동일, 제품 코드 변경 없음). 재병합은 승인 대기 |
