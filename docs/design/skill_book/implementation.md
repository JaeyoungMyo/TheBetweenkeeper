# 스킬 마법서 구현 기록

## 스킬 ID와 아이콘

실제 스킬 ID 21개에 의미가 맞는 아이콘을 배정했다. 원본은 `art/ui/skill_screen/book/`에 있다.

| 스킬 ID | PNG | 게임 내 이름 |
| --- | --- | --- |
| `sp_gain` | `node00.png` | 획득 SP 증가 |
| `speed` | `node01.png` | 이동 속도 |
| `dash` | `node02.png` | 대시 (Shift) |
| `find_same` | `node03.png` | 같은 아이템 찾기 (1) |
| `quest_mark` | `node04.png` | 요청 물건 표시 |
| `fail_limit` | `node05.png` | 쓰러짐 피해 줄이기 |
| `time_bonus` | `node06.png` | 요청 제한시간 + |
| `floor_skill` | `node07.png` | 게임오버 완화 (스킬) |
| `boss_time` | `node08.png` | 보스 요청 시간 + |
| `sleep_time` | `node09.png` | 수면 시간 + |
| `bag_skill` | `node10.png` | 가방 확장 (스킬) |
| `shelf_skill` | `node11.png` | 선반 추가 (스킬) |
| `sell_auto` | `node12.png` | 판매 자동화 |
| `slot_skill` | `node13.png` | 선반 칸 추가 (스킬) |
| `reroll_free` | `node14.png` | 리롤 무료 |
| `pickup_skill` | `node15.png` | 줍기 범위 |
| `auto_sort` | `node16.png` | 자동 정리 (3) |
| `auto_pick` | `node17.png` | 자동 줍기 (2) |
| `auto_sort_cd` | `node18.png` | 자동 정리 쿨타임 |
| `auto_pick_cd` | `node19.png` | 자동 줍기 쿨타임 |
| `auto_pick_count` | `node20.png` | 자동 줍기 개수 |

연결선은 `skills.json`의 `requires`와 `req_level`을 사용한다. 두 번째 레벨이 선행 조건인 자동 줍기도 실제 조건이 충족되면 선이 금색으로 바뀐다. 보석은 각 스킬의 비용 목록 길이만큼 생성한다.

루트 보석과 분류 이름표 간격을 확보하고 오른쪽의 밀집된 노드가 서로 겹치지 않도록 배치를 다듬었다. 제목은 제공된 밝은 금색 바탕에서 읽히도록 진한 갈색 글씨를 사용한다. 각 PNG는 원본 비율을 유지한다.

## PNG 내보내기

마법서의 원본 PNG는 `Image.load_from_file()` 및 `ImageTexture.create_from_image()`로 읽고 캐시에 저장한다. 함께 버전 관리되는 `.png.import`는 Godot의 **Keep File** 설정이다. 소스에서 실행할 때는 원본 PNG만 있으면 된다. 내보내기에서는 Keep File 설정 덕분에 PCK에 PNG 바이트가 원형 그대로 저장된다. 편집기에서 이 폴더의 임포트 타입을 바꾸면 패키지에서 원본 경로를 사용할 수 없으므로 유지한다.

## 검증 결과

Godot 4.7.2로 세 해상도에서 미습득, 일부 습득, 전체 최대 레벨, SP 부족, 초기화와 영어 UI를 확인했다. 그래픽 실행 30개, 스킬 관련 테스트 6개, 전체 프로젝트 테스트 297개가 통과했다. 원본 실행은 새 아이콘의 .import 파일을 제거한 상태에서도 검증했다. Linux PCK에서 원본 PNG 34개의 SHA-256을 대조하고 패키지 리소스로 스킬창을 인스턴스화했다.
