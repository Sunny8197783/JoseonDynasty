"""난이도 재기: 두 직업을 여러 판씩 화면 없이 돌려 평균과 맞은 때를 한 줄로 적는다. 사용: balance.py <게임 폴더> <판 수> [시험에 넘길 말...]"""
import os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GODOT = Path.home() / "Desktop/Godot_v4.7.2-stable_win64.exe"
game, many, extra = Path(sys.argv[1]).resolve(), int(sys.argv[2]), sys.argv[3:]
JOBS = [w[4:] for w in extra if w.startswith("job=")] or ["swordsman", "shaman"]
extra = [w for w in extra if not w.startswith("job=")]


def night(what):
    job, seed = what
    log = game / "art_source" / f"_balance_{job}_{seed}.log"
    try:
        subprocess.run([GODOT, "--headless", "--fixed-fps", "60", "--path", game, "--log-file", log, "--", "night", f"seed={seed}", f"job={job}", *extra],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=150, creationflags=0x08004000)      # 창 없이, 낮은 우선순위로
    except subprocess.TimeoutExpired:
        return job, None, "시간 넘김"
    return job, log.read_text(encoding="utf-8", errors="replace"), ""


began = time.time()
with ThreadPoolExecutor(max(2, os.cpu_count() - 3)) as pool:
    done = list(pool.map(night, [(job, seed) for seed in range(1, many + 1) for job in JOBS]))
mean = lambda v: sum(v) / len(v) if v else float("nan")
for job in JOBS:
    lasted, levels, first, hits, when, wrong = [], [], [], [0] * 10, {5: [], 10: [], 15: [], 20: []}, 0
    for _, text, _ in [d for d in done if d[0] == job]:
        end = re.search(r"버틴 시간 (\d+), 레벨 (\d+)", text or "")
        wrong += (text or "ERROR").count("ERROR")
        if not end:
            continue
        lasted.append(int(end[1])); levels.append(int(end[2]))
        struck = [float(x) for x in re.findall(r"맞음 ([\d.]+)", text)]
        first += struck[:1]
        for at in struck:
            hits[min(int(at // 30), 9)] += 1
        for level in when:
            when[level] += [float(x) for x in re.findall(rf"레벨 {level}: ([\d.]+)", text)]
    print(f"{job}: {len(lasted)}판 평균 {mean(lasted):.0f}초, 새벽 {sum(t >= 300 for t in lasted)}, 레벨 {mean(levels):.1f}, 첫 맞음 {mean(first):.0f}초, "
          + " ".join(f"레벨{k} {mean(v):.0f}초" for k, v in when.items()) + f", 30초마다 맞은 수 {hits}, 오류 {wrong}\n  {sorted(lasted)}")
print(f"{time.time() - began:.0f}초 걸림")
