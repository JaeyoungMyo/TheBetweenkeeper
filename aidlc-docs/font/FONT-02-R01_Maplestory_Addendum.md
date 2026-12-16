# FONT-02-R01 추가: 메이플스토리체 업로드 파일 검증

- 입력: 사용자 업로드 `MaplestoryFont_TTF.zip` (SHA256 `4aaa464d6d7a31d3f3d23dddeefada69064300087b5ea5ebc575952594b5755a`, 901,650 bytes)
- 내용: `Maplestory Bold.ttf`, `Maplestory Light.ttf` 2개. 라이선스 텍스트 파일 없음
- 원본 파일은 저장소에 커밋하지 않음 (권리 보류 상태, 재배포 금지)
- 게이트 판정: **보류**. 권리 조건을 확인하지 못함

## 1. 파일 메타데이터

| 항목 | Maplestory Bold.ttf | Maplestory Light.ttf |
|---|---|---|
| SHA256 | d57eaff48a793ff872a0f33bba2943d058d07c81ed64c68054858a287b85811a | 6d51d8e576f77b01914095aa1f69f9d37c16d93fe940d748962867f218442ba9 |
| name 1 / 2 | Maplestory / Bold | Maplestory / Light |
| name 4 / 6 | Maplestory Bold / MaplestoryBold | Maplestory Light / MaplestoryLight |
| name 5 | Version 1.0.0; Build Release; | 동일 |
| name 0 (저작권) | Copyright (c) 2017 NEXON-Maplestory. All rights reserved. Font designed by FONTRIX Inc. | 동일 |
| name 7 (상표) | Maplestory Bold is a registered trademark of NEXON-Maplestory. | Maplestory Light is a registered trademark of NEXON-Maplestory. |
| name 9 (디자이너) | Park Young-rak; Kim Jung-Jin; | 동일 |
| name 11 (URL) | http://maplestory.nexon.com | 동일 |
| name 13 (라이선스 설명) | 비어 있음 | 비어 있음 |
| name 14 (라이선스 URL) | 없음 | 없음 |
| 굵기 (usWeightClass) | 700 | 300 |
| fsType | 8 (Editable embedding) | 8 |
| 글리프 수 | 12,261 | 12,261 |
| 한글 완성형 | 11,172 / 11,172 | 11,172 / 11,172 |
| 자모 | 94 / 350 | 94 / 350 |
| ASCII | 95 / 95 | 95 / 95 |
| 게임 기호 누락 | ✔ ✦ ➜ ↳ – | 동일 |
| 가변 폰트 | 아님 | 아님 |

## 2. 해석

- 굵기는 **Light (300) 와 Bold (700) 두 개뿐**이다. Regular (400) 와 Medium 은 없다.
- 한글 완성형은 전부 들어 있다. 게임 사용 한글 738종은 누락 없음 (확인).
- 기호 누락은 Pretendard, Galmuri 와 같은 방식으로 폴백이 필요하다.
- fsType 8 은 편집 가능 임베딩 허용을 뜻한다. 재배포 허용과는 별개다.

## 3. 권리 판정이 보류인 이유

| 확인 항목 | 결과 |
|---|---|
| 라이선스 파일 (텍스트) | 없음 |
| 라이선스 식별 (name 13 · 14) | 비어 있음 |
| 저작권자 | NEXON-Maplestory (name 0), 디자인 FONTRIX Inc. |
| 상표 고지 | "registered trademark of NEXON-Maplestory" (name 7) |
| 업로드 출처 | 사용자 제공. 공식 배포처 여부 미확인. 업로드 파일의 원출처 확인 필요 |
| 상업 이용 · 재배포 · 임베딩 허용 근거 | **없음** (파일 내부에서 확인되지 않음) |

지시서 기준 "불명확한 권리는 보류". 따라서 Maplestory 는 현재 **사용 가능으로 판정하지 않는다**. 공식 약관 (maplestory.nexon.com 또는 넥슨 정책 페이지) 원문 확보가 필요하고, 이 환경에서는 해당 도메인이 차단되어 있다.

## 4. 이번 단계에서 하지 않은 것

- 원본 파일의 저장소 커밋 (권리 미확인)
- 변환, 서브셋, 리네임
- FONT-03 샘플 렌더 (B 구성) 제작. 권리 확인 전이라 보류

## 5. 다음 단계

1. 업로드 zip 의 출처 (어디서 받았는지) 확인
2. 넥슨 공식 폰트 이용 약관 원문 확보 (사용자가 원문을 제공하거나, 차단 해제 후 확보)
3. 세린이 약관 대조 후 게이트 판정
