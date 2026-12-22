"""첫 장면의 소리 둘을 셈으로 만든다: 먹 한 방울이 종이에 뚝 떨어지는 소리와, 먹이 싸악 번지는 소리(menu/sound/*.wav)."""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).parents[1] / "menu/sound"
rng = np.random.default_rng(5)


def band(noise, low, high):
    """소리에서 low~high Hz만 남긴다."""
    spectrum = np.fft.rfft(noise)
    hz = np.fft.rfftfreq(len(noise), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    return np.fft.irfft(spectrum * keep, len(noise))


def write(name, sound, loud):
    sound = sound / np.abs(sound).max() * loud
    sound[-400:] *= np.linspace(1, 0, 400)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1); file.setsampwidth(2); file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


t = np.arange(int(RATE * 0.9)) / RATE
# 물방울이 물속에 만든 공기 방울은 높아지며 운다. 종이에 닿는 둔한 소리를 밑에 깐다.
bubble = lambda at, low, high, fade: np.where(t > at, np.sin(2 * np.pi * np.cumsum(low + (high - low) * np.clip((t - at) / 0.07, 0, 1)) / RATE) * np.exp(-np.maximum(t - at, 0) * fade), 0)
tap = band(rng.normal(size=len(t)), 300, 2600) * np.exp(-t * 130) * 6
thud = np.sin(2 * np.pi * (92 * t + 5 * (1 - np.exp(-t * 40)))) * np.exp(-t * 17)
dry = tap + 0.75 * thud + 0.8 * bubble(0.012, 430, 980, 34) + 0.28 * bubble(0.085, 760, 1500, 46)
room = dry.copy()
for late, soft in ((0.061, 0.20), (0.113, 0.13), (0.187, 0.08), (0.29, 0.045)):      # 빈 방의 울림
    k = int(late * RATE)
    room[k:] += soft * dry[:-k]
write("drop", room, 0.85)

t = np.arange(int(RATE * 2.6)) / RATE
noise = rng.normal(size=len(t))
rise = np.interp(t, [0, 0.12, 0.9, 1.7, 2.6], [0, 0.25, 1.0, 0.55, 0])
crackle = band(rng.normal(size=len(t)) * (rng.random(len(t)) > 0.997), 900, 5200) * 9      # 종이결에 스미는 잔소리
write("spread", rise ** 1.5 * (band(noise, 260, 1500) + 0.55 * band(noise, 1500, 6200) * np.interp(t, [0, 1.0, 2.6], [0.2, 1, 0.1]) + crackle), 0.6)
print("소리 둘")
