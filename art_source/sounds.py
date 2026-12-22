"""베는 소리(swing), 맞는 소리(hit), 쓰러지는 소리(kill)를 세 벌씩 만든다. 재료는 해원굿 art/audio/src의 CC0 녹음(출처는 enemy/sound/CREDITS.md)."""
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


for i in range(1, 4):
    rng = np.random.default_rng(i)
    save(f"swing_{i}", mix((swish(0.20, 900, 5200 + 500 * i, 0.28, rng), 0.7, 0), (fade(band(load(f"cloth_flap_0{i}"), 300, 3000), 0.05), 0.25, 0.02)), 0.24)
    tear = band(load(f"paper_tear_b_0{i}"), 1800, 9000)
    save(f"hit_{i}", mix((fade(load(f"smack_body_0{i}", 0.92), 0.07), 0.9, 0), (fade(load(f"drum_hits_low_0{i}", 1.25), 0.06), 0.7, 0), (fade(tear, 0.045), 0.55, 0)), 0.30)
    save(f"kill_{i}", mix((fade(load(f"smack_body_0{i + 4}", 0.78), 0.10), 0.9, 0), (fade(load(f"drum_hits_low_0{i + 2}", 0.95), 0.17), 1.0, 0),
                          (fade(band(load(f"paper_tear_a_0{(1, 5, 7)[i - 1]}"), 1200, 9000), 0.13), 0.75, 0.012), (swish(0.22, 1500, 7500, 0.12, rng), 0.35, 0)), 0.60)

# 경험치와 레벨업(growth/sound). 줍는 소리는 맑은 풍경, 카드는 종이 펼치는 소리와 작은 징, 고르기는 북 한 번
GROW = HERE.parent / "growth" / "sound"
save("pick", mix((fade(load("chime_single_03", 1.5), 0.10), 1.0, 0), (fade(band(load("paper_rustle_02"), 1500, 8000), 0.03), 0.18, 0)), 0.42, GROW)
save("open", mix((fade(load("gong_small_clear", 1.12), 0.55), 0.85, 0), (fade(band(load("paper_rustle_05"), 700, 8000), 0.16), 0.55, 0.03), (fade(load("chime_single_02"), 0.5), 0.35, 0.05)), 1.6, GROW)
save("take", mix((fade(load("drum_hits_low_01", 1.1), 0.14), 1.0, 0), (fade(load("chime_single_04", 1.12), 0.4), 0.45, 0.02), (fade(band(load("paper_rustle_07"), 900, 8000), 0.07), 0.4, 0)), 1.0, GROW)

# 밤(night/sound). 귀신 떼가 오면 북이 점점 빨리 울리고, 새벽에는 큰 종이 한 번 울린다(조선에서 새벽을 알리던 종)
NIGHT = HERE.parent / "night" / "sound"
save("drum", mix(*[(fade(load(f"drum_hits_low_0{1 + i % 5}", 0.82), 0.22), 0.55 + 0.09 * i, late) for i, late in enumerate((0, 0.42, 0.76, 1.02, 1.22))]), 1.9, NIGHT)
save("bell", mix((fade(load("korean_bell_00", 0.8), 2.2, 0.002), 1.0, 0), (fade(load("gong_small_clear", 0.6), 1.4), 0.35, 0)), 5.0, NIGHT)

# 방울과 부채(player/sound). 방울은 작은 방울 여럿이 두 번 찰랑이고 맑은 울림이 남는다. 부채는 천 펼치는 소리와 큰 바람
HAND = HERE.parent / "player" / "sound"
HAND.mkdir(exist_ok=True)
save("bell", mix((fade(load("sleigh_bells_03", 1.1), 0.16), 0.9, 0), (fade(load("sleigh_bells_07", 1.2), 0.22), 1.0, 0.13), (fade(load("chime_single_03", 0.95), 0.40), 0.5, 0.13)), 1.1, HAND)
save("fan", mix((fade(load("whoosh_heavy_00", 1.15), 0.24, 0.03), 1.0, 0), (fade(band(load("cloth_flap_03"), 250, 5000), 0.10), 0.8, 0)), 0.62, HAND)
# 보스: 내려치기는 북과 낮은 징, 나타날 때는 길게 우는 징
save("slam", mix((fade(load("drum_hits_low_02", 0.55), 0.34), 1.0, 0), (fade(load("smack_body_06", 0.6), 0.14), 0.8, 0), (fade(load("gong_low_bash", 0.7), 0.55), 0.55, 0.01)), 1.4)
save("boss", mix((fade(load("gong_low_bash", 0.5), 1.3, 0.004), 1.0, 0), (fade(load("drum_hits_low_04", 0.6), 0.4), 0.8, 0), (fade(load("drum_hits_low_04", 0.55), 0.4), 0.7, 0.34)), 3.2)
# 새 공격(player/sound). 벼락은 찢어지는 소리 뒤에 낮은 북이 구르고, 장승은 통나무와 북, 호랑이는 낮춘 숨소리에 떨림을 준 으르렁, 무당의 방울은 짧게 두 번
def growl(length, rng):
    """목이 떨리는 낮은 울음: 톱니파에 거친 떨림을 주고 입 모양(700Hz, 1.3kHz)을 거친다."""
    t = np.arange(int(length * RATE)) / RATE
    pitch = 62 + 58 * np.exp(-((t - 0.28) / 0.24) ** 2) + 3 * np.interp(t, np.linspace(0, length, 40), rng.normal(size=40))
    phase = np.cumsum(pitch) / RATE
    saw = 2 * (phase % 1) - 1
    rough = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(27 + 9 * np.sin(5 * t)) / RATE)) * rng.uniform(0.7, 1, len(t))
    voice = saw * ndimage_smooth(rough) + 0.5 * rng.normal(size=len(t)) * ndimage_smooth(rough)
    out = band(voice, 70, 420) + 0.8 * band(voice, 550, 900) + 0.35 * band(voice, 1100, 1700)
    out *= np.minimum(t / 0.07, 1) * np.clip((length - t) / (length * 0.55), 0, 1) ** 1.3
    return out / np.abs(out).max()


def ndimage_smooth(x, size=90):
    return np.convolve(x, np.ones(size) / size, "same")


rng = np.random.default_rng(77)
crackle = band(rng.normal(size=int(0.5 * RATE)) * (rng.random(int(0.5 * RATE)) > 0.55), 1500, 11000)
save("thunder", mix((fade(crackle / np.abs(crackle).max(), 0.045), 0.8, 0), (fade(load("paper_tear_a_05", 0.7), 0.09), 0.8, 0), (fade(load("smack_body_06", 0.6), 0.10), 0.8, 0.004),
                    (fade(load("drum_hits_low_02", 0.5), 0.42), 1.0, 0.01), (fade(load("gong_low_bash", 0.45), 0.5, 0.02), 0.45, 0.03)), 1.3, HAND)
save("totem", mix((fade(load("wood_block_b_02", 0.42), 0.10), 0.7, 0), (fade(load("drum_hits_low_03", 0.72), 0.22), 1.0, 0), (fade(load("smack_body_05", 0.6), 0.09), 0.7, 0)), 0.7, HAND)
save("tiger", mix((growl(1.0, rng), 1.0, 0), (fade(load("breath_deep_02", 0.6), 0.6, 0.05), 0.35, 0.05)), 1.0, HAND)
save("rite", mix((fade(load("sleigh_bells_05", 1.25), 0.10), 1.0, 0), (fade(load("sleigh_bells_09", 1.35), 0.14), 0.8, 0.10)), 0.45, HAND)
