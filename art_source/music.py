"""밤에 흐르는 장단(night/music/*.ogg). 북과 장구는 CC0 녹음(출처는 night/music/CREDITS.md), 거문고 소리는 줄 튕기는 셈으로 만든다.
세 겹이 같은 길이로 함께 돈다. 굿거리(calm) 위에 자진모리(drive), 그 위에 휘모리(rush)를 얹어, 게임이 겹마다 소리만 키우면 장단이 빨라진다.
한 박은 0.6초, 한 장단은 네 박. 사용: music.py"""
import subprocess
from pathlib import Path

import numpy as np

from sound_tools import RATE, band, fade, load

OUT = Path(__file__).parents[1] / "night" / "music"
BEAT = 0.6
BARS = 8
LONG = BEAT * 4 * BARS
rng = np.random.default_rng(12)


def tape():
    return np.zeros(int(LONG * RATE))


def put(track, sound, at, loud=1.0):
    """끝을 넘어간 울림은 처음으로 돌려 이어 붙인 자리가 들리지 않게 한다."""
    where = (int((at % LONG + rng.normal(0, 0.003)) * RATE) + np.arange(len(sound))) % len(track)
    np.add.at(track, where, sound * loud * rng.uniform(0.88, 1.06))


LOW = [fade(load(f"drum_hits_low_0{i}", 0.92), 0.30) for i in range(7)]
BUK = [fade(load(f"drum_hits_low_0{i}", 0.66), 0.42) for i in range(4)]
HIGH = [fade(band(load(f"drum_hits_dry_0{i}", 1.9), 350, 6500), 0.055) for i in range(7)]
STICK = [fade(load(f"drum_sticks_{i:02d}", 0.8), 0.03) for i in range(8)]
GONG = fade(load("gong_low_bash", 0.62), 1.7, 0.012)


def kung(track, at, loud=1.0):
    put(track, LOW[rng.integers(7)], at, 0.8 * loud)


def deok(track, at, loud=1.0):
    put(track, HIGH[rng.integers(7)], at, 0.62 * loud)
    put(track, STICK[rng.integers(8)], at, 0.16 * loud)


def deong(track, at, loud=1.0):
    kung(track, at, loud)
    deok(track, at + 0.004, 0.8 * loud)


def gideok(track, at, loud=1.0):
    deok(track, at - 0.055, 0.35 * loud)
    deok(track, at, loud)


def roll(track, at, loud=1.0):
    """더러러러: 채가 튀며 잦아든다."""
    for i, gap in enumerate((0, 0.085, 0.16, 0.225, 0.28)):
        deok(track, at + gap, loud * (0.6 - 0.09 * i))


def string(pitch, seconds, bend=0.0, loud=1.0):
    """거문고 줄 하나: 술대로 뜯는 소리와, 뜯은 뒤 눌러 떠는 농현."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    tone = np.zeros(n)
    sway = 0.010 * np.sin(2 * np.pi * 4.7 * t) * np.clip((t - 0.22) / 0.35, 0, 1) + bend * np.exp(-((t - 0.16) / 0.10) ** 2)
    turn = 2 * np.pi * np.cumsum(pitch * (1 + sway)) / RATE
    for k in range(1, 13):
        tone += np.sin(k * turn * (1 + 0.00012 * k * k)) / k ** 1.25 * np.exp(-t * (0.9 + 0.62 * k)) * abs(np.sin(np.pi * k * 0.13))
    pick = band(rng.normal(size=n), 700, 4200) * np.exp(-t / 0.012)
    tone = tone / np.abs(tone).max() + 0.28 * pick / np.abs(pick).max()
    return tone * np.minimum(t / 0.0015, 1) * np.minimum((seconds - t) / 0.05, 1) * loud


def save(name, track, level):
    track = np.tanh(track / np.abs(track).max() * 1.35)
    track *= level / np.abs(track).max()
    raw = (track * 32767).astype("int16").tobytes()
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{name}.ogg")], input=raw, check=True)
    print(name, f"{len(track) / RATE:.2f}초", f"크기 {np.sqrt((track ** 2).mean()):.3f}")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    calm, drive, rush = tape(), tape(), tape()
    third = BEAT / 3

    # 굿거리: 두 마디에 한 장단. 덩 기덕 쿵 더러러러 / 쿵 기덕 쿵 더러러러
    for round_ in range(BARS // 2):
        at = round_ * BEAT * 8
        put(calm, GONG, at, 0.42 if round_ % 2 == 0 else 0.0)
        for i, stroke in enumerate((deong, gideok, kung, roll, kung, gideok, kung, roll)):
            stroke(calm, at + i * BEAT, 0.62 if stroke is not roll else 0.5)
        put(calm, BUK[0], at, 0.55)
    # 거문고: 육자배기 가락의 뼈대(떠는 미, 평평한 라, 꺾는 도-시). 드문드문 뜯어 여백을 둔다
    E, A, B, C, LOW_E = 82.4, 110.0, 123.5, 130.8, 41.2
    phrase = [(0, LOW_E * 2, 2.8, 0), (3, A, 1.4, 0), (5, C, 1.2, -0.055), (6.5, B, 1.0, 0), (8, A, 2.6, 0), (12, E, 2.4, 0), (16, A, 1.6, 0), (18, C, 1.0, -0.055),
              (19, A, 1.2, 0), (21, E, 2.2, 0), (24, LOW_E * 2, 1.6, 0), (26, B, 0.9, 0), (27, A, 1.6, 0), (30, E, 1.4, 0.03)]
    for beat, pitch, seconds, bend in phrase:
        put(calm, string(pitch, seconds, bend), beat * BEAT, 0.62)

    # 자진모리: 덩 . . 덩 . . 덩 . 덕 쿵 덕 .
    for bar in range(BARS):
        at = bar * BEAT * 4
        last = bar % 4 == 3
        for step, stroke, loud in [(0, deong, 1.0), (3, deong, 0.72), (6, deong, 0.85), (8, deok, 0.6), (9, kung, 0.9), (10, deok, 0.75)]:
            stroke(drive, at + step * third, loud)
        if last:
            roll(drive, at + 11 * third, 0.8)
        put(drive, BUK[bar % 4], at, 0.75)
        put(drive, BUK[(bar + 1) % 4], at + 6 * third, 0.45)

    # 휘모리: 덩 . 덕덕 쿵덕 쿵. 큰북이 박마다 받친다
    half = BEAT / 4
    for turn in range(BARS * 2):
        at = turn * BEAT * 2
        for step, stroke, loud in [(0, deong, 1.0), (2, deok, 0.6), (3, deok, 0.72), (4, kung, 0.95), (5, deok, 0.66), (6, kung, 0.8), (7, deok, 0.4)]:
            stroke(rush, at + step * half, loud)
        for beat in range(2):
            put(rush, BUK[(turn + beat) % 4], at + beat * BEAT, 0.9)
        if turn % 8 == 0:
            put(rush, GONG, at, 0.5)
    save("calm", calm, 0.72)
    save("drive", drive, 0.72)
    save("rush", rush, 0.80)
