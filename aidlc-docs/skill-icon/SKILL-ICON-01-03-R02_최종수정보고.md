# SKILL-ICON-01-03-R02 최종 수정 보고

- 기준 master: `379a401` (작업 브랜치에 merge, 충돌은 `aidlc-docs/audit.md` 양쪽 기록 보존)
- 작업 브랜치: `claude/skill-icon-01-03` (merge 커밋 `7932654` 이후 최종 커밋, 아래 SHA)
- 삭제 복원 기준: `7466ae5` (교체 전 master)
- master 병합: 하지 않음 (대표 화면 확인 및 중앙 승인 대기)

## 1. 상세 아이콘 테두리

| 화면 | 현재 상태 | 판단 | 조치 |
|---|---|---|---|
| 스킬창 우측 대형 아이콘 (`skill_panel.gd` `_d_icon`, 108px) | 추가 프레임 없이 원화 자체 금색 테두리만 표시 | 이미 원화 테두리가 트리와 같은 장식. 추가 프레임을 씌우면 이중 테두리 | **변경 없음** |
| 도감 상세 (`codex_panel.gd` 프레임 `PanelContainer`) | 보라 사각 박스 (금색 테두리 3px) 안에 원화 | 원화 금색 테두리와 박스 테두리가 겹쳐 보임 | **미변경**. 도감 디자인 유지 지시. 대표 판단 필요 |
| `art/ui/skill/panels/detail.png` (108px) | 코드 참조 없음. 구형 SP 원화 | 프레임이 아니라 오래된 아이콘 | 목록 밖이므로 **보존** |

## 2. 고아 리소스 정리

| 파일 | 참조 조사 | 판정 | 복원 |
|---|---|---|---|
| `art/ui/skill/icons/node10.png` (+ `.import`) | 시간 정지 `ICON_FILES` 가 우선, 번호 경로 미사용. 테스트·씬·데이터 참조 0 | **삭제** | `7466ae5:art/ui/skill/icons/node10.png` |
| `art/ui/skill/icons/node12.png` (+ `.import`) | 수면 시간 `ICON_FILES` 가 우선 | **삭제** | `7466ae5:…/node12.png` |
| `art/ui/skill/icons/node20.png` (+ `.import`) | 자동 정리 쿨타임 `ICON_FILES` 가 우선 | **삭제** | `7466ae5:…/node20.png` |
| `art/ui/active_skill/icon_dash.png` (+ `.import`) | 정적·동적 참조 0, UID 없음 | **삭제** | `7466ae5:art/ui/active_skill/icon_dash.png` |
| `art/ui/active_skill/icon_find_same.png` (+ `.import`) | 참조 0 | **삭제** | `7466ae5:…` |
| `art/ui/active_skill/icon_pickup_skill.png` (+ `.import`) | 참조 0 | **삭제** | `7466ae5:…` |
| `art/ui/active_skill/icon_shelf_sort.png` (+ `.import`) | 참조 0. 같은 이름 `art/ui/magic_icon/icon_shelf_sort.png` 은 별개이며 사용 중 | **삭제** (magic 쪽은 보존) | `7466ae5:…` |

- `.import` 파일은 `.gitignore` 대상이라 추적되지 않으며, 로컬에서만 삭제했습니다.
- 빈 폴더 `art/ui/active_skill/` 삭제.
- `art/ui/skill_book27/`, `art/ui/skill_screen/`: 현재 master 에 없음 (재확인).
- 주의: `node10`·`node12`·`node20` 은 `ICON_NUMBERS` 에 번호가 남아 있다. 현재 `icon_path` 는 `ICON_FILES` 를 먼저 쓰므로 안전하다. 나중에 `ICON_FILES` 항목을 지우면 이 파일들이 다시 필요하다.

## 3. 증강 fallback 영향

- `augment_offer_card.gd` 의 증강→스킬 매핑 13개 대상 (`bag_skill`, `dash`, `fail_limit`, `find_same`, `floor_skill`, `pickup_skill`, `quest_mark`, `slot_skill`, `speed`, `time_bonus` 등) 모두 존재하는 파일로 해석됨. 삭제 대상 참조 없음.

## 4. 검증

| 항목 | 결과 |
|---|---|
| Godot 재임포트 (headless `--import`) | 종료 0, SCRIPT ERROR 0, 누락 리소스 0 |
| 스킬 테스트 (`TEST_ONLY=skill`) | tests=47 failed=0 |
| 전체 테스트 (`run_tests.gd`) | tests=692 failed=0, SCRIPT ERROR 0, 종료 0 |
| 기존 파싱 오류 18건 | 재임포트에서는 0건. 앞선 첫 임포트의 오류는 `class_name` 캐시가 없던 상태에서 생긴 것으로 판단 (기준 master 와 비교 기록) |

## 5. 캡처 (1920×1080, 임시 프로필, 저장 파일 미변경)

| 파일 | 내용 |
|---|---|
| `aidlc-docs/verification/skill-icon-01-03-r02/skills-locked.png` | 스킬창, 잠금 상태 (새 프로필, SP 0) |
| `aidlc-docs/verification/skill-icon-01-03-r02/skills-maxed.png` | 스킬창, 27종 최대 레벨 (우측 대형 아이콘 포함) |
| `aidlc-docs/verification/skill-icon-01-03-r02/codex-skills.png` | 도감 스킬 탭 |
| `aidlc-docs/verification/skill-icon-01-03-r02/storage-active-bar.png` | 인게임 액티브 스킬 바 5종 (Shift·1·2·3·4) |
| `aidlc-docs/verification/skill-icon-01-03-r02/codex_and_hud_crop.png` | 도감 그리드와 HUD 확대 |

모든 화면에서 빈 아이콘이나 누락 텍스처는 보이지 않았습니다.

## 6. 미확인 사항

| 항목 | 이유 |
|---|---|
| 도감 상세의 이중 테두리 육안 판단 | 도감 디자인 유지 지시. 대표 판단 필요 |
| 습득 중간 레벨 상태의 흑백·컬러 전환 | 캡처는 잠금과 최대 레벨만 찍음 |
| 실기 조작 확인 | 임시 프로필 QA 캡처만 수행 |

## 7. 커밋

- 작업 브랜치에 commit · push 완료 (커밋 SHA 는 감사 기록 및 이 보고의 최종 커밋 참고)
- 실세이브, 스킬 효과·수치, 증강 전용 원화, 상태 아이콘 변경 없음
