#!/usr/bin/env python3
"""MIDI → 반복 재생용 OGG (배경음).

트랙 이름으로 악기를 알아내고, 장면 (main / dungeon / sleep / urgent / ending) 의 악기 배치 표에 맞춰
GM 악기 번호를 정한 뒤 FluidSynth (FluidR3_GM) 로 렌더링한다. 배치 표에서 "사용하지 않음" 인 악기 트랙은 뺀다.
렌더링 끝의 잔향 꼬리는 곡 앞에 겹쳐 넣어 이음새 없이 반복되게 하고, 음량은 기존 배경음 (main_theme) 에 맞춘다.

필요: fluidsynth, fluid-soundfont-gm (/usr/share/sounds/sf2/FluidR3_GM.sf2), ffmpeg, python 패키지 mido · numpy
사용: python3 tools/render_bgm.py <입력.mid> <장면> <출력.ogg> [--ref audio/bgm/main_theme.ogg]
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
        inst = classify(track)
        if inst is None or inst not in plan:
            report.append(f"뺌   {name}  (악기 {inst}, 장면 {scene} 에서 사용하지 않음)")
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
            t.append(m)
        out.tracks.append(t)
        report.append(f"사용 {name}  → {inst} ({'채널 10 퍼커션' if prog is None else f'GM {prog}'})")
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


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("midi")
    ap.add_argument("scene", choices=sorted(SCENES))
    ap.add_argument("out")
    ap.add_argument("--ref", default="audio/bgm/main_theme.ogg", help="음량을 맞출 기존 배경음")
    a = ap.parse_args()
    src = mido.MidiFile(a.midi)
    arranged, report = arrange(src, a.scene)
    print("\n".join(report))
    loop_sec = src.length
    with tempfile.TemporaryDirectory() as d:
        mid = os.path.join(d, "arranged.mid")
        wav = os.path.join(d, "render.wav")
        arranged.save(mid)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", str(RATE), "-F", wav, SOUNDFONT, mid], check=True)
        data = read_wav(wav)
        n = int(round(loop_sec * RATE))
        body = data[:n].copy()
        tail = data[n:]
        if len(tail):  # 잔향 꼬리를 곡 앞에 겹친다 (반복할 때 끊기지 않게)
            k = min(len(tail), n)
            body[:k] += tail[:k]
        target = ref_rms(a.ref)
        if target:
            body *= target / rms(body)
        peak = float(np.max(np.abs(body)))
        if peak > 0.95:
            body *= 0.95 / peak
        fixed = os.path.join(d, "loop.wav")
        write_wav(fixed, body)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", fixed, "-c:a", "libvorbis", "-q:a", "5", a.out], check=True)
    print(f"{a.out}: {loop_sec:.2f}초 반복")
    return 0


if __name__ == "__main__":
    sys.exit(main())
