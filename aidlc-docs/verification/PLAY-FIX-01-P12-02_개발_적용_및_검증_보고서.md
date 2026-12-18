# PLAY-FIX-01-P12-02 영감 아이콘 개발 적용 및 검증 보고서

- 작성일: 2026-12-18
- 발신: 개발 담당 Claude
- 수신: 2팀 팀장 김진우 (지누)
- 상위 업무: PLAY-FIX-01-P12
- 선행 조사: PLAY-FIX-01-P12-01 (커밋 `cf20e3aaec1feea7f994a131477fcd750ffeeebf`)

## 1. 기준

| 항목 | 값 |
|---|---|
| 착수 기준 origin/master SHA | `6d6d8e1a883c3113853c2e7f2b62a57676b9b86b` |
| 착수 기준 게임 버전 | 0.19.30 |
| 작업 브랜치 | `claude/play-fix-01-p12` (master 에 없는 P12-01 조사 커밋을 포함) |
| 타 팀 변경 | 없음 (master 와 충돌 없음, 병합 불필요) |
| 최종 게임 버전 | **0.19.31** (패치: 도감 그림 누락 수정) |

## 2. 승인 자산

| 항목 | 값 |
|---|---|
| 파일 | `art/ui/magic_icon/icon_sp_random.png` |
| 원본 업로드 파일 | `15ad12c3-image.png` (사용자 첨부, 이름 `icon_sp_random1.png`) |
| 규격 | 256 × 256, 8-bit RGBA PNG |
| 투명 배경 | 확인 (네 모서리 알파 0, 전체 픽셀 중 약 28% 가 투명) |
| SHA256 | `52cc011b22ce3c51a494e47454ea1f8ad6c2a8a39bca5be73ca932da4b06633f` |
| 파일 크기 | 122,423 bytes |

- 원본 업로드 파일과 등록 파일의 SHA256 이 같다 (복사 무결성 확인).
- 규격 (256 × 256 RGBA, 투명 배경) 은 지시서 기준과 일치한다.

## 3. 변경 파일

| 파일 | 변경 내용 |
|---|---|
| `art/ui/magic_icon/icon_sp_random.png` | 신규 등록 (승인 자산) |
| `scripts/magic/magic_icon.gd` | `ICON_FILES` 에 `"sp_random": "icon_sp_random"` 한 줄 추가. 로딩 규칙 (`ICON_DIR + 이름 + ".png"`, `ResourceLoader.exists` 확인) 은 그대로 |
| `tests/unit/test_scroll_effects.gd` | 테스트 추가: `test_every_scroll_effect_has_icon_mapping_and_file` (주문서 전 효과의 매핑 존재 · 파일 존재 확인) |
| `project.godot` | `config/version` 0.19.30 → 0.19.31 |
| `아공간_관리인_최종_게임_기획서_Godot_개발명세서.md` | 머리말 · 변경 기록에 0.19.31 절 추가 (bump 도구) |
| `TEST.md` | 자동 테스트 수 갱신 (bump 도구) |
| `aidlc-docs/aidlc-state.md` | 자동 테스트 수 갱신 (bump 도구) |

- 변경하지 않은 것: 기존 자산 8종 (`icon_*.png`), 구형 정돈 자산 (`icon_shelf_sort.png`) 과 그 매핑 (보존), 주문서 효과 · 가중치 · 등장 확률, 지혜 (SP +3), 영감 (SP 1~10), 저장 구조, 도감 UI 디자인.
- `.import` 파일은 `.gitignore` 대상이라 커밋하지 않았다. 신규 PNG 는 로컬 `godot --headless --import` 로 import 한 뒤 테스트가 통과했다 (기존 아이콘과 같은 방식).

## 4. 전수 점검 (주문서 8종)

| 효과 ID | 이름 | 가중치 | 아이콘 매핑 | 아이콘 파일 | 판정 |
|---|---|---|---|---|---|
| speed_x2 | 질풍 | 23 | icon_speed_up | 있음 | 정상 |
| pickup_range_x2 | 날쌘 손 | 17 | icon_pickup_range | 있음 | 정상 |
| bag_light | 가벼운 짐 | 15 | icon_bag_light | 있음 | 정상 |
| floor_clear | 정리 | 5 | icon_floor_clear | 있음 | 정상 |
| sp_gain | 지혜 | 10 | icon_sp_gain | 있음 | 정상 |
| **sp_random** | **영감** | 20 | **icon_sp_random** | **있음 (신규)** | **정상 (적용)** |
| speed_half | 둔화 | 5 | icon_speed_down | 있음 | 정상 |
| slow_pickup | 무거운 손 | 5 | icon_pickup_down | 있음 | 정상 |

- 8종 전부 매핑과 파일이 있다. 가중치 합 100, 좋음 90 · 나쁨 10 을 유지한다.
- 구형 정돈 자산 (`icon_shelf_sort.png`, `ICON_FILES` 의 `shelf_sort`) 은 보존했다. 현재 효과 표에는 없다.

## 5. 검증 결과 (T 항목)

지시서 3절 기준.

