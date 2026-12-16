# FONT-02-R01 라이선스 증거 (Claude 수집분)

- 목적: 세린의 FONT-02_License_Review.md 에 넘길 원문 사본과 메타데이터. 법률 판정은 하지 않음
- 수집일: 2026-12-16 (컨테이너 시각 기준)
- 수집 방법: 공개 GitHub 저장소를 `git clone --depth 1`. 공식 배포처 (각 제작사 사이트) 는 이 환경에서 접근 불가 (6절)

## 1. 후보별 증거

| 후보 | 출처 (저장소) | 커밋 | 라이선스 파일 | 라이선스 식별 | 확인 상태 |
|---|---|---|---|---|---|
| Pretendard | github.com/orioncactus/pretendard | 7aeb0698819be2b4097dae8ec8fe6a795e5cf3ae (2025-06-28) | packages/pretendard/dist/LICENSE.txt, 저장소 루트 LICENSE | SIL OFL 1.1. 저작권 "Kil Hyung-jin", **Reserved Font Name 'Pretendard'** | 원문 확보. 공식 배포처 스냅샷 미확보 |
| Galmuri | github.com/quiple/galmuri | 71e1cacf1437a11220307120e63e30bc275312d4 (2026-07-12) | ofl.md (영문), ofl-ko.md (한글), dist/LICENSE.txt | SIL OFL 1.1. 저작권 "2019–2025 Lee Minseo". Reserved Font Name 선언 없음 (확인) | 원문 확보. 공식 배포처 스냅샷 미확보 |
| 던파 비트비트체 V2 | 미확보 | - | - | - | **미확보** (6절) |
| 메이플스토리체 | 미확보 | - | - | - | **미확보** (6절) |
| 온글잎 의연체 | 지시에 따라 제외 | - | - | - | 제외 |

## 2. 파일 메타데이터 (analysis/analysis.json 발췌)

| 파일 | SHA256 (앞 16자) | name 1 | name 2 | name 4 | name 5 | name 6 | 굵기 | fsType |
|---|---|---|---|---|---|---|---|---|
| Pretendard-Regular.otf | 3ffbacde6ab8411f | Pretendard | Regular | Pretendard Regular | Version 1.309;Glyphs 3.2 (3225) | Pretendard-Regular | 400 | 0 |
| Pretendard-Bold.otf | 2e91915fab54df71 | Pretendard | Bold | Pretendard Bold | Version 1.309;Glyphs 3.2 (3225) | Pretendard-Bold | 700 | 0 |
| Galmuri11.ttf | e24256f42e43713d | Galmuri11 | Regular | Galmuri11 Regular | Version 2.404;hotconv 1.1.1;makeotfexe 2.6.0 DEVELOPMENT | Galmuri11-Regular | 400 | 0 |
| Galmuri11-Bold.ttf | 45d901e379138dd9 | Galmuri11 | Bold | Galmuri11 Bold | (동일 형식) | Galmuri11-Bold | 700 | 0 |
| Galmuri14.ttf | 6fe6c3fe4369e383 | Galmuri14 | Regular | Galmuri14 Regular | (동일 형식) | Galmuri14-Regular | 400 | 0 |
| Galmuri9.ttf | e84e821b18be15b9 | Galmuri9 | Regular | Galmuri9 Regular | (동일 형식) | Galmuri9-Regular | 400 | 0 |

fsType 0 은 OS/2 기준으로 임베딩 제한이 없다는 뜻이다. 법적 재배포 허용과는 별개이며 세린 검토 대상이다.

## 3. 정책 원문 대조

- 공식 정책 원문 스냅샷 (배포처 웹페이지 기준) 은 **미확보**. 위 원문은 저장소의 LICENSE 파일이다.
- OFL 1.1 원문 본문은 두 저장소에서 같은 판 (Version 1.1, 2007-02-26) 으로 확인됨.

## 4. 게임 적용 시 확인할 조건 (OFL 1.1 기준, 세린 판정 필요)

| 조건 | Pretendard | Galmuri | 비고 |
|---|---|---|---|
| 유료 게임 내 임베딩 | OFL 은 허용하는 것으로 알려짐 (추정) | 동일 (추정) | 세린 검증 |
| 파일 단독 재배포 금지 | OFL 1.1 제3조: 단독 판매 금지 (추정) | 동일 | Steam 패키지 내 포함은 세린 검증 |
| 수정·서브셋 | Reserved Font Name 때문에 수정본에 이름 사용 불가. 서브셋은 수정으로 볼 수 있어 보류 권장 | 이름 예약 없음 | 세린 검증 |
| 고지 의무 | 라이선스 사본 동봉 필요 (추정) | 동일 | 게임 내 크레딧 위치 필요 |

## 5. 기호 누락 (기술 검증 결과, 라이선스와 별개)

Pretendard 에 없는 게임 사용 기호는 `─ ▦ ◈ ✔ ✦ ➜` (아래 6), `↳` 은 debug 용. Galmuri 는 `✔ ✦ ➜` 이 없다. 게임에서 실제 쓰이는 위치는 `FONT-02-R01_Report.md` 의 3절 참고.

## 6. 미확보 항목과 사유

| 항목 | 사유 |
|---|---|
| 메이플스토리체, 던파 비트비트체 V2 공식 파일 | 공식 배포처 (maplestory.nexon.com, dnf.nexon.com) 가 이 세션 네트워크에서 차단됨 (proxy 403). 허용 여부는 사용자 결정 사항 |
| 공식 배포처 정책 원문 스냅샷 | 위와 같은 이유. 저장소 LICENSE 로 대체 |
| 정확한 배포명·버전 (메이플, 던파) | 파일 미확보 |
