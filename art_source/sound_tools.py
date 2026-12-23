"""소리를 자르고 겹치는 도구. 재료는 해원굿 art/audio/src의 CC0 녹음이다."""
import subprocess
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

HERE = Path(__file__).parent
SRC = HERE.parents[1] / "art" / "audio" / "src"
OUT = HERE.parent / "enemy" / "sound"
RATE = 44100


def load(name, pitch=1.0):
    """녹음을 읽어 소리가 시작하는 곳에 맞춘다. pitch가 1보다 작으면 낮고 길어진다."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(SRC / f"{name}.flac"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "float32").astype(float)
    x = x[max(int(np.argmax(np.abs(x) > 0.12 * np.abs(x).max())) - 40, 0):]
    x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    return x / np.abs(x).max()


def band(x, low, high):
    return signal.sosfilt(signal.butter(2, [low, high], "band", fs=RATE, output="sos"), x)


def fade(x, seconds, attack=0.0005):
    t = np.arange(len(x)) / RATE
    return x * np.minimum(t / attack, 1) * np.exp(-t / seconds)


def swish(length, low, high, peak, rng):
    """칼이 공기를 가르는 소리. 높이가 솟았다가 떨어진다."""
    t = np.linspace(0, 1, int(length * RATE))
    noise = rng.normal(size=len(t))
    out = np.zeros(len(t))
    centers = np.geomspace(low, high, 7)
    track = low * (high / low) ** np.where(t < peak, t / peak, 1 - 0.8 * (t - peak) / (1 - peak))
    for c in centers:
        out += band(noise, c * 0.85, c * 1.18) * np.exp(-(np.log(track / c) / 0.28) ** 2)
    out *= np.where(t < peak, (t / peak) ** 2, np.exp(-(t - peak) * 7))
    return out / np.abs(out).max()


def mix(*layers):
    """(소리, 크기, 늦추는 시간)을 겹치고 살짝 눌러 단단하게 한다."""
    total = np.zeros(max(int(late * RATE) + len(x) for x, _, late in layers))
    for x, loud, late in layers:
        start = int(late * RATE)
        total[start:start + len(x)] += x * loud
    total = np.tanh(total * 1.5)
    tail = min(len(total), int(0.03 * RATE))
    total[-tail:] *= np.linspace(1, 0, tail)
    return total / np.abs(total).max() * 0.89


def save(name, x, seconds, folder=OUT):
    x = x[:int(seconds * RATE)].copy()
    x[-1300:] *= np.linspace(1, 0, 1300)
    wavfile.write(folder / f"{name}.wav", RATE, (x * 32767).astype("int16"))