| 항목 | 결과 | 근거 |
|---|---|---|
| 영감 아이콘 로딩 | 자동 통과 | 신규 회귀 테스트 (매핑 · `ResourceLoader.exists`) |
| 도감 해금 칸 · 상세 카드 그림 · 이름 · 설명 | **화면 캡처 확인** | Xvfb 에서 실제 도감 주문서 탭 렌더 (스크린샷 `P12-02-codex-scroll-got.png`). 칸 그림, 상세 카드 그림 · 「영감」 · 「주문서 · 좋은 효과」 · 「SP 1 ~ 10 무작위로 얻는다」 확인 |
| 미해금 「?」 표시 | **화면 캡처 확인** | 스크린샷 `P12-02-codex-scroll-locked.png` (0 / 8, 전 칸 「?」, 상세 「???」) |
| 도감 재진입 · 탭 전환 | 자동 테스트 통과 (부분) | `test_codex_screen.gd`. 실화면 미확인 |
| 주문서 8종 매핑 · 자산 로딩 점검 | 자동 테스트 통과 | 신규 회귀 테스트 + 정적 점검 (4절) |
| 영감 SP 1~10 · 가중치 20 | 자동 테스트 통과 | `test_scroll_effects.gd` 기존 테스트 |
| 기존 주문서 효과 회귀 | 자동 테스트 통과 | 전체 general 713 통과 |
| 영감 표시 경로 | 확인 | 도감 주문서 탭 (칸 · 상세 카드) 만 사용. 즉시 효과이므로 HUD 지속 표시는 추가하지 않음 |

## 6. 자동 테스트 결과

`tools/verify_all.sh` 전체 실행 (사전 `godot --headless --import` 수행):

| 단계 | 결과 |
|---|---|
| general (PBT 일반 회귀) | tests=713, failed=0 |
| save_safety | tests=91, failed=0 |
| probe (tmp · settle · post, 6 프로세스) | 전부 종료 코드 0 |
| scene_chain | tests=17, failed=0 |
| 종합 | **VERIFY OK** |

- 1차 실행 (import 전) 에서는 신규 테스트가 `ResourceLoader.exists` 실패로 1건 실패했다. 신규 PNG 를 Godot 가 import 하지 않은 상태였기 때문이며, import 후 재실행으로 통과했다. 코드 결함은 아니다.

## 7. 실제 화면 검증

- **Xvfb 가상 화면 캡처로 확인** (1280 × 720, opengl3, 소프트웨어 렌더). 임시 캡처 스크립트로 도감 주문서 탭을 두 상태로 찍었다.

| 상태 | 스크린샷 | 확인 내용 |
|---|---|---|
| 지혜 · 영감 · 질풍 해금 | `P12-02-codex-scroll-got.png` | 주문서 3 / 8, 영감 칸 그림 표시, 상세 카드 그림 · 이름 · 태그 · 설명 정상 |
| 미해금 (0 / 8) | `P12-02-codex-scroll-locked.png` | 전 칸 「?」, 상세 「???」, 「아직 발견하지 못했어요」 |

- 한계: 사람이 보는 실기기 · 실제 게임 실행 (던전 플레이 후 발동) 은 확인하지 않았다. 발동 후 기록 경로는 자동 테스트로만 확인했다.
- 캡처 스크립트는 커밋하지 않았다 (임시).
- 대표 PC 검수 항목 (8절) 은 그대로 남긴다.

## 8. 대표 PC 추가 검수 필요 사항

| 번호 | 항목 |
|---|---|
| 1 | 도감 주문서 탭에서 「영감」 칸에 승인 그림이 보이는지 (미발동 시 「?」, 발동 후 그림) |
| 2 | 「영감」 상세 카드의 그림 · 이름 · 설명 (「SP 1 ~ 10 무작위로 얻는다」) 표시 |
| 3 | 미해금 「?」 칸 유지, 도감 재진입 · 탭 전환 |
| 4 | 그림 크기와 칸 안 배치 (다른 주문서 아이콘과 비교) |
| 5 | 영감 발동 시 SP 팝업 연출 (기존 동작 회귀 확인) |

## 9. 잔여 문제

| 구분 | 내용 | 조치 |
|---|---|---|
| 화면 검증 | 8절 항목 미검증 | 대표 PC 검수 |
| 신규 PNG import | `.import` 는 gitignore 대상. 새 환경에서는 한 번 import 가 필요 (기존 아이콘과 동일) | 해당 없음 (기존 방식과 같음) |
| 별개 관찰 (수정 안 함) | `magic_icon.gd` `set_state`: 매핑 없는 id 가 오면 이전 그림이 남는 코드. 현재 timed 효과는 모두 매핑이 있어 표시 결함 없음 | 보고만 함 |

## 10. 병합 권고

- 작업 브랜치 `claude/play-fix-01-p12` 에 커밋 · push 완료. 검증 게이트 통과.
- **중앙 총괄 승인 전 master 병합 금지** (지시 준수). 승인 후 병합 권고.
- 강제 push 없음.

## 11. commit 및 push 상태

| 항목 | 값 |
|---|---|
| 작업 브랜치 | `claude/play-fix-01-p12` |
| 코드 커밋 | `eebbeb6c786ee6bd88e6a7ae457af7393d9d3583` (아이콘 적용 · 매핑 · 테스트 · 0.19.31) |
| 보고서 커밋 | 본 보고서를 포함한 커밋 (push 후 `git log` 에서 확인) |
| push | origin `claude/play-fix-01-p12` |
| master 병합 | 미실시 (총괄 승인 전 금지) |
| 강제 push | 없음 |
