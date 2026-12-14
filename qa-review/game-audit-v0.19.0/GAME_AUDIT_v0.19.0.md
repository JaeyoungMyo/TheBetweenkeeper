# 아공간 관리인 v0.19.0 저장소 감사

2026-12-14 UTC · 원격 master와 일치하는 `c93f24f433bbf4916a8fda955277a4a196457196` 기준. [고정 소스](https://github.com/JaeyoungMyo/TheBetweenkeeper/tree/c93f24f433bbf4916a8fda955277a4a196457196)

## A. 총괄 판단

**Steam 정식 출시 보류.** 핵심 게임 흐름과 승인된 UI가 소스에 연결되어 있다. PC 실플레이와 Windows 배포 적합성은 별도 판단이 필요하며, 데이터 손실 경로 두 건은 정식 공개 전에 막아야 한다. 출시 전 수정 순서는 ① 저장·런 정산 보호(TECH-001) ② 새 게임 확인(UX-001) ③ Windows 배포 경로와 패키지 스모크(RELEASE-001) ④ 자산 권리와 콘텐츠 설문(RELEASE-002) ⑤ 출시 후보에서 첫 5분·후반 정리·전체 시간 검증(GAME-001, BAL-001/002)이다. 권리 조사는 저장 작업과 병렬 진행 가능하다.

1차 단서의 보정 결과는 다음과 같다. 저장 실패 알림은 있다. 54회 중 마지막 세 던전 24회는 맞지만 보스·중간보스를 포함한 전투 슬롯 수다. 판매 SP가 정상 경로에서 이중 합산된다는 근거는 없다. Windows 프리셋 미추적은 고정 트리에서 확인했으나 별도 미공개 빌드 존재 여부는 미확인이다. 1차 보고서 3종 원문은 제공 경로에서 찾지 못해 첨부 지시의 단서를 기준으로 비교했다.

## B. 13개 영역 구현·검증·출시 상태

|영역|확인한 구현 및 경로|검증과 출시 판단|
|---|---|---|
|1. 프로젝트·진입|Godot 4.7 Compatibility, 논리 1280×720, 기본 창 1536×864, keep. `project.godot` → `scenes/main_menu.tscn`. 문서상 목표 도구 4.7.2.|패키지 실행 증거 대기.|
|2. 메인·설정·일시정지·확인|메인 H2와 7행, 저장 여부에 따른 이어하기, 키/볼륨/창 모드/언어 설정. `main_menu.gd`, `settings_panel.gd`, `key_bindings.gd`, `pause_menu.gd`. 메인 신규 진입은 저장 삭제 전 확인 분기가 없다.|기존 메인 캡처 검토. 확인/취소 및 설정 닫기 후 포커스·키 복귀는 Windows 검증. UX-001.|
|3. 튜토리얼|튜토리얼 별도 씬, 단계별 입력 허용과 요청·판매 연결. `tutorial_storage.gd`; 완료 표시 `settings.cfg`의 progress.|단계 호출 확인, 첫 플레이 완료율 및 이탈 미측정. TECH-003/GAME-001.|
|4. 창고·이동·아이템|캐릭터 이동→클릭/Space 줍기→운반→보자기·선반·전달. `player_controller.gd`, `StorageRoom`, `StorageService`, `ItemManager`. 기본 가방 2, 칸당 6; 바닥 한도·레벨 보너스 별도.|거리·키·가방 테스트 소스 있음. 다량 아이템 프레임과 마우스/키 실제 교차 검증 대기.|
|5. HUD·요청·실패|던전 진행 막대, 요청 수량/타이머, 액티브 상태, 주문서, 바닥 과부하 및 안내. 공통 요청 신호에서 긴급 문구/사이렌. `DungeonUi`, `DungeonProgressBar`.|요청 의미 구분은 기획 판단. 정보량, 활성 패널 간 포커스와 16:10·창 축소 검증 대기.|
|6. 전투·던전|10개, 마지막 슬롯은 보스, 6회부터 중간보스, 9회에 2명. 입고/요청 예약에 품목과 물약 공급 규칙. `DungeonFlow`, `DungeonRules`, `QuestRules`.|소스·데이터 일치. 후반 몰림과 완주 시간은 측정 대기. BAL-001.|
|7. 정비·수면·판매|증강 이후 수면(건너뛰기 가능)→마을→다음 던전, 저장 포인트에서 수면/마을 복원. `VillageFlow`, `DungeonUi`.|판매와 자동 판매 회귀 존재. UI에서 판매 수량, 정산 표기, 복귀 포커스 실기 대기.|
|8. 영구 스킬·환생|마법서 3갈래와 SP 루트, 상태·선택·레벨 보석. 영구 스킬 27종 및 SP 적립, 환생 수치 영구 기록. `SkillPanel`, `MetaService`.|기존 스킬창 캡처 검토. 실제 키 설정/다국어와 장기 성장 체감은 미측정.|
|9. 증강 V2.2|신규 V2.2, 레거시 이어하기 분기, 42종/6계열, 던전 완료 선택·리롤·스킵, B안 3개 프레임·42 아이콘·6 공통 PNG. `EconomyManager`, `AugmentV22Round`, `GrowthUi`.|고정 트리에 59개 과거 회귀 기록. 기존 일반 카드 캡처에서 외곽선·확대·수치 강조 확인. 장시간 체감과 배포 검증 대기.|
|10. 저장·복구·디버그|런/메타/설정 별도. 스키마 5, 버전 1 마이그레이션 및 DebugPlay 메모리 분기. Debug UI는 빌드 플래그 검사.|TECH-001 출시 차단. 과거 격리 회귀와 실제 Windows 빌드의 F1 비노출은 별개.|
|11. 도감·엔딩·재도전|도감은 메인·일시정지 연결, 수집 기록은 메타. 바닥 과부하→게임오버→재시도, 마지막 던전→일반 엔딩 컷·크레딧. `CodexPanel`, `DungeonUi`, `ending.gd`.|옛 문서의 숨김·별도 골드·5색 꽃을 현행 기능으로 집계하지 않았다. 실패 원인 이해와 재도전 의향 실기 대기.|
|12. 시청각·접근성|메인·스킬·증강 아트, 상황 BGM, 경보·실패음, 색 외 크기/테두리/텍스트 신호. 배경 등 일부는 raw PNG.|기존 캡처 외 실제 화면·청취 미실행. Windows 한글 글꼴·고대비 판독·게임 중 신호 확인 필요.|
|13. 시험·배포·출시|고정 리비전에 회귀 러너, TEST와 빌드 안내. 추적 Windows 프리셋/CI/배포 산출물 없음. Steam 공식 요구 확인.|RELEASE-001/002 증거 관문 대기.|

### 실제 호출 연결

`main_menu → GameSession → GameRoom`에서 일반 신규와 이어하기가 갈린다. 튜토리얼 버튼은 별도 씬으로 진입한다. 정상 이어하기의 던전 완료 저장은 `resume_at_village`로 연결되지만 함수 이름만으로 마을을 즉시 여는 것으로 판단하면 안 된다. V2.2 경로는 저장된 제안 또는 남은 수면을 복원한 뒤 마을 이벤트로 이어진다. 거절된 저장은 현행 코드에서 삭제 후 신규 런으로 대체된다.

`DungeonManager → DungeonFlow 전투/입고·QuestController 요청 → StorageRoom 수거/적재/전달 → 던전 종료 → GrowthUi 증강 → 수면 → VillageFlow 판매 → 다음 던전`. 보스/중간보스는 일반 요청과 예약 함수가 분리된다. 던전 10은 추가 제안 없이 최종 정산·엔딩으로 이어지며 과부하는 별도 실패·재도전 경로다. 요청 실패가 곧 게임오버인 것으로 해석하면 안 된다. 낙하, 바닥 누적, 실패 회복의 결합도 확인해야 한다.

## C. 기획 대비 구현

|항목|판정|
|---|---|
|정리한 위치가 위기 대응에 도움|직접 적재와 근접 인출, 요청 슬롯, 시간 제한 모두 연결. 동선 이득의 체감과 자동화 잠식은 실플레이 사항.|
|10던전 30~40분|10던전은 일치. 전투 슬롯 54개 중 후반 24개(44.4%). 일반 39×12초, 최종 보스 10×36초, 중간보스 5×26초 합계 **15분 58초**의 순수 전투 타이머. 최종 이전 수면은 모두 소진하면 기본 9분, 조기 기상 가능, 스킬은 레벨당 10초 연장. 요청과 정비·마을 시간은 별도. 정해진 총 플레이 시간은 도출 불가. 0.17.0 기준 5캠페인 시뮬레이션은 여러 판의 합산 시간 지표라서 해당 목표의 비교 자료로 사용하지 않았다.|
|판매 SP·영구 트리|판매 SP가 런으로 들어가고 판 종료 시 메타에 적립된다. 골드 루프 재등록 불필요. 판 종료 보너스는 런 SP 원금에 한 번, 정수 잔여분 유지. 환생 포인트도 영구 SP 적립식에 포함되는 구현.|
|증강 42종·B안|신규판 V2.2 및 레거시 분기 확인. 후보에서 보유 증강 제외, 리롤 제한/무료·유료·무변경 미차감은 소스와 기존 회귀에 근거. 기동~위기 여섯 계열, 등급과 부록 참조.|
|이전 기능 목록|진행 바는 테마와 단계 막대를 그린다. 움직이는 용사 호출 없음. 5색 꽃 데이터/메타 수집 경로/엔딩 분기 없음. 던전 테마·품목과 달리 얼음/모래 지형 상태 구현은 확인되지 않는다. 대시는 `try_dash` 이동이며 M06의 걸어온 경로 수거는 별도. 네 항목은 선택 기능(OPT-001).|
|출시 대상|이전 빌드 안내의 웹 우선 및 튜토리얼 메인 씬 표기는 현재 `project.godot`과 맞지 않는다. Windows Steam 기준으로 배포 문서 갱신 필요. DOC-001.|

## D. 주요 문제

- **TECH-001 · P0** — `SaveService._write`(91–101)는 기존 런 파일에 직접 쓰고 파일 열기 실패만 확인한다. `save_point`(15–21)와 `DungeonUi._ready`(86)에 실패 알림이 있으나 실제 쓰기 실패 및 이전 파일 보호와 분리된다. `GameRoom._continue_game`(27–34)는 읽기/검증/지원 스키마 거절을 한 종류로 처리하고 즉시 삭제한다. `DungeonUi._bank_run`(593–601)은 런 삭제 후 메타 정산하고 `MetaService.save_meta`(277–290)는 저장 반환값을 사용하지 않는다. 결함 경로는 정적으로 확인. 저장 매체 오류 실재현은 안 했다.
- **UX-001 · P0** — `MainMenu._new_game`(155–163)과 `GameRoom._ready`(5–12)에서 삭제. 기존 정상 저장이 있을 때도 메인 마우스/포커스 버튼 경로에 확인·취소가 없다. 명시적으로 취소할 기회와 런/영구 데이터 구분이 필요하다.
- **UX-002 · P2** — `DungeonManager._begin_quest`(82–84)의 공통 신호를 UI와 음악이 긴급 상태로 해석한다. 일반 의뢰까지 같은 긴급 연출을 쓰는 것이 의도인지 확정 후 수정한다.
- **TECH-003 · P2** — `TutorialStorage._tlog`(435–442)는 일반 단계에서 콘솔과 `user://tutorial_log.txt`에 누적한다. 릴리스 파일 생성의 정적 경로는 확인, 배포본 재현은 안 했다.
- **TECH-004 · P2** — `StorageRoom._process`(377–384)의 전체 뷰 순회, 운반 ID 검색, HUD 업데이트는 대량 이동·보자기 갱신의 프로파일링 후보. `DungeonUi._ready`(81–94)의 여러 연결만으로 중복 실행을 확정할 수 없다. 씬 교체·일시정지·제안 재진입 후 신호 횟수를 확인한다.

## E. UI와 아트

직접 연 기존 캡처는 H2 메인, 미습득 스킬책, 마지막 폴리싱의 일반 등급 증강 화면 각각 한 장이다. 세 화면은 보라/금색/양피지 계열과 테두리·선택 강조를 공유한다. H2는 비활성 이어하기와 포커스가 다르게 읽힌다. 스킬책은 상세 영역과 트리가 분리되고 잠긴 아이콘은 저채도다. 증강은 아이콘·프레임·명판이 분리돼 읽히며 설명의 한국어 줄바꿈이 낱말을 나누는 표본(“됩니/다”)이 있다. 긴 설명과 해상도를 새로 전수 실행하지 않았으므로 잘림 또는 전체 문제로 판정하지 않았다. 기존 로컬 캡처 3장은 이번 공유 브랜치에 포함하지 않았다.

저장소 원본 `art/ui/augment_v22/normal.png`는 576×896, 알파 0–255이며 링·명판·등급판·버튼이 포함된다. 원본 상단 가장자리의 미세한 청록색 픽셀이 보이지만 기존 실제 화면 캡처의 출시 결함으로 확인되지 않았다. 승인된 PNG 수정을 백로그 필수로 등록하지 않았다. 기존 프레임과 아이콘 유지, 포커스·장식 간격·혼합 입력은 캡처 참고와 패키지 재현을 구분한다. 세부 규격은 부록/인벤토리 참조. 상점 이미지는 게임 원본과 용도가 다르므로 Steam 규격으로 별도 구성한다.

카드 소스는 288×448 논리 영역에서 아이콘 목표 96px, 안전 반경 58px를 기준으로 사용한다. `test_augment_v22_card_b.gd:7`은 42개 이름·설명의 영역 판정을, 32행은 선택·건너뛰기 경로를 다룬다. 실제 Windows 폰트와 문장 줄바꿈은 별도 확인 대상이다.

창고·보자기·선반·액티브는 정보가 동시에 표시되므로 파괴적인 재설계보다 위험 장면에서 체감 확인을 우선한다. 요청 중 놓을 아이템·남은 수량이 동시에 읽혀야 하고, 증강·마을·일시정지의 ESC 처리와 닫은 후 창고 입력 복원이 필요하다. 도감·판매·게임오버·엔딩의 글자 넘침, 설정 적용/취소 및 창 모드 전환 후 포커스는 현재 렌더링 미검증이다. 폰트 독립 파일은 고정 Git 트리에 없으므로 Windows 한글/특수문자 폴백을 검증한다.

## F. 소리와 연출

|이벤트|현행 근거|출시 판단|
|---|---|---|
|메인 / 던전 / 수면 / 요청 / 엔딩|`BgmService`가 `theme_*` 5개를 함께 시작하고 1초 교차. 소스 README는 동일 길이·위상과 루프 원본 제작을 설명.|채널 볼륨·포커스·슬립·루프 경계의 청취는 미확인.|
|요청 시작/종료·실패|요청 활성 동안 사이렌, 실패 시 `quest_fail_spill.ogg`; 나쁜 주문서 효과도 실패음 재사용.|경보-일반 구분은 UX-002, 안내 가독성 및 음량 믹스 확인(SFX-001).|
|이동·대시·수거·적재·인출·납품, 구매·선택·건너뛰기, 종료|조사한 오디오 플레이어 호출에서 개별 전용 소리는 확인되지 않았다. 캐릭터·아이템 이동, 메인/스킬/카드 선택 Tween, 요청 팝업과 상태 변화, 정리 아이콘 이동으로 시각 피드백이 연결된다.|모든 동작에 신규 소리를 요구하지 않는다. 실제 체감에서 놓치기 쉬운 요청 성공·과부하·새 선택만 후보.|
|구형 메인 트랙|`main_theme.ogg`는 소스 README에서 렌더 음량 기준으로 사용. 활성 BGM 매핑에 없음.|런타임 재사용으로 간주하지 않는다. 패키지 제거는 raw 참조 확인 뒤에만 판단.|

## G. 기술 부채

우선순위는 저장 트랜잭션, 릴리스 전용 로그 제어, 패키징 근거 순이다. Godot 종료 Ogg 경고나 의도적인 손상 JSON 테스트 로그에 대해 이번 감사에서 신규 재현하지 않았다. 해당 문자열만으로 손실 또는 충돌을 확정할 수 없다. `tests/run_tests.gd`의 명시된 파일 등록과 `TEST_ONLY` 분기를 확인했다. 실행 결과는 과거 기록과 구분한다. 외부 통신·네이티브 플러그인의 프로젝트 실행 경로는 소스 검색으로 확인되지 않았고, 검토 범위는 출시 바이너리의 네트워크 감사까지 포함하지 않는다.

## H. Steam 필수와 권장

Steamworks 공개 문서를 **2026-12-14 UTC**에 조회했다. 이때 온보딩 문서는 초기 출시 비용 결제 뒤 **21일** 대기와 공개 Coming Soon **최소 2주**를 안내한다. 같은 페이지의 세무 확인 최대 30일은 별도 절차다. 제품당 **US$100 또는 상당액**, 공개 상점/빌드 검토 필요, 상점 검토 통상 영업일 3–5일(최소 7일 전 제출 권장). 파트너 계정, 납부·세무 상태, 검토 상태는 확인하지 못했다. [Steam Direct 온보딩](https://partner.steamgames.com/doc/gettingstarted/onboarding) · [출시 절차](https://partner.steamgames.com/doc/store/releasing)

표준 상점 이미지의 Header 920×430, Small 462×174, Main 1232×706, Vertical 748×896, 스크린샷은 실제 게임 16:9 최소 1920×1080. 심사용 캡처와 캡슐 묶음은 상점 체크리스트에 맞춘다. 게임 내부 1280×720 논리 해상도와 상점 이미지 규격은 목적이 다르다. [Steam 상점 그래픽](https://partner.steamgames.com/doc/store/assets/standard)

콘텐츠 설문에 출시 빌드가 제공하는 사전 생성 AI 처리 내용 등을 해당하면 공개한다. 실행 중 AI 생성이 있을 때는 불법 생성 방지 장치가 추가 확인 대상이다. 이 게임에 실행 중 AI 경로는 확인되지 않았으며, PNG 존재만으로 AI 사용 범위나 권리를 단정할 수 없다. MIDI 제작자/원본 권리, SoundFont와 렌더 결과, 효과음, 생성 원본과 공급자 조건, 실제 폰트·타일을 대응표로 모으고 엔딩 크레딧과 비교해야 한다. [Steam 콘텐츠 설문](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)

실제 제품 관문은 Windows 릴리스 내보내기·첫 실행, 재실행 후 설정 및 세이브, 한글, 저사양 측정, 아이콘, raw PNG 포함 및 디버그 미노출. 최소 사양은 느린 대표 PC에서 프레임 타임·메모리/재실행을 측정한 뒤 기재한다. Steam Cloud·업적·데모·추가 다국어는 선택사항이다. Cloud가 있는 경우 저장 복구 설계를 먼저 확정한다.

## I. TEST.md 다음 수정 제안

대시보드의 **210개 수동, 372 전체 및 59 증강 과거 통과**는 기준판 기록이다. 59는 부분집합이며 이번 테스트는 실행하지 않았다. B-12 증강 내부 효과/리롤/복원은 `test_augment_v22_*`의 조건과 한 항목씩 비교하고, 실제 포커스·컷오프·플랫폼 확인과 분리한다. `test_save_flow`, `test_continue_flow`, `test_save_codec`, `test_game_over_flow`가 다루는 정상 경로 위에 저장 거절·파일 교체 실패·중복 정산 재시작 테스트를 추가 제안한다. 사용자 수동 완료 체크는 유지한다. 실기에서는 B-12의 고정 조건·획득/스킵 상태 복원과 B-13의 배포 입력을 함께 다루되 결과 ID는 각각 보존한다. Windows 신규 프로필/이전 저장 복제본/덮어쓰기 취소/음향과 체감은 실행 전까지 대기 항목으로 둔다.

## J. 로드맵

저장 보호와 새 게임 확인 → Windows 후보와 권리 → 릴리스 후보 회귀·패키지 확인 → 한두 판 검증과 상태별 가독성 → 출시 판정. 담당과 종료 기준은 [출시 로드맵](RELEASE_ROADMAP_v0.19.0.md), 발견별 건수와 근거는 [개발 백로그](DEVELOPMENT_BACKLOG_v0.19.0.md).

## K. 바로 가능한 기획·준비 작업

정상 저장/복구 가능 파일에 대한 신규 시작 확인 문구와 복구 UI 정책을 정한다. 일반 의뢰와 긴급 경보의 용어를 고른다. 아트·음원 공급자와 생성 기록을 수집하고 스토어 초안과 Windows 체크리스트를 만든다. 이 단계에서 실제 코드나 밸런스 변경은 하지 않았다.

## L. 조사 범위, 미확인 사항, 재개 지점

원격 참조와 고정 트리의 모든 blob을 읽고 텍스트를 색인했다. 주요 기획·감사·상태·밸런스 요약·UI·테스트 경로와 런타임을 교차 추적했다. 과거 밸런스 매트릭스 전 행, 문서별 모든 문장을 개별 판독하지 않았다. 299개 PNG는 크기/알파 분석, 일부만 육안으로 열었다. OGG/MIDI는 청취하지 않았고 동적 리소스는 우선 호출 경로만 추적했다. 해상도별 실기, 성능·입력·오디오 청취·캠페인·Steam 계정 내부·Windows 패키지는 미검증이다. Git 트리 텍스트에 LFS 포인터 규격 문자열이 없었다. 원격의 비공개 파일은 범위 밖이다.

다시 열 위치는 `SaveData.is_valid/migrate`와 `GameRoom._continue_game`(거절 분류), `DungeonUi._bank_run`/Meta(두 파일 복구), `StorageRoom._update_inventory`(부하), `docs/design/*`과 Windows 내보내기 규칙(raw PNG), `TEST.md` B-12/B-14(플레이 중 관찰)다. 조사 동안 실제 Godot, 회귀·시뮬레이터, 게임/user 저장을 실행·조작하지 않았다. 미병합 수동 QA 작업은 근거에서 제외했다.

## 부록 1. 영구 스킬 27종과 증강 42종 추적

모든 행에 공통으로 적용되는 경로는 다음과 같다. 영구 스킬은 `data/skills/skills.json` 선언 → `skill_panel.gd` 선택 → `MetaService.requirement_met/can_upgrade/upgrade` 선행·비용 처리 → `meta.cfg`의 `save_meta/load_meta`. 증강은 `data/augments/augments_v22.json` 선언 → `DungeonUi._on_dungeon_completed` → `EconomyManager.buy_offer` → `SaveData.capture/restore` 및 `EconomyManager.v22_run_to_dict/from_dict`; 초기화는 `reset_run`. 각 효과의 일시 상태는 직렬화 필드와 테스트 범위에 따라 다르다. 테스트 열은 ID 또는 관련 메타 헬퍼의 테스트 소스 위치이며 개별 조건 전부의 통과 증거로 쓰지 않는다.

|스킬 ID · 이름|선행 · 레벨별 SP|효과 선언(레벨 순)|효과 참조|테스트 참조|
|---|---|---|---|---|
|`sp_gain` 획득 SP 증가|없음 · 1/4/8|판 종료 대상 SP +10% / 판 종료 대상 SP +20% / 판 종료 대상 SP +30%|`autoload/meta_service.gd:114` bank<br>`autoload/meta_service.gd:132` sp_gain_bonus<br>호출: ID 직접 참조 없음. 공통 경로에 한해 확인.|`tests/integration/test_active_skills.gd:22` test_dash_needs_skill_and_has_cooldown<br>`tests/integration/test_active_skills.gd:90` test_active_skill_bar_bottom_right_with_keys_and_cooldown|
|`speed` 이동 속도|sp_gain · 4/8/12|이동 속도 +15% / 이동 속도 +30% / 이동 속도 +45%|`autoload/magic_service.gd:61` speed_mul<br>`autoload/meta_service.gd:140` speed_bonus<br>호출: `scripts/storage/player_controller.gd:147` current_speed|`tests/integration/test_active_skills.gd:23` test_dash_needs_skill_and_has_cooldown<br>`tests/integration/test_active_skills.gd:90` test_active_skill_bar_bottom_right_with_keys_and_cooldown|
|`dash` 대시 (Shift)|speed · 8/16|대시 쿨타임 5초 / 대시 쿨타임 3초|`autoload/meta_service.gd:204` dash_cooldown<br>`autoload/meta_service.gd:208` has_dash<br>호출: `scripts/storage/player_controller.gd:174` try_dash<br>`scripts/storage/storage_room.gd:467` _has_active_skill|`tests/integration/test_active_skills.gd:25` test_dash_needs_skill_and_has_cooldown<br>`tests/integration/test_active_skills.gd:36` test_find_same_highlights_floor_items_of_carried_kind|
|`pickup_skill` 줍기 범위|speed · 4/8/12/16|줍기 범위 +20% / 줍기 범위 +40% / 줍기 범위 +60% / 줍기 범위 +80%|`autoload/meta_service.gd:173` pickup_bonus<br>`scripts/ui/codex_panel.gd:32`<br>호출: `scripts/storage/storage_service.gd:14` pickup_multiplier|`tests/integration/test_augment_v22_remaining.gd:91` test_m03_movement_pickup_stop_and_wall<br>`tests/unit/test_augment_rules.gd:39` test_pickup_range_capped_at_three_point_three|
|`find_same` 같은 아이템 찾기 (1)|pickup_skill · 8/10/14|같은 아이템 찾기 · 쿨타임 40초 / 쿨타임 30초 / 쿨타임 20초|`autoload/meta_service.gd:213` find_same_cooldown<br>`autoload/meta_service.gd:217` has_find_same<br>호출: `autoload/economy_manager.gd:627` v22_blocked<br>`scripts/storage/storage_room.gd:442` _cast_active_skill|`tests/integration/test_active_skills.gd:37` test_find_same_highlights_floor_items_of_carried_kind<br>`tests/integration/test_active_skills.gd:89` test_active_skill_bar_bottom_right_with_keys_and_cooldown|
|`quest_mark` 요청 물건 표시|find_same · 16|긴급 요청 물건을 노랗게 표시|`autoload/meta_service.gd:254` quest_mark_on<br>`scripts/ui/skill_panel.gd:43`<br>호출: `scripts/ui_dungeon/dungeon_ui.gd:403` _mark_quest_items|`tests/unit/test_new_skills.gd:27` test_quest_mark_turns_on_after_buying|
|`light_step` 경쾌한 발걸음|dash · 10/20|대시 직후 속도 +20% (2초) / 대시 직후 속도 +20% (3초)|`autoload/meta_service.gd:151` move_bonus<br>`autoload/meta_service.gd:162` light_step_seconds<br>호출: `scripts/storage/player_controller.gd:179` try_dash|`tests/unit/test_move_bonus.gd:17` test_speed_skill_and_sources_add_then_cap_at_eighty<br>`tests/unit/test_move_bonus.gd:30` test_light_step_duration_by_level|
|`swift_delivery` 신속한 배달|light_step · 6/12/18|긴급 요청 중 속도 +10% / 긴급 요청 중 속도 +20% / 긴급 요청 중 속도 +30%|`autoload/meta_service.gd:153` move_bonus<br>`scripts/ui/skill_panel.gd:42`|`tests/integration/test_augment_v22_remaining.gd:124` test_d01_starts_with_real_request_and_combines_with_swift_delivery<br>`tests/unit/test_move_bonus.gd:18` test_speed_skill_and_sources_add_then_cap_at_eighty|
|`fail_limit` 쓰러짐 피해 감소|sp_gain · 12/24/36|쓰러짐 시 바닥 낙하 40% (기본 50%) / 쓰러짐 시 바닥 낙하 30% / 쓰러짐 시 바닥 낙하 20%|`autoload/meta_service.gd:194` collapse_drop_ratio<br>`scripts/ui/codex_panel.gd:31`<br>호출: `autoload/economy_manager.gd:398` augment_valid<br>`scripts/ui_dungeon/dungeon_ui.gd:525` _on_hero_collapsed|`tests/integration/test_run_end_offer.gd:117` test_run_end_offer_starts_on_first_affordable_card<br>`tests/unit/test_augment_rules.gd:29` test_collapse_augment_invalid_at_zero_drop|
|`time_bonus` 요청 제한시간 증가|fail_limit · 6/12/18|일반 요청 +3초 / 일반 요청 +6초 / 일반 요청 +9초|`autoload/meta_service.gd:178` quest_time_bonus<br>`scripts/ui/codex_panel.gd:31`<br>호출: `scripts/dungeon/dungeon_flow.gd:226` quest_spec|`tests/unit/test_meta.gd:120` test_time_bonus_skill_is_table_seconds<br>`tests/unit/test_quest_fit.gd:22` test_long_time_limit_does_not_drop_quests|
|`floor_skill` 게임오버 완화|fail_limit · 10/20/30|바닥 한도 +5개 / 바닥 한도 +10개 / 바닥 한도 +15개|`autoload/meta_service.gd:200` floor_limit_bonus<br>`scripts/ui/codex_panel.gd:31`<br>호출: `autoload/dungeon_manager.gd:214` floor_limit|`tests/unit/test_meta.gd:175` test_floor_limit_grows_with_augment_and_skill|
|`sleep_time` 수면 시간 증가|floor_skill · 8/16/24|수면 시간 +10초 / 수면 시간 +20초 / 수면 시간 +30초|`scripts/dungeon/dungeon_flow.gd:150` begin_sleep<br>`scripts/ui/skill_panel.gd:48`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`boss_time` 보스 요청 시간 증가|time_bonus · 6/9/12/15/18|보스 요청 +2초 / 보스 요청 +4초 / 보스 요청 +6초 / 보스 요청 +8초 / 보스 요청 +10초|`autoload/meta_service.gd:183` boss_time_bonus<br>`scripts/ui/skill_icon.gd:39` _draw<br>호출: `scripts/dungeon/dungeon_flow.gd:100` boss_quest_time_limit|`tests/unit/test_quest_timing.gd:97` test_final_boss_gets_more_time_for_more_items<br>`tests/unit/test_quest_timing.gd:210` test_boss_time_skill_adds_one_second_per_level|
|`guard` 기적의 보호막|sleep_time · 30|판당 최초 긴급 실패 낙하 무효 1회|`autoload/dungeon_manager.gd:309` try_guard<br>`scripts/ui/skill_panel.gd:50`|`tests/unit/test_survival_skills.gd:78` test_guard_once_per_run|
|`time_stop` 시간 정지|boss_time · 15/25/40|3초 정지 · 쿨타임 90초 / 4초 정지 · 쿨타임 90초 / 5초 정지 · 쿨타임 90초|`autoload/dungeon_manager.gd:292` time_stop_cooldown<br>`autoload/dungeon_manager.gd:297` use_time_stop|`tests/integration/test_augment_v22_qa_fix.gd:76` test_failed_cast_leaves_augment_state_untouched<br>`tests/unit/test_survival_skills.gd:36` test_time_stop_needs_skill_and_cools_down|
|`bag_skill` 가방 확장|sp_gain · 8/16/24|손에 드는 개수 +2 / 손에 드는 개수 +4 / 손에 드는 개수 +6|`autoload/item_manager.gd:35` reset_run<br>`scripts/ui/codex_panel.gd:30`|`tests/unit/test_new_skills.gd:14` test_sell_auto_count_follows_level|
|`shelf_skill` 선반 추가|bag_skill · 12/24|판 시작 시 선반 +1 / 판 시작 시 선반 +2|`scripts/storage/storage_room.gd:102` skill_shelves<br>`scripts/ui/codex_panel.gd:29`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`slot_skill` 선반 칸 추가|shelf_skill · 8/16/24|모든 선반 칸 +1 (선반당 최대 6칸) / 모든 선반 칸 +2 (선반당 최대 6칸) / 모든 선반 칸 +3 (선반당 최대 6칸)|`scripts/storage/storage_room.gd:106` skill_slots<br>`scripts/ui/codex_panel.gd:29`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`sort_master` 정리의 달인|bag_skill · 6/12/18|조건 달성 시 속도 +10% / 조건 달성 시 속도 +20% / 조건 달성 시 속도 +30%|`autoload/meta_service.gd:155` move_bonus<br>`scripts/ui/skill_panel.gd:53`|`tests/integration/test_active_skills.gd:300` test_auto_sort_levels_slot_key_and_tree<br>`tests/unit/test_move_bonus.gd:23` test_speed_skill_and_sources_add_then_cap_at_eighty|
|`auto_sort` 자동 정리|sort_master · 12|보자기 아이템을 선반에 정리 · 쿨타임 40초|`autoload/meta_service.gd:235` has_auto_sort<br>`scripts/settings/key_bindings.gd:19`<br>호출: `autoload/economy_manager.gd:631` v22_blocked<br>`scripts/storage/storage_room.gd:471` _has_active_skill|`tests/integration/test_active_skills.gd:237` test_auto_sort_same_kind_then_empty_slot<br>`tests/integration/test_active_skills.gd:262` test_auto_sort_keeps_quest_items_and_no_cooldown_when_nothing_moved|
|`auto_sort_cd` 자동 정리 쿨타임|auto_sort · 8/12/16|쿨타임 35초 / 쿨타임 30초 / 쿨타임 25초|`autoload/meta_service.gd:244` auto_sort_cooldown<br>`scripts/ui/skill_icon.gd:72` _draw<br>호출: `scripts/storage/storage_room.gd:454` _cast_active_skill<br>`scripts/storage/storage_room.gd:501` _active_cooldown|`tests/integration/test_active_skills.gd:289` test_auto_sort_levels_slot_key_and_tree|
|`temp_store` 임시 보관함|slot_skill · 12/24/36|보관 3개 · 15초 · 쿨타임 120초 / 보관 5개 · 15초 · 쿨타임 120초 / 보관 7개 · 15초 · 쿨타임 120초|`autoload/dungeon_manager.gd:327` temp_ready<br>`autoload/dungeon_manager.gd:342` try_temp_store|`tests/unit/test_survival_skills.gd:92` test_temp_store_moves_general_items_then_returns<br>`tests/unit/test_survival_skills.gd:110` test_temp_store_keeps_quest_items_and_saves|
|`auto_pick` 자동 줍기|sp_gain · 12|가까운 바닥 아이템 1개 · 쿨타임 30초|`autoload/meta_service.gd:222` has_auto_pick<br>`scripts/settings/key_bindings.gd:18`<br>호출: `autoload/economy_manager.gd:629` v22_blocked<br>`scripts/storage/storage_room.gd:469` _has_active_skill|`tests/integration/test_active_skills.gd:135` test_auto_pick_levels_cooldown_and_count<br>`tests/integration/test_active_skills.gd:157` test_auto_pick_takes_nearest_floor_items_from_anywhere|
|`auto_pick_count` 자동 줍기 개수|auto_pick · 10/20/30|한 번에 2개 / 한 번에 3개 / 한 번에 4개|`autoload/meta_service.gd:230` auto_pick_count<br>`scripts/ui/skill_icon.gd:76` _draw<br>호출: `scripts/storage/storage_room.gd:537` _auto_pick_impl|`tests/integration/test_active_skills.gd:137` test_auto_pick_levels_cooldown_and_count<br>`tests/integration/test_active_skills.gd:158` test_auto_pick_takes_nearest_floor_items_from_anywhere|
|`auto_pick_cd` 자동 줍기 쿨타임|auto_pick · 6/10/14/18|쿨타임 26초 / 쿨타임 22초 / 쿨타임 18초 / 쿨타임 14초|`autoload/meta_service.gd:226` auto_pick_cooldown<br>`scripts/ui/skill_icon.gd:72` _draw<br>호출: `scripts/storage/storage_room.gd:448` _cast_active_skill<br>`scripts/storage/storage_room.gd:499` _active_cooldown|`tests/integration/test_active_skills.gd:137` test_auto_pick_levels_cooldown_and_count<br>`tests/integration/test_active_skills.gd:213` test_auto_pick_slot_and_tree|
|`sell_auto` 판매 자동화|sp_gain · 10/20/30|마을 방문 시 2개씩 자동 판매 / 마을 방문 시 4개씩 자동 판매 / 마을 방문 시 6개씩 자동 판매|`autoload/meta_service.gd:249` sell_auto_count<br>`scripts/ui/skill_panel.gd:30`<br>호출: `scripts/ui_dungeon/dungeon_ui.gd:696` _open_village|`tests/unit/test_new_skills.gd:12` test_sell_auto_count_follows_level|
|`reroll_free` 리롤 무료|sp_gain · 8/16/24|판마다 리롤 무료 1회 / 판마다 리롤 무료 2회 / 판마다 리롤 무료 3회|`autoload/meta_service.gd:188` free_rerolls<br>`scripts/ui/skill_icon.gd:88` _draw<br>호출: `autoload/economy_manager.gd:42` reset_run|ID 직접 참조 없음. 공통 경로에 한해 확인.|

|증강 ID · 이름|등급 · 선언된 효과|효과 경로에서 ID 참조|테스트 참조|
|---|---|---|---|
|`M01` 빈손의 자유|normal · 빈손일 때 이동 속도가 25% 빨라집니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:36` move_bonus|`tests/unit/test_augment_v22_draw.gd:60` test_held_cards_are_excluded<br>`tests/unit/test_augment_v22_effects.gd:6` test_m01_bonus_only_when_bag_empty<br>`tests/unit/test_augment_v22_effects.gd:20` test_unimplemented_cards_have_no_effect_yet|
|`M02` 가벼운 발걸음|normal · 새 물건을 적재하면 2초간 20% 빨라집니다.|`autoload/economy_manager.gd:114` v22_move_bonus<br>`autoload/economy_manager.gd:265` _v22_store_new<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_draw.gd:60` test_held_cards_are_excluded<br>`tests/unit/test_augment_v22_effects.gd:119` test_m02_m05_r01_move_bonus|
|`M03` 도움닫기|normal · 2초 이상 계속 걸으면 줍기 범위가 50% 넓어집니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:61` pickup_bonus<br>`scripts/ui/augment_offer_card.gd:16`|`tests/integration/test_augment_v22_remaining.gd:102` test_m03_movement_pickup_stop_and_wall<br>`tests/unit/test_augment_v22_draw.gd:60` test_held_cards_are_excluded<br>`tests/unit/test_augment_v22_effects.gd:15` test_m03_pickup_after_two_seconds_of_walking|
|`M04` 바람의 주머니|rare · 움직이며 주우면 주변 물건도 2개 더 줍습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1407` _v22_after_pick<br>`scripts/growth/augment_v22_draw.gd:9`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`M05` 황금 동선|rare · 직전과 다른 선반에 적재하면 4초간 40% 빨라집니다.|`autoload/economy_manager.gd:115` v22_move_bonus<br>`autoload/economy_manager.gd:268` _v22_store_new<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_effects.gd:120` test_m02_m05_r01_move_bonus|
|`M06` 질풍가도|epic · 걸어온 길에 있는 물건도 한 번에 5개까지 더 줍습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1409` _v22_after_pick|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`M07` 공간 도약|epic · 가방이 가득 차면 마지막 선반에 한 번 원격 적재할 수 있습니다.|`autoload/economy_manager.gd:222` v22_on_direct_pick<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`C01` 끼워 담기|normal · 같은 품목을 주변에서 1개 더 줍습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1056` _v22_c01_extra<br>`scripts/ui/augment_offer_card.gd:16`|`tests/integration/test_augment_v22_qa_fix.gd:46` test_direct_mouse_and_space_apply_the_same_effects<br>`tests/unit/test_augment_v22_draw.gd:60` test_held_cards_are_excluded<br>`tests/unit/test_augment_v22_effects.gd:123` test_m02_m05_r01_move_bonus|
|`C02` 만차 출발|normal · 가방을 채우면 5초간 30% 빨라집니다.|`autoload/economy_manager.gd:111` v22_move_bonus<br>`autoload/economy_manager.gd:218` v22_on_direct_pick<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_effects.gd:27` test_c02_bonus_only_while_timer_active|
|`C03` 마지막 한 짐|normal · 가방에 하나만 남으면 두 배 거리에서 적재할 수 있습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:71` store_range_mul<br>`scripts/ui/augment_offer_card.gd:17`|`tests/unit/test_augment_v22_effects.gd:42` test_c03_doubles_store_range_only_with_one_item|
|`C04` 묶음 배송|rare · 가방에 이미 든 품목은 두 배 거리에서 주울 수 있습니다.|`autoload/economy_manager.gd:685` v22_item_pick_mul<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_draw.gd:9`|`tests/integration/test_augment_v22_qa_fix.gd:263` test_c04_applies_only_to_matching_direct_pickups|
|`C05` 일괄 하역|rare · 같은 물건을 한 선반에 최대 4개 더 넣습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1110` _v22_c05_extra<br>`scripts/ui/augment_offer_card.gd:17`|`tests/unit/test_augment_v22_effects.gd:50` test_o02_and_c05_are_registered_as_implemented|
|`C06` 직송 계약|epic · 가방이 가득 차도 선반에 있는 품목은 바로 그 선반으로 보낼 수 있습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1334` _v22_direct_ship|`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`C07` 아공간 하역장|epic · 가방이 가득 찼을 때 적재하면 주변 선반에도 최대 8개를 나눠 넣습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1245` _v22_store_extras|`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`O01` 분류의 미학|normal · 같은 물건이 있는 선반에는 50% 더 멀리서 적재합니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:80` store_mul|`tests/unit/test_augment_v22_effects.gd:108` test_o01_o04_take_o05_multipliers|
|`O02` 진열 완료|normal · 선반을 가득 채우면 다음 줍기에서 2개 더 줍습니다.|`autoload/economy_manager.gd:138` v22_on_shelves_full<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_qa_fix.gd:46` test_direct_mouse_and_space_apply_the_same_effects<br>`tests/integration/test_augment_v22_qa_fix.gd:105` test_shelf_edge_pickup_and_single_shelf_completion<br>`tests/unit/test_augment_v22_effects.gd:49` test_o02_and_c05_are_registered_as_implemented|
|`O03` 정리의 리듬|normal · 같은 선반에 연이어 적재하면 3초간 25% 빨라집니다.|`autoload/economy_manager.gd:112` v22_move_bonus<br>`autoload/economy_manager.gd:276` _v22_store_new<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_effects.gd:75` test_o03_and_d01_move_bonus_while_active<br>`tests/unit/test_augment_v22_effects.gd:90` test_o03_streak_starts_on_second_store_to_same_shelf|
|`O04` 전용 보관함|rare · 한 품목만 2개 이상 둔 선반은 같은 물건을 두 배 거리에서 받습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:82` store_mul<br>`scripts/ui/augment_offer_card.gd:18`|`tests/unit/test_augment_v22_effects.gd:110` test_o01_o04_take_o05_multipliers|
|`O05` 정리의 정석|rare · 한 품목만 둔 선반에서는 두 배 거리에서 꺼낼 수 있습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:89` take_mul|`tests/unit/test_augment_v22_effects.gd:113` test_o01_o04_take_o05_multipliers|
|`O06` 완벽한 진열|epic · 한 품목만 3개 이상 둔 선반에는 같은 물건을 어디서든 넣을 수 있습니다.|`autoload/economy_manager.gd:696` v22_o06_ok<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`O07` 연결된 선반|epic · 같은 품목을 둔 선반끼리 빈칸을 공유합니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1218` _v22_o07_alt|`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`D01` 긴급 출동|normal · 요청이 오면 4초간 35% 빨라집니다.|`autoload/economy_manager.gd:113` v22_move_bonus<br>`autoload/economy_manager.gd:303` v22_on_quest_started<br>`autoload/economy_manager.gd:572` v22_run_to_dict|`tests/integration/test_augment_v22_remaining.gd:134` test_d01_starts_with_real_request_and_combines_with_swift_delivery<br>`tests/integration/test_augment_v22_remaining.gd:302` test_fixed_normal_request_and_queued_timeout_with_delivery_cards<br>`tests/integration/test_augment_v22_remaining.gd:330` test_boss_and_midboss_use_real_portal_and_simultaneous_rewards|
|`D02` 선배송|normal · 요청 물건을 미리 들고 있었다면 배달 후 다음 줍기에서 3개 더 줍습니다.|`autoload/economy_manager.gd:305` v22_on_quest_started<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_remaining.gd:156` test_d02_d03_real_deliveries_consumption_and_failure<br>`tests/integration/test_augment_v22_remaining.gd:302` test_fixed_normal_request_and_queued_timeout_with_delivery_cards<br>`tests/integration/test_augment_v22_remaining.gd:330` test_boss_and_midboss_use_real_portal_and_simultaneous_rewards|
|`D03` 업무 복귀|normal · 배달 성공 후 5초간 줍기 범위가 60% 넓어집니다.|`autoload/economy_manager.gd:284` v22_on_delivery_success<br>`autoload/economy_manager.gd:336` v22_pickup_bonus<br>`autoload/economy_manager.gd:572` v22_run_to_dict|`tests/integration/test_augment_v22_remaining.gd:156` test_d02_d03_real_deliveries_consumption_and_failure<br>`tests/integration/test_augment_v22_remaining.gd:302` test_fixed_normal_request_and_queued_timeout_with_delivery_cards<br>`tests/integration/test_augment_v22_remaining.gd:330` test_boss_and_midboss_use_real_portal_and_simultaneous_rewards|
|`D04` 정시 배송|rare · 제한시간 절반 안에 배달하면 다음 적재에서 최대 4개 더 넣습니다.|`autoload/economy_manager.gd:289` v22_on_delivery_success<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/ui/augment_offer_card.gd:18`|`tests/integration/test_augment_v22_remaining.gd:193` test_d04_time_boundary_and_a07_delivery_trigger<br>`tests/integration/test_augment_v22_remaining.gd:302` test_fixed_normal_request_and_queued_timeout_with_delivery_cards<br>`tests/integration/test_augment_v22_remaining.gd:330` test_boss_and_midboss_use_real_portal_and_simultaneous_rewards|
|`D05` 배송 전용 통로|rare · 요청 물건을 들고 있는 동안 45% 빨라집니다.|`autoload/economy_manager.gd:658` v22_d05_active<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:52` move_bonus|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`D06` 아공간 택배망|epic · 일반 요청 물건을 선반에서 꺼내는 즉시 배달합니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1287` _v22_express|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`D07` 단골 용사|epic · 두 번 연속 배달에 성공하면 다음 줍기와 적재가 각각 6개씩 추가됩니다.|`autoload/economy_manager.gd:291` v22_on_delivery_success<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_remaining.gd:225` test_d07_streak_break_save_restore_and_independent_rewards<br>`tests/integration/test_augment_v22_remaining.gd:302` test_fixed_normal_request_and_queued_timeout_with_delivery_cards<br>`tests/integration/test_augment_v22_remaining.gd:330` test_boss_and_midboss_use_real_portal_and_simultaneous_rewards|
|`A01` 마력 회수|normal · 새 물건 5개를 적재할 때마다 스킬 하나의 대기시간이 2초 줄어듭니다.|`autoload/economy_manager.gd:249` _v22_store_new<br>`autoload/economy_manager.gd:637` v22_blocked<br>`scripts/growth/augment_v22_effects.gd:7`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`A02` 잔류 마력|normal · 액티브 스킬을 쓰면 다음 줍기에서 3개 더 줍습니다.|`autoload/economy_manager.gd:153` v22_a02_arm<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_qa_fix.gd:46` test_direct_mouse_and_space_apply_the_same_effects<br>`tests/integration/test_augment_v22_qa_fix.gd:68` test_failed_cast_leaves_augment_state_untouched<br>`tests/integration/test_augment_v22_remaining.gd:193` test_d04_time_boundary_and_a07_delivery_trigger|
|`A03` 마법 자석|normal · 새 물건 6개를 주우면 다음 줍기 범위가 3배가 됩니다.|`autoload/economy_manager.gd:210` v22_on_direct_pick<br>`autoload/economy_manager.gd:329` v22_pickup_mul<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_qa_fix.gd:89` test_a06_auxiliary_pickups_do_not_charge_a03|
|`A04` 마력 순환|rare · 다른 액티브 스킬을 쓰면 직전 스킬의 남은 대기시간이 20% 줄어듭니다.|`autoload/economy_manager.gd:639` v22_blocked<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1441` _v22_a04_on_use|`tests/integration/test_augment_v22_qa_fix.gd:68` test_failed_cast_leaves_augment_state_untouched<br>`tests/integration/test_augment_v22_remaining.gd:193` test_d04_time_boundary_and_a07_delivery_trigger|
|`A05` 마법진 각인|rare · 새 물건 8개를 적재하면 선반 주변 바닥 물건도 3개까지 정리합니다.|`autoload/economy_manager.gd:254` _v22_store_new<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/ui/augment_offer_card.gd:19`|`tests/integration/test_augment_v22_qa_fix.gd:105` test_shelf_edge_pickup_and_single_shelf_completion|
|`A06` 마법 도서관|epic · 새 물건 10개를 적재하면 다음 수거에서 원하는 품목을 거리 제한 없이 줍습니다.|`autoload/economy_manager.gd:259` _v22_store_new<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_qa_fix.gd:89` test_a06_auxiliary_pickups_do_not_charge_a03<br>`tests/unit/test_augment_v22_draw.gd:69` test_blocked_cards_are_excluded|
|`A07` 아공간 공명|epic · 배달에 성공하면 다음 적재에서 가방 속 물건 최대 6개가 알맞은 선반을 찾아갑니다.|`autoload/economy_manager.gd:297` v22_on_delivery_success<br>`scripts/growth/augment_v22_effects.gd:7`|`tests/integration/test_augment_v22_remaining.gd:193` test_d04_time_boundary_and_a07_delivery_trigger<br>`tests/integration/test_augment_v22_remaining.gd:396` test_late_delivery_does_not_give_d04_and_a07_has_six_item_cap|
|`R01` 비상 근무|normal · 바닥 물건이 한계의 70% 이상이면 25% 빨라집니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/growth/augment_v22_effects.gd:49` move_bonus|`tests/unit/test_augment_v22_effects.gd:121` test_m02_m05_r01_move_bonus|
|`R02` 낙하물 회수|normal · 쓰러져 떨어진 물건을 주우면 같은 사고 물건도 3개 더 줍습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1411` _v22_after_pick<br>`scripts/ui/augment_offer_card.gd:19`|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`R03` 구조 신호|normal · 요청 시간이 25% 이하로 남으면 요청 물건을 두 배 거리에서 꺼냅니다.|`autoload/economy_manager.gd:672` v22_r03_mul<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:674` _near_inventory_shelf|`tests/integration/test_augment_v22_remaining.gd:276` test_r03_inventory_entry_and_taking_at_real_range|
|`R04` 긴급 복구|rare · 쓰러진 물건을 적재하면 같은 사고 물건도 최대 3개 더 넣습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1255` _v22_store_extras|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`R05` 비상 정리반|rare · 바닥 물건이 한계의 70% 이상이면 적재할 때 3개 더 넣습니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1243` _v22_store_extras|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`R06` 최후의 야근|epic · 바닥이 넘치면 한 판에 한 번, 8초의 마지막 정리 기회를 얻습니다.|`autoload/economy_manager.gd:746` v22_r06_start<br>`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/ui/augment_offer_card.gd:20`|`tests/integration/test_augment_v22_qa_fix.gd:208` test_r06_holds_and_delivers_one_intake<br>`tests/unit/test_augment_v22_effects.gd:139` test_r06_last_chance_once_per_run|
|`R07` 재난 복구 매뉴얼|epic · 쓰러진 물건을 직접 주우면 원래 선반으로 돌아갑니다.|`scripts/growth/augment_v22_effects.gd:7`<br>`scripts/storage/storage_room.gd:1305` _v22_try_restore|ID 직접 참조 없음. 공통 경로에 한해 확인.|

## 부록 2. 원본 데이터와 전체 트리

- Git 트리 993개. 685개 UTF-8 텍스트를 읽어 색인했고, PNG 299개는 실제 픽셀을 디코드해 크기·알파를 읽었다. 나머지 9개는 Git 객체·형식 목록으로 확인했다. 텍스트 색인과 파일별 의미·수명 검토는 다른 범위다.
- 확장자별: `.png` 299, `.md` 248, `.uid` 142, `.gd` 140, `.tres` 78, `.import` 34, `.json` 15, `.ogg` 8, `.tscn` 8, `.py` 5, `.cmd` 3, `(없음)` 2, `.txt` 2, `.gdshader` 2, `.sha256` 1, `.ps1` 1, `.log` 1, `.mid` 1, `.bak` 1, `.godot` 1, `.sh` 1.
- 현재 아이템 TRES 77개, 구형 증강 12종, 영구 스킬 전체 최대 강화 비용 1,117 SP (초기화 비용 별도). V2.2 등급 분포 {'normal': 18, 'rare': 12, 'epic': 12}.
- [파일 단위 인벤토리](파일_인벤토리.tsv)에는 전체 경로, blob SHA, 크기와 PNG 알파 범위가 있다. 알파 255~255는 불투명, 0~255는 투명과 불투명 픽셀 모두 포함. 실제 장면에 표시되는지는 코드 참조와 별도로 판단했다.

|던전|전투|입고 범위|수면 초|보스 초|
|---|---:|---|---:|---:|
|1 마을 앞|3|8~12|60|36|
|2 초원 길|3|8~12|60|36|
|3 어두운 숲|4|8~10|60|36|
|4 오래된 광산|4|8~12|60|36|
|5 고대 유적|5|7~11|60|36|
|6 얼음 동굴|5|9~13|60|36|
|7 황야 협곡|6|9~12|60|36|
|8 용암 골짜기|7|9~12|60|36|
|9 마왕성 입구|8|8~12|60|36|
|10 마왕성|9|8~12|60|36|

### 대표 원본 리소스

|원본 경로|크기|알파|참조 및 재사용|
|---|---:|---|---|
|`art/cat_player/player_sheet.png`|256×1024|0~255|`scripts/storage/player_controller.gd:12`|
|`art/ending/cut_1.png`|1280×720|255~255|`scripts/ending/ending.gd:9`|
|`art/floor/floor_tile.png`|16×16|255~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/items/items_sheet.png`|576×560|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/items/potions_sheet.png`|464×144|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/main_menu/background/main_bg.png`|1280×720|255~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/main_menu/logo/logo_ko.png`|592×198|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/shelf/shelf_sheet.png`|576×480|0~255|`scripts/storage/storage_facility.gd:15`|
|`art/ui/augment_v22/common/keys.png`|1280×88|0~255|`scripts/ui/growth_ui.gd:15`|
|`art/ui/augment_v22/common/refresh.png`|64×64|0~255|`scripts/ui/growth_ui.gd:13`|
|`art/ui/augment_v22/common/reroll.png`|608×156|0~255|`scripts/ui/growth_ui.gd:12`|
|`art/ui/augment_v22/common/skip.png`|432×136|0~255|`scripts/ui/growth_ui.gd:14`|
|`art/ui/augment_v22/common/sp.png`|400×136|0~255|`scripts/ui/growth_ui.gd:11`|
|`art/ui/augment_v22/common/title.png`|960×180|0~255|`scripts/ui/growth_ui.gd:10`|
|`art/ui/augment_v22/epic.png`|576×896|0~255|`scripts/ui/augment_offer_card.gd:11`|
|`art/ui/augment_v22/normal.png`|576×896|0~255|`scripts/ui/augment_offer_card.gd:9`|
|`art/ui/augment_v22/rare.png`|576×896|0~255|`scripts/ui/augment_offer_card.gd:10`|
|`art/ui/skill_book27/available.png`|128×128|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/ui/skill_book27/empty.png`|42×42|0~255|`scripts/ui/skill_panel.gd:491` refresh|
|`art/ui/skill_book27/filled.png`|42×42|0~255|`scripts/ui/skill_panel.gd:492` refresh|
|`art/ui/skill_book27/learned.png`|128×128|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/ui/skill_book27/locked.png`|128×128|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
|`art/ui/skill_book27/selected.png`|128×128|0~255|ID 직접 참조 없음. 공통 경로에 한해 확인.|
