# 아공간 관리인 v0.19.0 수동 QA 검토

- 기준 master `c93f24f433bbf4916a8fda955277a4a196457196`
- 검증 개발 커밋 `df69f4c7536999032f282e257c48d27126653150`
- 공식 Godot 4.7.2, v0.19.0, 격리 테스트 프로필
- 기준 전체 372/0 → 추가 후 380/0. 증강 67/0은 전체에 포함된다.
- 227개 열린 ID 중 AUTO_PASS 75, AGENT_PASS 8, HUMAN_REQUIRED 22, PARTIAL 86, FAIL 3, BLOCKED 1, NOT_TESTED 15, OUT_OF_SCOPE 17.
- B-12 원문 133개 중 60개 실행 근거로 완료. 사람이 확인할 23개 중 1개는 이 환경에서 만들 수 없는 배포 빌드의 실제 PC 확인이다. 개발자 후속 104개와 구분했다.

## 근거

- [전체 264 ID 매핑](../docs/qa/manual-v019-mapping.md)
- [재실행 및 V019-QA-01~03 오류 보고서](../docs/qa/manual-v019-evidence.md)
- [사용자 체크리스트와 실행 순서](../TEST.md)
- [주요 실제 실행 결과](verification-summary.txt)

QA 브랜치가 없어져도 테스트와 상세 매핑은 개발 문서에 남는다. 아래 원본 PNG는 Godot 뷰포트에서 저장했다. 판매·게임오버 중 일부는 해당 화면의 실제 콜백을 사용해 재현했다. 소리는 Dummy 드라이버로 실행했다.

## 실제 렌더링

| 상황 | 캡처 |
| --- | --- |
| 메인·설정 1280×720 | [메인](screenshots/01-main-1280.png) · [설정](screenshots/02-settings-1280.png) |
| 스킬 1920×1080 | [스킬](screenshots/03-skills-1920.png) |
| 튜토리얼·메뉴 1280×720 | [튜토리얼](screenshots/04-tutorial-1280.png) · [ESC](screenshots/05-pause-1280.png) |
| D1 두 번째 전투 요청 | [요청](screenshots/06-request-1280.png) |
| 증강 세 등급·다른 창 크기 | [레어 1280×720](screenshots/07-rare-1280.png) · [일반 1536×864](screenshots/08-normal-1536.png) · [에픽 16:10 창](screenshots/09-epic-16x10.png) |
| 디버그·마을·게임오버 | [디버그](screenshots/10-debug-1280.png) · [마을](screenshots/11-village-1280.png) · [게임오버](screenshots/12-game-over-1280.png) |
