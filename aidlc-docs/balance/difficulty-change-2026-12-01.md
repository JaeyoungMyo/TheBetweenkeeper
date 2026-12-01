# 난이도 조정 적용 (2026-12-01)

## 변경
| 항목 | 이전 | 이후 | 위치 |
| --- | --- | --- | --- |
| 던전 8 · 9 입고 수 | 7~11 (던전 8), 8~12 (던전 9) | 9~14 | data/dungeons/dungeons.json |
| 던전 10 입고 수 | 8~12 | 12~16 | data/dungeons/dungeons.json |
| 던전 10 요청 줄 수 | 6 | 7 | data/dungeons/dungeons.json |
| 던전 10 요청 수량 | 10 | 12 | data/dungeons/dungeons.json |
| 던전 10 기본 제한 시간 | 30초 | 25초 | data/dungeons/dungeons.json |
| 게임오버 기준 (기본) | 40 | 35 | autoload/dungeon_manager.gd FLOOR_OVERFLOW |
| 쓰러짐 낙하 기본 비율 | 50% | 60% | autoload/meta_service.gd collapse_drop_ratio |
| 던전 표 검사 (요청 수량 상한) | 10 | 12 | scripts/dungeon/dungeon_table.gd |

## 테스트 갱신
- 게임오버 기준 35 (34개는 정상, 35개에서 게임오버), 증강과 스킬 적용 기준 45 · 40 · 55
- 쓰러짐 기본 60%, 쓰러짐 피해 줄이기 2레벨 40%, 쓰러짐 완화 증강 2회 40%

## 확인할 점
- 코드의 게임오버 판정은 "기준 이상 (>=)" 이다. 기획서 8.4 는 "기준을 넘으면 (>)" 로 적혀 있다. 지금 코드는 기준에 닿는 순간 게임오버이므로, 기획서와 맞출지 코드를 바꿀지 정해야 한다.
- 적용 뒤 캠페인 파일럿은 아직 다시 돌리지 않았다 (사용량 확인 후 진행).
