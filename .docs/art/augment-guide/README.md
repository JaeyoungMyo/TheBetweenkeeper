# 증강 상세 가이드 제작 관리대장 (AUGMENT-GUIDE-01)

상위 업무: AUGMENT-GUIDE-01 (증강 42종 도감 상세 가이드). 이 문서는 개별 업무방에서도 동일하게 참조한다.

## 1. 공통 원칙

- 증강 42종을 한 종씩 순차 제작한다.
- 정적 이미지, GIF, 텍스트 중 필요한 표현만 채택한다. 표현 유형은 종마다 대표와 확정한다.
- 기존 뚱냥이 외형과 게임 화풍을 유지한다.
- 이미지와 GIF에는 언어와 밸런스 수치를 직접 넣지 않는다. 문구는 데이터로 분리해 번역 때 이미지를 다시 만들 필요가 없게 한다.
- 도감 전용 상세 가이드다. 증강 선택 카드는 바꾸지 않는다.
- 정적 이미지 기본 표시 규격은 448×252px (16:9) 이다.
- 승인 전 콘텐츠를 임의로 확정하지 않는다. 콘텐츠 제작 승인과 게임 연동 상태를 별도 열로 관리한다.
- 증강 효과 데이터와 밸런스 수치는 이 관리대장에서 바꾸지 않는다.

## 2. 파일

| 파일 | 내용 |
|---|---|
| `augment_guide_registry.csv` | 42종 전체 등록. 제작 · 승인 · 구현 상태 |
| `augment_guide_content.csv` | 로케일별 콘텐츠 (한국어 `ko`). 다국어는 행을 추가한다 |
| 게임 런타임 데이터 | `data/augments/augment_guide_v22.json` (키는 증강 ID). 이 관리대장과 같은 내용을 게임이 읽는다 |
| 리소스 | `assets/art/ui/augment/guide/<id 소문자>.png`. GIF 유형은 `<id 소문자>/f00.png…` 프레임과 첫 프레임 대체 이미지 |
| GIF 원본 | `.docs/art/augment-guide/source/` (게임 빌드에 포함되지 않음) |

관리대장 (.docs) 과 런타임 데이터 (data/) 는 분리한다. 두 곳의 내용이 다르면 게임 데이터가 우선하며, 어긋남은 이 관리대장을 고쳐 맞춘다.

## 3. registry 열

id, name_ko, family, rarity, guide_type, static_image_status, gif_status, text_status, art_approval, content_status, implementation_status, asset_path, implementation_sha, updated_at, notes

## 4. 상태 정의

| 상태 열 | 값 | 의미 |
|---|---|---|
| static_image_status, gif_status | TODO | 미착수 |
| | IN_PROGRESS | 제작 중 |
| | APPROVED | 대표 승인 완료 |
| | NOT_REQUIRED | 해당 표현 불필요 (예: 정적 이미지만 쓰는 종의 GIF) |
| | UNDECIDED | 필요 여부 미결정 (임의 확정 금지) |
| text_status, content_status | TODO / IN_PROGRESS / APPROVED / DONE | 문구 작성 · 승인 · 게임 반영 |
| art_approval | PENDING / APPROVED / REJECTED | 대표의 이미지 승인 여부 |
| implementation_status | NOT_STARTED / IN_PROGRESS / DONE | 게임 도감 연동 상태. DONE 은 master 병합과 공식 검증 통과 뒤에만 |
| guide_type | STATIC_IMAGE / GIF / TEXT_ONLY / UNDECIDED | 채택한 표현 유형 |

## 5. 현재 상태

- M01 빈손의 자유: 정적 이미지 · 문구 대표 승인. 게임 연동 완료 (DONE).
- M02 가벼운 발걸음: 정적 이미지 · 문구 대표 승인 (B안). 구현 · 병합 완료 (DONE).
- M03 도움닫기: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- M04 바람의 주머니: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- M05 황금 동선: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- M06 질풍가도: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- M07 공간 도약: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C01 끼워 담기: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C02 만차 출발: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C03 마지막 한 짐: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C04 묶음 배송: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C05 일괄 하역: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- C06 직송 계약: GIF (6프레임 · 320ms) · 문구 대표 승인. 구현 · 병합 완료 (DONE). 이전 시제품 (`claude/c06-guide-prototype`) 과 별개의 승인 콘텐츠다.
- C07 아공간 하역장: GIF (6프레임 · 320ms) · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O01 분류의 미학: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O02 진열 완료: GIF (6프레임 · 320ms) · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O03 정리의 리듬: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O04 전용 보관함: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O05 정리의 정석: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O06 완벽한 진열: 정적 이미지 · 문구 대표 승인. 구현 · 병합 완료 (DONE).
- O07 연결된 선반: 정적 이미지 · 문구 대표 승인. 구현 완료, 병합 대기 (IN_PROGRESS).
- 나머지 21종: 전부 미착수 (TODO / UNDECIDED / NOT_STARTED).
- C06 직송 계약 시제품 (`claude/c06-guide-prototype`) 은 참고 자료이며 승인 콘텐츠로 집계하지 않는다.

## 6. 갱신 방법

1. 대표 승인이 나면 해당 행의 승인 열을 APPROVED 로 바꾸고 `updated_at` 을 기록한다.
2. 구현 병합 뒤 `implementation_status` 를 DONE 으로, `implementation_sha` 에 병합 SHA 를 적는다.
3. 행을 추가하거나 ID 를 바꾸지 않는다. 증강 42종 ID 는 `data/augments/augments_v22.json` 과 일치해야 한다.

## 7. 수정 이력

| 날짜 | 증강 | 수정 | 근거 |
|---|---|---|---|
| 2026-12-24 | M07 공간 도약 (R01) | 주의 문구를 "선반을 닫으면 효과가 사라지며, 보자기를 다시 가득 채우면 발동합니다." 로 교체. 이미지 · 효과 · 팁 유지 | 대표 수정 지시서 AUGMENT-GUIDE-01-M07-R01 |
| 2026-12-26 | C07 아공간 하역장 (R01) | 승인 GIF 교체: 좌우 선반에 같은 종류(회복약 · 수정)가 처음부터 놓인 연출. 원본 `source/C07_approved_r01.gif` (이전 원본 보존). 문구 · 코드 유지 | 대표 지시 (이미지 변경 후 병합 승인) |
| 2026-12-26 | C07 아공간 하역장 (R02) | 대표가 최종 GIF 재지정 (678×380, 여백 없이 표시). 원본 `source/C07_approved_r02.gif`. 문구 · 코드 유지 | 대표 지시 |
