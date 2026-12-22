# 결함 주입 (mutation) 검증

제품 코드를 일부러 망가뜨려 기존 테스트가 잡는지 확인한다. 정상 테스트 · `verify_all.sh` · `ship.sh` 에는 포함되지 않는다. 테스트 품질 검토가 필요할 때만 수동 실행한다 (정책: `TEST.md` 의 "테스트 운영 정책").

```
tools/mutation.sh --list                 # 변이 목록
tools/mutation.sh --check                # 적용 위치만 확인 (Godot 실행 안 함)
tools/mutation.sh                        # 전체 변이, 관련 테스트로 판정
tools/mutation.sh --module save          # 모듈 선택 (save · settlement · gameplay)
tools/mutation.sh --id S01 --id E02      # 변이 선택
tools/mutation.sh --id E03 --full        # 두 러너 전체로 판정
tools/mutation.sh --out <디렉터리>       # 요약 (summary.md · summary.json) 위치
```

- 저장소 밖 임시 사본에서만 바꾸고 끝나면 지운다. 저장소와 실제 `user://` 는 바뀌지 않는다.
- 커밋되지 않은 제품 코드 변경이 있으면 중단한다. 테스트 파일은 작업 중인 내용을 그대로 쓴다.
- 판정: `KILLED` (테스트 Assertion 실패) · `SURVIVED` · `EQUIVALENT` (정의에 `equivalent` 사유가 있고 통과) · `INVALID` (파싱 · 런타임 · 환경 오류) · `TIMEOUT` · `NOT RUN`.
- 탐지율 = KILLED / (KILLED + SURVIVED + TIMEOUT).
- 종료 코드: 0 전부 탐지 · 1 살아남음 / 무효 있음 · 2 정상 코드 기준 테스트 실패 · 3 정의 · 적용 위치 오류.

## 변이 추가

`mutations.json` 에 `id` · `module` · `desc` · `file` · `find` (정확히 1곳) · `replace` · `tests` (`TEST_ONLY` 값 목록) · `save_safety` (저장 안전 러너 실행 여부) 를 적는다. 제품 코드가 바뀌어 `find` 가 맞지 않으면 도구가 중단하므로 정의를 고친다.
