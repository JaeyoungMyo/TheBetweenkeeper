#!/usr/bin/env python3
"""MIDI 한 곡 → 장면별 악기 구성 OGG 5개 (배경음).

곡은 하나이고 상황 (메인 / 던전 / 수면 / 긴급 / 엔딩) 이 바뀌면 악기만 바뀐다. 트랙 이름으로 원래 악기를 알아내고,
장면의 악기 배치 표에서 그 악기를 쓰면 그대로, 안 쓰면 대신할 악기 (SUBSTITUTES 순서) 로 바꾼다.
"선택적 사용" 악기로 바꾸면 세기를 줄이고, 대신할 악기가 없으면 (예: 퍼커션) 그 장면에서는 뺀다.
5개 모두 길이가 같아 (곡 길이, 잔향 꼬리는 곡 앞에 겹침) 게임에서 동시에 돌리며 음량만 바꾸면 박자가 맞는다.
음량은 장면마다 기존 배경음 크기에 맞춘 뒤 SCENE_LEVEL_DB 만큼 더하고 뺀다 (수면은 조용히, 긴급은 조금 크게).

필요: fluidsynth, fluid-soundfont-gm (/usr/share/sounds/sf2/FluidR3_GM.sf2), ffmpeg, python 패키지 mido · numpy
사용: python3 tools/render_bgm.py <입력.mid> <출력 폴더> [--name theme] [--ref <음량 기준 ogg>]
      → <출력 폴더>/<name>_main.ogg, _dungeon, _sleep, _urgent, _ending
"""
import argparse
import os
import subprocess
import sys
import tempfile
import wave

import mido
import numpy as np

SOUNDFONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
RATE = 44100

# 악기 → GM 악기 번호 (0 부터). 퍼커션은 채널 10 (index 9) 을 쓴다
PROGRAMS = {
    "piano": 0,       # Acoustic Grand Piano
    "musicbox": 10,   # Music Box (오르골)
    "harp": 46,       # Orchestral Harp
    "flute": 73,      # Flute
    "cello": 42,      # Cello
    "strings": 48,    # String Ensemble 1
    "percussion": None,
}

# 트랙 이름에 들어 있으면 그 악기로 본다 (먼저 맞는 것)
KEYWORDS = [
    ("musicbox", ["music box", "musicbox", "오르골", "celesta", "glock"]),
    ("piano", ["piano", "피아노"]),
    ("harp", ["harp", "하프"]),
    ("flute", ["flute", "플루트", "피리"]),
    ("cello", ["cello", "첼로", "bass"]),
    ("strings", ["string", "스트링", "violin", "viola", "현악"]),
    ("percussion", ["percussion", "퍼커션", "drum", "kick", "snare", "tick"]),
]

# 장면별 악기 배치 (사용자 표, 2026-12-08). "use" = 사용 (●), "opt" = 선택적 사용 (○), 없으면 사용하지 않음 (─)
SCENES = {
    "main":    {"piano": "use", "musicbox": "use", "harp": "use", "flute": "opt"},
    "dungeon": {"piano": "use", "musicbox": "use", "cello": "use", "strings": "use", "percussion": "opt"},
    "sleep":   {"musicbox": "use", "harp": "use", "flute": "use", "strings": "opt"},
    "urgent":  {"piano": "use", "musicbox": "use", "cello": "use", "strings": "use", "percussion": "use"},
    "ending":  {"piano": "use", "musicbox": "use", "harp": "use", "flute": "use", "cello": "use", "strings": "use"},
}

# 장면에서 원래 악기를 안 쓰면 대신할 악기 (앞에서부터, "사용" 을 먼저 찾고 없으면 "선택적 사용")
SUBSTITUTES = {
    "piano": ["piano", "harp", "musicbox", "strings"],
    "musicbox": ["musicbox", "piano", "harp"],
    "harp": ["harp", "piano", "musicbox"],
    "flute": ["flute", "musicbox", "strings", "piano"],
    "cello": ["cello", "harp", "piano", "strings"],
    "strings": ["strings", "flute", "harp", "cello", "piano"],
    "percussion": ["percussion"],
}
## 장면별 음량 (기준 배경음 크기 대비 dB)
SCENE_LEVEL_DB = {"main": 0.0, "dungeon": 0.0, "sleep": -5.0, "urgent": 1.5, "ending": 0.0}
## "선택적 사용" 악기로 연주할 때 세기 배율
OPTIONAL_VELOCITY = 0.6


def pick(inst: str, plan: dict) -> tuple[str | None, float]:
    for want in ("use", "opt"):
        for cand in SUBSTITUTES.get(inst, [inst]):
            if plan.get(cand) == want:
                return cand, (1.0 if want == "use" else OPTIONAL_VELOCITY)
    return None, 0.0


# GM 악기 번호로 악기를 짐작할 때 (트랙 이름에 단서가 없을 때)
def _from_program(p: int) -> str | None:
    if p <= 7:
        return "piano"
    if 8 <= p <= 15:
        return "musicbox"
    if p == 46:
        return "harp"
    if 72 <= p <= 79:
        return "flute"
    if p in (42, 43, 32, 33, 34, 35):
        return "cello"
    if 40 <= p <= 51:
        return "strings"
    return None


