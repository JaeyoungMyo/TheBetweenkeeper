# 실행 계획 (Execution Plan) — v1.3 반영 재오픈

**기준**: `requirements.md` (v1.3 반영, 승인 완료 2026-11-30), `아공간_관리인_최종_게임_기획서_Godot_개발명세서_v1.3.md` (v1.3)

## 상세 분석 요약

### 변경 영향 평가
- **사용자에게 보이는 변경**: Yes. 마을 판매 화면, 긴급 요청 시기와 흩뿌림, 도감, 조작 안내 표, 메뉴 항목 변경
- **구조 변경**: Yes. 판매 방식 (판매 퀘스트 → 마을 판매), 요청 구성 (물약 1 + 현존 비잡템, 대기열), 저장 시점 추가
- **데이터 모델 변경**: Yes. 분류별 최소 수량 표 (던전별), 도감 기록 (`meta.cfg`), 저장 필드 (`SaveData` VERSION 5 유지 여부는 설계에서 확정)
- **API 변경**: Yes. `QuestRules.build_lines_from_items`, `VillageRules.load_config(dungeon_no)`, `DungeonRules.spawn_battles(first_battle)`, `DungeonManager._begin_quest`
- **NFR 영향**: 제한적. NFR-01 (프레임) 은 변경 없음. NFR-05 (PBT) 는 새 순수 로직 (요청 구성, 최소 수량, 판정식) 에 적용 필요

### 구현 차이 (요구사항 추적표 기준, 설계에서 맞춤)
| 항목 | 현재 코드 | 목표 |
| --- | --- | --- |
| 운반 개수 | 기본 2, 최대 12 | 기본 1, 증강 · 스킬 합쳐 최대 15 |
| 저장 시점 | 던전 클리어 시 | + 마을 판매 종료 시 |
| 요청 시기 | 세 번째 전투부터 (남은 시간 검사 없음) | 남은 전투 시간이 제한 시간을 채울 때만 시작 |

### 위험 평가
- **위험 수준**: Medium
- **롤백 복잡도**: Moderate (저장 시점과 요청 시기는 독립적으로 되돌릴 수 있음)
- **테스트 복잡도**: Moderate (요청 시기 판정과 저장 왕복은 PBT 대상)

## 워크플로우 시각화

```mermaid
flowchart TD
    Start(["요구사항 승인 (v1.3)"])

    subgraph INCEPTION["🔵 INCEPTION PHASE"]
        WD["Workspace Detection<br/><b>COMPLETED</b>"]
        RA["Requirements Analysis<br/><b>COMPLETED (재오픈 승인)</b>"]
        WP["Workflow Planning<br/><b>COMPLETED (이 문서)</b>"]
        AD["Application Design<br/><b>EXECUTE</b>"]
        UG["Units Generation<br/><b>EXECUTE</b>"]
    end

    subgraph CONSTRUCTION["🟢 CONSTRUCTION PHASE"]
        FD["Functional Design<br/><b>EXECUTE (변경 unit)</b>"]
        NFRA["NFR Requirements<br/><b>SKIP</b>"]
        NFRD["NFR Design<br/><b>SKIP</b>"]
        ID["Infrastructure Design<br/><b>SKIP</b>"]
        CG["Code Generation<br/><b>EXECUTE</b>"]
        BT["Build and Test<br/><b>EXECUTE</b>"]
    end

    subgraph OPERATIONS["🟡 OPERATIONS PHASE"]
        DPL["Deployment Pipeline<br/><b>SKIP</b>"]
        ENV["Environment Provisioning<br/><b>SKIP</b>"]
        DEX["Deployment Execution<br/><b>SKIP</b>"]
        OBS["Observability Setup<br/><b>SKIP</b>"]
        INC["Incident Response<br/><b>SKIP</b>"]
        PERF["Performance Validation<br/><b>SKIP</b>"]
        FBO["Feedback & Optimization<br/><b>SKIP</b>"]
    end

    Start --> WD --> RA --> WP --> AD --> UG --> FD --> NFRA --> NFRD --> ID --> CG --> BT --> End(["완료"])

    style WD fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style RA fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style WP fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style AD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style UG fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style FD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style NFRA fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style NFRD fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style ID fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style CG fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style BT fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style DPL fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style ENV fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style DEX fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style OBS fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style INC fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style PERF fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style FBO fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style Start fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000
    style End fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000
```

## 실행할 Phase

