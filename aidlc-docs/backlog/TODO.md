# 나중에 할 일 (Backlog) — 2026-11-30 갱신

현재 상태 전체는 `construction/current-state-2026-11-29.md` 를 먼저 본다.

## 배포
- [ ] Windows PC 에서 Godot 4.7.2 로 Windows Desktop 프리셋 내보내기 → `아공간관리인-windows.zip` 만들기 (`operations/deployment/deployment-plan.md` 참고)
- [ ] 배포 전 검증 체크리스트 수행 후 `deployment-execution-summary.md` 작성 (아직 없는 파일)
- [x] 배포 빌드에 F1 디버그 메뉴 (`scripts/ui/debug_menu.gd`) 를 둘지 정한다 → 제거 (디버그 빌드에서만 생성, 2026-12-01)

## 수동 테스트 · 실제 플레이
- [ ] `TEST.md` 항목을 실제 PC 에서 확인하고 문제는 번호와 함께 기록
- [ ] 대시 (Shift) 와 같은 아이템 찾기 (Q) 를 실제 키로 확인 (자동 테스트만 있음)
- [ ] 환생 · 스킬 밸런스를 실제 플레이로 확인 (스킬 포인트 획득, 환생 조건 던전 2, 긴급 요청 보상과 제한 시간)

## 커버리지
- [ ] PC 에서 커버리지 측정 (기준 80%) — `construction/build-and-test/coverage-hold.md` 참고

## 성능
- [ ] 집 PC (i5, GTX 1060 6GB) 에서 실제 FPS 측정 (아이템 200개) — `operations/performance/performance-validation.md` 측정 2 참고

## 기능 (후속)
- [ ] 직업 도입 후 판매 규칙 변경 (자기 장비가 아닌 장비 전부 판매, BR-U4-08)
- [ ] 판매가 아이템별 `base_price` 로 변경 (BR-U4-09)
- [ ] 던전 2 이후 밸런스 값 추가 조정 (실제 플레이 결과 반영)
- [ ] 대량 상자 구매품 (제외됨, 필요 시 재검토)
- [ ] 영어 번역 (FR-28, MVP 이후)
- [ ] 웹 빌드 · itch.io 배포 (데스크톱 이후)
- [ ] 주문서 · 광석 상자 아이콘 칸 확인 (`data/items/*.tres` 의 `icon_cell`)
- [ ] 선반 아이템을 전달 선반으로 바로 옮기는 기능 (의도적으로 제외, 필요 시 재검토)
- [ ] 스킬 추가 (현재 9개: 패시브 7, 액티브 2) 와 환생 보너스 확장

## 확인 필요 (가정)
- [ ] 판매 대상에서 물약 제외가 맞는지 (U4 가정)
- [ ] 증강 가격 곡선 (6 + 2n, 등급 x1/x2/x3) 과 리롤 가격 (3 SP) 을 실제 플레이로 확인

## 코드 정리 (사용자 결정 필요)
- [x] `EconomyManager.level` 이름과 HUD `Lv.N` 표시 정리 → `augment_level` (옛 저장의 "level" 키는 읽기 호환) (2026-12-01)
- [x] `tests/` 의 `tmp_*.gd` 임시 파일 정리 여부 → 저장소에 남은 임시 파일 없음 확인 (2026-12-01)
