"""난이도 재기: 두 직업을 여러 밤씩 화면 없이 통째로 돌려, 어디까지 가고 언제 맞고 언제 깨닫는지 적는다.
사용: balance.py <게임 폴더> <밤 수> [job=shaman] [ways=whirl,wall] [as=이름] [시험에 넘길 말...]
ways를 주면 그 갈래를 노리고 싸우게 해서 갈래마다 따로 적는다. ways만 쓰면 열여덟 갈래 모두.
AT_ONCE=4 처럼 환경 변수로 동시에 돌릴 수를 정한다(기본 5)."""
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GODOT = Path.home() / "Desktop/Godot_v4.7.2-stable_win64.exe"
BOSSES = {"gumiho": "구미호", "saja": "저승사자", "dueok": "두억시니"}
LIMIT = 280      # 한 밤을 기다리는 가장 긴 시간(초)
game, many, extra = Path(sys.argv[1]).resolve(), int(sys.argv[2]), sys.argv[3:]


def take(word):
    """'word=a,b'로 준 값들과, 그 말을 뺀 나머지"""
    global extra
    found = [w.split("=", 1)[1].split(",") if "=" in w else [] for w in extra if w.split("=")[0] == word]
    extra = [w for w in extra if w.split("=")[0] != word]
    return found[0] if found else None


JOBS = take("job") or ["swordsman", "shaman"]
WAYS = take("ways")
if WAYS == []:
    WAYS = sorted(p.stem for p in (game / "awaken" / "ways").glob("*.tres"))
WAYS = WAYS or [""]


def night(what):
    job, seed, way = what
    log = game / "art_source" / f"_balance_{job}_{way}{seed}.log"
    words = ["night", f"seed={seed}", f"job={job}", f"as=balance{job}{way}{seed}", *([f"way={way}"] if way else []), *extra]
    try:
        subprocess.run([GODOT, "--headless", "--fixed-fps", "60", "--path", game, "--log-file", log, "--", *words],
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=LIMIT, creationflags=0x08004000)      # 창 없이, 낮은 우선순위로
    except subprocess.TimeoutExpired:
        return job, way, None
    return job, way, log.read_text(encoding="utf-8", errors="replace")


def mean(values):
    return sum(values) / len(values) if values else float("nan")


def tell(title, texts):
    """한 무리의 밤을 몇 줄로 적는다."""
    lasted, levels, hits, dawns, wrong, lost = [], [], [0] * 10, 0, 0, 0
    met, felled, fights = {b: 0 for b in BOSSES}, {b: 0 for b in BOSSES}, {b: [] for b in BOSSES}
    woke, first, took = [], [], {}
    for text in texts:
        end = re.search(r"버틴 시간 (\d+), 레벨 (\d+)", text or "")
        if not end:
            lost += 1
            continue
        wrong += text.count("SCRIPT ERROR") + len(re.findall(r"^ERROR", text, re.M))
        lasted.append(int(end[1]))
        levels.append(int(end[2]))
        dawns += "끝: 새벽" in text
        for at in re.findall(r"맞음 ([\d.]+)", text):
            hits[min(int(float(at) // 60), 9)] += 1
        came = {b: float(t) for b, t in re.findall(r"보스 나타남 (\w+) ([\d.]+)", text)}
        fell = {b: float(t) for b, t in re.findall(r"보스 쓰러짐 (\w+) ([\d.]+)", text)}
        for boss in BOSSES:
            met[boss] += boss in came
            felled[boss] += boss in fell
            if boss in came and boss in fell:
                fights[boss].append(fell[boss] - came[boss])
        opened = re.findall(r"깨달음 (\w+) ([\d.]+)초, 레벨", text)
        woke.append(len(opened))
        first += [float(opened[0][1])] if opened else []
        for weapon, seconds in re.findall(r"깨달음 참 (\w+) [\d.]+초 \((\d+)초 걸림\)", text):
            took.setdefault(weapon, []).append(int(seconds))
    print(f"[{title}] {len(lasted)}밤 평균 {mean(lasted):.0f}초, 새벽 {dawns}, 레벨 {mean(levels):.1f}, 1분마다 맞은 수 {hits}, 오류 {wrong}, 못 끝냄 {lost}")
    print(f"  버틴 시간 {sorted(lasted)}")
    print("  " + " / ".join(f"{name} 만남 {met[b]} 쓰러뜨림 {felled[b]} ({mean(fights[b]):.0f}초)" for b, name in BOSSES.items()))
    print(f"  깨달음 한 밤에 {mean(woke):.1f}개, 첫 깨달음 {mean(first):.0f}초, 차는 데 걸린 시간 " + ", ".join(f"{w} {mean(v):.0f}초({len(v)})" for w, v in sorted(took.items())))


began = time.time()
with ThreadPoolExecutor(int(os.environ.get("AT_ONCE", "5"))) as pool:
    done = list(pool.map(night, [(job, seed, way) for seed in range(1, many + 1) for way in WAYS for job in JOBS]))
for way in WAYS:
    for job in JOBS:
        tell(f"{job} {way}".strip(), [text for j, w, text in done if j == job and w == way])
print(f"{time.time() - began:.0f}초 걸림")
