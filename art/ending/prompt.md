# 엔딩 컷 프롬프트 (4컷 코믹 엔딩)

엔딩은 4컷이 연달아 나온 뒤 판 통계 크레딧이 올라간다 (`scripts/ending/ending.gd`).
`cut_1.png` ~ `cut_4.png` 은 완성 그림으로 교체되었다 (1280x720, 16:9, 글자 없음). 2026-12-17 이동: `n00/cut_01.png`, `n00/cut_02_special.png`, `n00/cut_03.png`, `n00/cut_04_special.png`. 구 `cut_3.png` 는 미사용 확인 후 삭제.

2026-12-07: **게임에서 자막을 뺐다.** 아래 "자막" 줄은 컷 내용을 적어 둔 기록이며 화면에는 나오지 않는다.

## 공통 스타일

- 16:9 (1280x720 이상, 16:9 비율 유지), 가로 구도.
- 2D 플랫 일러스트, 굵은 외곽선, 밝은 색감. 코믹 표정 (과장된 눈 · 입).
- 배경 간단히, 인물 중심. 텍스트 (글자 · 말풍선) 는 그림에 넣지 않는다. 게임에도 자막을 두지 않는다.
- 3D 렌더 느낌, 사실적 질감, 흐린 배경 · 사진 느낌은 피한다.
- 공통 negative: text, letters, watermark, signature, 3d render, photorealistic, blurry, extra fingers

## 컷 1: 편지를 꺼냄

- 자막: "용사는 아공간에서 낡은 양피지 편지를 꺼냈다."
- 장면: 용사가 등 뒤의 작은 아공간 주머니 (입구에서 빛이 새는 보따리) 에 손을 넣고, 누렇게 바랜 양피지 두루마리를 꺼내는 순간.
- 인물: 뾰족한 모자, 가죽 망토, 긴장한 눈썹.
- 프롬프트 (English):
  > 2D flat illustration, bold outlines, bright colors, 16:9. A young adventurer hero in a leather cloak and pointed hat pulls a yellowed parchment scroll out of a glowing pocket-dimension bag on his back, light spilling from the bag opening, slightly curious expression, cozy dungeon storage room background, empty lower area for subtitles. No text, no letters.
- 파일: `art/ending/n00/cut_01.png` (2026-12-17 이동)

## 컷 2: 꼬부랑 글씨를 읽음 (사직서)

- 자막: "꼬부랑 글씨를 읽던 용사의 얼굴이 굳는다... 사직서?!"
- 장면: 용사가 두루마리를 펼쳐 읽고 있다. 편지의 글씨는 꼬불꼬불한 가짜 문자 (실제 글자 아님). 눈이 동그래지고 입이 벌어짐.
- 프롬프트 (English):
  > 2D flat illustration, bold outlines, bright colors, 16:9. The same adventurer hero holding a wide parchment scroll open with both hands, reading it with wide shocked eyes and an open mouth, the scroll covered in squiggly fake curly script (no readable letters, no real words), background of a storage room with shelves, empty lower area for subtitles. No readable text.
- 파일: `art/ending/n00/cut_02_special.png` (2026-12-17 이동, 특별판 전용)

## 컷 3: 편지를 구기며 화냄

- 자막: "편지를 구기며 버럭! \"정리는 나 혼자 하라고?!\""
- 장면: 용사가 얼굴이 빨개지고 머리에서 김이 난다. 두 손으로 편지를 꽉 움켜쥐고 구김. 주변에 흩어지는 과장된 효과선 (만화식 분노 마크 · 김).
- 프롬프트 (English):
  > 2D flat illustration, bold outlines, bright colors, 16:9. The adventurer hero with a bright red face and steam rising from his head, crumpling a parchment letter tightly in both fists, comic anger lines and a fierce open-mouthed shout, cartoon anger mark on the forehead, storage room background, empty lower area for subtitles. No text.
- 파일: 삭제됨 (2026-12-17, 미사용 확인). 공용 CUT03 은 `art/ending/n00/cut_03.png`

## 컷 4: 가이드가 해변에서 휴식

- 자막: "그 시각, 가이드는 해변 선베드에 누워 휴식 중이었다."
- 장면: 가이드 캐릭터 (용사를 돕던 가이드, 튜토리얼 캐릭터와 같은 인상) 가 야자수 아래 해변 선베드에 누워 선글라스를 쓰고 음료를 들고 있다. 파도와 모래 배경, 한가로운 분위기.
- 프롬프트 (English):
  > 2D flat illustration, bold outlines, bright colors, 16:9. A cheerful guide character with ears and a relaxed grin lies on a striped beach lounger under a palm tree, wearing sunglasses and holding a tropical drink, blue ocean waves and sand in the background, calm sunny mood, empty lower area for subtitles. No text.
- 파일: `art/ending/n00/cut_04_special.png` (2026-12-17 이동, 특별판 전용)

## 저장 규칙

- 최종 파일은 PNG, 1280x720 이상. 같은 이름으로 덮어쓴다 (코드 변경 없음).
- 생성물 원본은 `art/ending/source/` 에 두고, 게임에는 `art/ending/<엔딩 ID>/cut_NN.png` 만 쓴다 (2026-12-17 명명 규칙).
