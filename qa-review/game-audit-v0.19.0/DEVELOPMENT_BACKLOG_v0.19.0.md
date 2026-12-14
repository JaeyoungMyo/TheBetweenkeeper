# 아공간 관리인 v0.19.0 개발 백로그

2026-12-14 UTC · [기준 소스 c93f24f](https://github.com/JaeyoungMyo/TheBetweenkeeper/tree/c93f24f433bbf4916a8fda955277a4a196457196) · [감사](GAME_AUDIT_v0.19.0.md) · [로드맵](RELEASE_ROADMAP_v0.19.0.md)

**출시 차단 결함 2건** (TECH-001, UX-001, 코드상 확인, 이번 감사에서 실재현 없음). **별도 출시 증거 미확보 관문 3건** (RELEASE-001 패키지, RELEASE-002 권리·Steam, GAME-001 출시 후보 핵심 플레이). 나머지 **8건**은 확인된 비차단 결함, 보조 검증 가설, 개선·선택 등록이다. 크기는 상대 규모이며 일정을 확정하지 않는다. ‘PC’는 기획자 실제 PC가 필수인지 나타낸다. Windows 독립 테스트 머신을 쓸 수 있는 항목은 별도로 적었다.

|ID|유형 / 상태|고정 소스|영향 / 해결 방향|우선 · 규모|선행|담당 · 기획자 PC|완료 기준|
|---|---|---|---|---|---|---|---|
|TECH-001|확정 결함 경로 / 수정 대기|[`SaveService._write:91`, `load_save:37`](https://github.com/JaeyoungMyo/TheBetweenkeeper/blob/c93f24f433bbf4916a8fda955277a4a196457196/autoload/save_service.gd#L91), `GameRoom._continue_game:27`, `DungeonUi._bank_run:593`, `MetaService.save_meta:277`, `SaveData.migrate:9`|실패나 버전 거절이 기존 체크포인트·SP를 잃게 할 수 있다. 런과 메타 쓰기 결과 전파, 마지막 정상본 보호 및 재시도 가능한 정산, 부재/손상/미지원 분류와 복구 선택.|P0 · L|없음|Claude 수정, Codex 검증 · 아니오|쓰기 실패·교체 실패·정산 직후 재시작·미지원 입력 주입에서 기존 저장이 살아 있고 동일 런 적립은 한 번이다. 스키마 1과 5 의미 보존, 2~4는 실제 지원 정책에 맞춰 안내.|
|UX-001|확정 결함 경로 / 수정 대기|`main_menu.gd:69,155` / `game_room.gd:5–12`|정상 진행 저장이 있는 상태에서 새 게임 즉시 삭제. 안내 후 명시적 확인 또는 취소를 공통 버튼 경로에서 처리.|P0 · S|TECH-001 저장 삭제 책임 정리와 합의|GPT 문구, Claude, Codex · 아니오|마우스·키보드 취소와 ESC 후 원래 포커스·저장 유지, 승인 후만 정상 교체, 무저장은 기존 즉시 진입.|
|UX-002|검증 가설 / 기획 판단 대기|`dungeon_manager.gd:_begin_quest:82`, `dungeon_ui.gd:_ready:91`, `bgm_service.gd:82,139`|공통 요청을 긴급으로 안내. 일반/보스/긴급을 구별할 경우 전달 데이터 의미와 텍스트·사이렌을 함께 정리.|P2 · S|요청 분류 결정|GPT, 기획자, 필요 시 Claude·Codex · 아니오|기획 문구와 실제 요청 상태를 대응시키고 적어도 일반·보스·실패 사례 검증. 통일이 의도라면 유지 결정 기록.|
|TECH-003|확정 결함 경로 / 수정 대기|`tutorial_storage.gd:189,235,435`|출시 빌드에서 튜토리얼 디버그 파일 쓰기 경로가 열려 있다. 진단 로그는 디버그 또는 명시적 옵션으로 한정.|P2 · XS|RELEASE-001 후보에서 확인|Claude·Codex · 아니오|리테일 튜토리얼 뒤 디버그 파일 미생성, 개발 로그 접근 유지.|
|TECH-004|위험 / 실측 대기|`storage_room.gd:_process:377,_update_inventory:871`, `dungeon_ui.gd:_ready:81,_process:147`|대량 아이템에서 뷰 순회/갱신과 입력·시그널 수명 비용 가능성. 프로파일 및 이벤트 카운트 후 증거 있는 곳만 조정.|P2 · M|RELEASE-001 후보|Codex 계측, Claude 필요 시 수정 · 아니오|기본·과부하 상황 프레임 타임 기록, 씬 전환/재진입에 시그널·보상 중복 없음 또는 재현 ID 발급.|
|BAL-001|검증 가설 / 플레이 대기|`data/dungeons/dungeons.json`, `dungeon_flow.gd:battle_seconds:77,finish_battle:129,begin_sleep:148`|54/24 슬롯은 사실, 후반 난이도·목표 30~40분은 미측정. 요청·정리·대기 시간을 나눠 기록.|P3 · M|GAME-001 첫 판|기획자, Codex 보조 · 예|후반 3개 체류 이유와 완료/중단 시간 측정, 목표 이탈의 원인을 기획자가 채택 또는 기각.|
|BAL-002|검증 가설 / 플레이 대기|`data/skills/skills.json`, `village_flow.gd:_sell_ready:96`, `dungeon_ui.gd:_bank_run:593,_on_sell_finished:731`, `meta_service.gd:bank:107`, `storage_room.gd:403,1134,1441`|완전 강화 1,117 SP. 정상 판매 이중 합산은 근거 부족. 성장 간격과 A01/A04/A05/A07이 직접 정리 동기를 약화하는지 별도 관찰.|P3 · M|TECH-001, GAME-001|기획자, GPT, Codex · 예|판별 SP/보상/지출/직접·자동 행동 기록 비교. 효과 수정 없이 기획자 판정.|
|RELEASE-001|위험 / 출시 증거 관문|`project.godot:4–39`, `aidlc-docs/construction/build-and-test/build-instructions.md`, `main_menu.gd:196`, `skill_panel.gd:180`|추적 Windows preset/CI 없음. raw PNG와 데이터가 Windows 패키지에 포함되는 재현 가능한 export를 마련.|P0 · M|설정은 독립, 최종 스모크는 TECH-001/UX-001 후|Claude·Codex · Windows 머신 필요|깨끗한 프로필 패키지 시작, 튜토리얼/신규/이어하기·F1 비노출·PNG·한글·설정 확인. 실행 파일 해시와 검증 방법 기록.|
|RELEASE-002|위험 / 출시 증거 관문|`art/floor/License.txt`, `art/shelf/License.txt`, `audio/bgm/source/README.md`, `scripts/ending/ending.gd`|배포 자산 권리, AI 설문, Steam 계정/상점 자료 미확인. 출처·권리·고지 대조표와 상점 캡처·크레딧 준비.|P0 · M|없음. 화면 캡처 최종은 RELEASE-001|기획자·GPT, Codex 근거 검증 · PC 자체는 불필요, 파트너 권한 필요|모든 배송 자산의 권리/출처/표기 연결, AI 설문 결론·Steam 검토 체크리스트 확인.|
|GAME-001|검증 가설 / 출시 증거 관문|`tutorial_storage.gd`, `dungeon_ui.gd:588–648`, `ending.gd`, `TEST.md` B-13/B-14|5분 학습·10분 이탈·실패 이유·재도전·완주가 출시 핵심. 승인 디자인을 사용해 한두 판 측정.|P1 · M|RELEASE-001, TECH-001, UX-001|기획자 실플레이, GPT 질문지 · 예|무도움 첫 정리·납품, 실패 원인 설명, 다음 판 선택 동기, 시간·후반 직접 정리·엔딩 기록.|
|DOC-001|확정 문서 불일치 / 수정 대기|`aidlc-docs/construction/build-and-test/build-instructions.md` 단계 2/3, `project.godot:9`, `TEST.md` A/B|`tutorial_storage.tscn` 메인 및 웹 계획 표기와 실제 진입/Windows 우선 불일치. 역사 보존하되 신규 배포 절차 링크.|P2 · XS|RELEASE-001 초안|GPT·Claude · 아니오|Windows 빌드 문서와 메인 씬 경로 일치, 과거 웹 계획 구분, 수동 체크 보존.|
|SFX-001|검증 가설 / 청취 대기|`bgm_service.gd:34–89,139`, `storage_room.gd:1545`|동기·반복·경고 레벨 및 동일 효과음 구별 여부. 소리가 필요할 때만 기존 자산으로 변경 검토.|P2 · S|RELEASE-001|기획자·Codex · 실제 청취 환경|요청 시작/실패/종료, 수면·엔딩·볼륨 동작 확인과 청취 메모.|
|OPT-001|제안 / 출시 이후 후보|`aidlc-docs/backlog/feature-todo.md` 1/3/7/9, `dungeon_progress_bar.gd:_draw:140`, `player_controller.gd:try_dash:173`, `ending.gd`|진행 바 용사, 색 꽃, 지형 효과, 자석 대시는 선택 기능. 묶어서 필수로 취급하면 핵심 검증을 지연한다.|P3 · L (개별 산정 필요)|정식판 범위 결정|GPT·기획자 · 선택|별도 승인 시 각 기능의 비용, 작은 프로토타입, 밸런스 영향 합의.|

## 기각하거나 범위를 좁힌 1차 해석

- “저장 실패 피드백이 전혀 없음”은 기각. `SaveService.save_failed`와 Dungeon UI 알림이 있다. 알림이 잡지 못하는 쓰기·정산·삭제는 TECH-001에 남겼다.
- “일반 판매가 정상적으로 두 번 합산됨”은 재등록하지 않았다. 판매는 런 SP, 정산은 메타 SP 한 번이다. 저장 실패·재시도 안전성은 TECH-001, 체감은 BAL-002.
- “마지막 3개 24회는 순수 일반 전투”는 기각. 24는 보스 및 중간보스를 포함하는 슬롯 수다.
- “도감 숨김/보스전 미구현”은 현행 항목에서 제외. 오래된 문서·세부 체크가 남아 있으나 현재 메뉴/보스 상태 머신에 연결되어 있다. 미구현 연출과 분리했다.