### 🔵 INCEPTION PHASE
- [x] Workspace Detection (COMPLETED)
- [x] Reverse Engineering (SKIPPED: Greenfield)
- [x] Requirements Analysis (COMPLETED, v1.3 재오픈 승인)
- [x] User Stories (COMPLETED, 기존 26개. v1.3 반영은 Units Generation 에서 확인)
- [x] Workflow Planning (COMPLETED)
- [ ] Application Design - **EXECUTE**
  - **근거**: 판매 흐름 (`VillageFlow`), 요청 구성과 대기열 (`QuestRules`, `QuestController`), 요청 시기 판정, 도감 기록 (`MetaService`), 저장 시점 추가는 새 메서드와 컴포넌트 경계가 바뀐다.
- [ ] Units Generation - **EXECUTE**
  - **근거**: 기존 5개 unit 의 범위가 v1.3 으로 바뀌었다 (판매 퀘스트 → 마을 판매, 긴급 요청 재설계, 도감 추가). unit 을 다시 나눠 확인한다.

### 🟢 CONSTRUCTION PHASE
- [ ] Functional Design - **EXECUTE (변경된 unit 만)**
  - **근거**: 복잡한 판정 (요청 시기, 최소 수량 표, 게임오버 기준) 이 있어 unit 별 기능 설계가 필요하다.
- [ ] NFR Requirements - **SKIP**
  - **근거**: 새 NFR 이 없다. NFR-01~07 은 요구사항에 이미 있다.
- [ ] NFR Design - **SKIP**
  - **근거**: NFR 설계 패턴이 필요하지 않다 (단일 데스크톱 빌드).
- [ ] Infrastructure Design - **SKIP**
  - **근거**: 서버와 인프라가 없다. 데스크톱 로컬 저장만 쓴다.
- [ ] Code Generation - **EXECUTE (ALWAYS)**
  - **근거**: 변경된 로직 (요청 구성, 시기 판정, 마을 판매, 도감, 저장 시점, 운반 개수) 을 구현한다.
- [ ] Build and Test - **EXECUTE (ALWAYS)**
  - **근거**: 헤드리스 테스트 (`PBT seed=… tests=N failed=0`) 와 수동 점검 항목 (TEST.md) 을 갱신한다.

### 🟡 OPERATIONS PHASE
- [ ] Deployment Pipeline - **SKIP**
  - **근거**: 배포 대상과 CI 가 없다. 웹 빌드는 이번 범위에서 제외 (D-18).
- [ ] Environment Provisioning - **SKIP**
  - **근거**: 환경을 새로 준비할 필요가 없다.
- [ ] Deployment Execution - **SKIP**
  - **근거**: 확인된 배포 대상이 없다 (데스크톱 빌드는 PC 에서 별도 진행, backlog 로 이월).
- [ ] Observability Setup - **SKIP**
  - **근거**: 운영 서비스가 없다.
- [ ] Incident Response - **SKIP**
  - **근거**: 운영 서비스가 없다.
- [ ] Performance Validation - **SKIP**
  - **근거**: 새 성능 NFR 이 없다. NFR-01 의 프레임 측정은 이전 단계에서 확인했고, 이번 변경은 프레임에 영향이 없다고 본다.
- [ ] Feedback & Optimization - **SKIP**
  - **근거**: 운영 데이터가 없다.

## 패키지 변경 순서
단일 Godot 프로젝트이므로 해당 없음.

## 예상 일정
- **전체 Phase 수**: 실행 6 (Application Design, Units Generation, Functional Design, Code Generation, Build and Test 및 요구사항 재확인 완료)
- **예상 소요**: 설계 · 구현 · 테스트 세션 여러 번 (구체 시간은 unit 수 확정 후)

## 성공 기준
- **주 목표**: v1.3 요구사항 (FR-01~FR-59) 을 구현하고, 기존 헤드리스 테스트를 모두 통과시킨다.
- **핵심 결과물**: 설계 문서 (application-design, units), unit 별 functional design, 코드, 테스트 결과, TEST.md 갱신
- **품질 게이트**:
  - 헤드리스 테스트 전부 통과 (`failed=0`)
  - 요청 구성 · 최소 수량 · 시기 판정 · 저장 왕복에 PBT 테스트 존재 (NFR-05)
  - 요청이 모자라게 나오거나 던전 종료 전에 끝나지 않음을 테스트로 확인 (FR-20, FR-22)
