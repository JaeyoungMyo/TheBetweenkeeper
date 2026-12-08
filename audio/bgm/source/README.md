# 배경음 원본 (MIDI) 과 장면별 악기 배치

MIDI 를 주면 `tools/render_bgm.py` 가 트랙 이름 (예: "Piano - ...", "Music Box - ...", "Cello", "Strings", "Percussion") 으로 악기를 알아내고,
아래 장면별 배치에 맞춰 GM 악기 번호를 정해 FluidSynth (FluidR3_GM) 로 OGG 를 만든다. 그 장면에서 쓰지 않는 악기 트랙은 뺀다.
렌더링 끝의 잔향은 곡 앞에 겹쳐 넣어 이음새 없이 반복되고, 음량은 `main_theme.ogg` 에 맞춘다.

```
python3 tools/render_bgm.py audio/bgm/source/<곡>.mid <main|dungeon|sleep|urgent|ending> audio/bgm/<출력>.ogg
```
필요: `apt-get install fluidsynth fluid-soundfont-gm`, `pip install mido numpy`, ffmpeg.

## 악기 배치 (사용자 표, 2026-12-08)

● 사용 / ○ 선택적 사용 / ─ 사용하지 않음

| 악기 (GM) | 메인 | 던전 | 수면 | 긴급 | 엔딩 |
|---|---|---|---|---|---|
| 피아노 (0) | ● | ● | ─ | ● | ● |
| 오르골 (10) | ● | ● | ● | ● | ● |
| 하프 (46) | ● | ─ | ● | ─ | ● |
| 플루트 (73) | ○ | ─ | ● | ─ | ● |
| 첼로 (42) | ─ | ● | ─ | ● | ● |
| 스트링 (48) | ─ | ● | ○ | ● | ● |
| 퍼커션 (채널 10) | ─ | ○ | ─ | ● | ─ |

## 파일

| 원본 | 장면 | 결과 | 게임에서 |
|---|---|---|---|
| `urgent_quest.mid` (긴급 퀘스트 강화판, 112 BPM, 60초) | 긴급 | `audio/bgm/urgent_quest.ogg` | 긴급 요청 중 (BgmService 가 1초 교차) |
| (메인 테마, 이전 렌더링) | 메인 | `audio/bgm/main_theme.ogg` | 평소 |

던전 · 수면 · 엔딩 곡은 MIDI 를 받으면 같은 방법으로 만들고 BgmService 에 장면 전환을 붙인다.