def classify(track: mido.MidiTrack) -> str | None:
    name = " ".join(m.name for m in track if m.type == "track_name").lower()
    for inst, words in KEYWORDS:
        if any(w in name for w in words):
            return inst
    if any(getattr(m, "channel", -1) == 9 for m in track):
        return "percussion"
    for m in track:
        if m.type == "program_change":
            return _from_program(m.program)
    return None


def arrange(src: mido.MidiFile, scene: str) -> tuple[mido.MidiFile, list[str]]:
    plan = SCENES[scene]
    out = mido.MidiFile(type=src.type, ticks_per_beat=src.ticks_per_beat)
    report = []
    free = [c for c in range(16) if c != 9]
    for track in src.tracks:
        notes = any(m.type == "note_on" for m in track)
        if not notes:
            out.tracks.append(track)
            continue
        name = next((m.name for m in track if m.type == "track_name"), "(이름 없음)")
        orig = classify(track)
        inst, vel = pick(orig, plan) if orig else (None, 0.0)
        if inst is None:
            report.append(f"  뺌   {name}  ({orig}: {scene} 에서 대신할 악기 없음)")
            continue
        if inst == "percussion":
            ch, prog = 9, None
        else:
            ch, prog = free.pop(0), PROGRAMS[inst]
        t = mido.MidiTrack()
        if prog is not None:
            t.append(mido.Message("program_change", channel=ch, program=prog, time=0))
        for m in track:
            if m.type == "program_change":
                # 원래 악기 바꾸기는 지우고, 시간만 다음 메시지로 넘긴다
                if m.time:
                    t.append(mido.MetaMessage("marker", text="", time=m.time))
                continue
            if hasattr(m, "channel"):
                m = m.copy(channel=ch)
            if m.type == "note_on" and m.velocity > 0 and vel < 1.0:
                m = m.copy(velocity=max(1, int(m.velocity * vel)))
            t.append(m)
        out.tracks.append(t)
        swap = "" if inst == orig else f" (원래 {orig})"
        soft = " · 약하게" if vel < 1.0 else ""
        report.append(f"  사용 {name}  → {inst}{swap}{soft}")
    return out, report


def read_wav(path: str) -> np.ndarray:
    with wave.open(path) as w:
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        return data.reshape(-1, w.getnchannels())


def write_wav(path: str, data: np.ndarray) -> None:
    pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(data.shape[1])
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def rms(data: np.ndarray) -> float:
    return float(np.sqrt(np.mean(np.square(data))) + 1e-9)


def ref_rms(path: str) -> float | None:
    if not path or not os.path.exists(path):
        return None
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, "ref.wav")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", path, "-ar", str(RATE), "-ac", "2", wav], check=True)
        return rms(read_wav(wav))


def render(arranged: mido.MidiFile, loop_sec: float, d: str) -> np.ndarray:
    mid = os.path.join(d, "arranged.mid")
    wav = os.path.join(d, "render.wav")
    arranged.save(mid)
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", str(RATE), "-F", wav, SOUNDFONT, mid], check=True)
    data = read_wav(wav)
    n = int(round(loop_sec * RATE))
    body = np.zeros((n, data.shape[1]), dtype=np.float32)
    m = min(n, len(data))
    body[:m] = data[:m]
    tail = data[n:]
    if len(tail):  # 잔향 꼬리를 곡 앞에 겹친다 (반복할 때 끊기지 않게)
        k = min(len(tail), n)
        body[:k] += tail[:k]
    return body


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("midi")
    ap.add_argument("out_dir")
    ap.add_argument("--name", default="theme")
    ap.add_argument("--ref", default="assets/audio/bgm/main_theme.ogg", help="음량을 맞출 기존 배경음 (긴급 구성 기준)")
    a = ap.parse_args()
    src = mido.MidiFile(a.midi)
    loop_sec = src.length
    os.makedirs(a.out_dir, exist_ok=True)
    bodies = {}
    with tempfile.TemporaryDirectory() as d:
        for scene in SCENES:
            arranged, report = arrange(src, scene)
            print(f"[{scene}]")
            print("\n".join(report))
            bodies[scene] = render(arranged, loop_sec, d)
        target = ref_rms(a.ref) or rms(bodies["urgent"])
        for scene, body in bodies.items():
            gain = target / rms(body) * (10 ** (SCENE_LEVEL_DB[scene] / 20.0))
            peak = float(np.max(np.abs(body))) * gain
            if peak > 0.95:
                gain *= 0.95 / peak
            fixed = os.path.join(d, f"{scene}.wav")
            write_wav(fixed, body * gain)
            out = os.path.join(a.out_dir, f"{a.name}_{scene}.ogg")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", fixed, "-c:a", "libvorbis", "-q:a", "5", out], check=True)
            print(f"{out}: {loop_sec:.2f}초 반복")
    return 0


if __name__ == "__main__":
    sys.exit(main())
