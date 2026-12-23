# 설정창 변경 요구사항 질문 (Requirements Analysis)

**작성일**: 2026-12-05
**현재 상태 (기준선)**: 커밋 43fd41f 에 1차 구현이 있다 (`requirements.md` SET-01~07, BGM-01~02).
- 그래픽: 전체 화면만
- 사운드: 배경음 켜기 · 음량
- 키보드: 조작 안내 (읽기 전용)
- 언어: 한국어만 (English 는 "준비 중")

아래 질문에 답하면 `requirements.md` 를 갱신하고, 구현 계획 (`plan.md`) 을 다시 짠 뒤 승인을 받고 구현한다.
각 질문의 `[Answer]:` 뒤에 선택지 문자를 적는다. 여러 개를 고를 때는 `A, C` 처럼 적는다.

---

### Question 1: 그래픽 탭에 넣을 항목 (여러 개 선택 가능)

A) 전체 화면 (현재 있음)

B) 창 크기 (1280x720 · 1536x864 · 1920x1080 중 선택)

C) 수직 동기화 (VSync) 켜기/끄기

D) 최대 FPS 제한 (30 · 60 · 무제한)

E) 메뉴 뒤 화면 흐림 (블러) 켜기/끄기

X) Other (please describe after [Answer]: tag below)

[Answer]: A, B, C, D (FPS 선택지는 30 · 60 · 144)

---

### Question 2: 사운드 탭 구성

A) 현재대로: 배경음 켜기 + 배경음 음량

B) 전체 음량 + 배경음 음량 + 효과음 음량 (효과음은 아직 없으므로 슬라이더만 미리 둔다)

C) 전체 음량 + 배경음 음량 (효과음은 효과음을 넣을 때 추가)

X) Other (please describe after [Answer]: tag below)

[Answer]: B

---

### Question 3: 키보드 탭

A) 현재대로: 조작 안내만 보여 준다 (읽기 전용)

B) 키 재지정: 항목을 고르고 새 키를 누르면 바뀐다. "기본값으로" 버튼 포함. 저장된다

C) 키 재지정 + 같은 키가 두 동작에 겹치면 경고하고 막는다

X) Other (please describe after [Answer]: tag below)

[Answer]: C. 같은 키가 겹치면 두 동작의 키를 교환한다

---

### Question 4: 언어 탭

A) 현재대로: 한국어만, English 는 "준비 중" 표시

B) 영어 번역을 실제로 넣는다 (메뉴 · HUD · 튜토리얼 · 아이템 이름 등 전체 문구. 작업량 큼)

C) 우선 메뉴 · 설정창 문구만 영어로 바뀌게 하고, 나머지는 단계적으로 옮긴다

X) Other (please describe after [Answer]: tag below)

[Answer]: C

---

### Question 5: 설정 적용 방식

A) 바꾸는 즉시 적용하고 즉시 저장 (현재 방식)

B) "적용" 버튼을 눌러야 반영, "취소" 로 되돌림

C) 즉시 적용하되, 창 크기 · 전체 화면 변경만 10초 안에 확인하지 않으면 되돌림

X) Other (please describe after [Answer]: tag below)

[Answer]: B

---

### Question 6: 설정창 조작

A) 현재대로: 탭은 마우스 또는 Tab 이동, ESC · P 로 닫기

B) 키보드 전용 게임에 맞춰 Q · E (또는 ←→) 로 탭 전환, ↑↓ 로 항목 이동, ←→ 로 값 변경, ESC 로 닫기

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

### Question 7: 설정창 디자인

A) 현재대로: 어두운 반투명 배경 + 기본 탭 모양

B) 메인 메뉴 버튼과 같은 그림 스타일 (9-슬라이스 패널, 탭도 그림 버튼)

X) Other (please describe after [Answer]: tag below)

[Answer]: A. 필요한 이미지는 art 쪽에 생성 프롬프트용 md 를 추가한다

---

### Question 8: "기본값으로 되돌리기" 버튼

A) 설정창 전체 초기화 버튼 하나 둔다

B) 탭마다 둔다

C) 두지 않는다

X) Other (please describe after [Answer]: tag below)

[Answer]: A
