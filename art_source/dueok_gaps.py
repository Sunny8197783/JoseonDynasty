"""두억시니의 팔과 몸 사이, 주먹 가운데에 남은 하얀 종이 조각을 지운다. dueok_sash.py 다음에 한 번 돌린다(다시 돌려도 그대로다).
팔과 몸 사이는 뚫린 곳이니 비우고, 주먹의 작은 점은 둘레의 먹색으로 메운다."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).parents[1] / "enemy"
WHITE = 196      # 바지와 살보다 밝은, 칠하지 않은 종이
DOT = (14, 180)      # 주먹의 점으로 보는 크기
# 팔과 몸 사이가 뚫린 그림과, 그 틈이 있는 네모(왼쪽, 위, 오른쪽, 아래). 다른 그림의 밝은 곳은 바지와 고름이다.
GAPS = {"drift": (425, 330, 520, 500), "rise": (425, 330, 520, 500), "skid": (425, 330, 520, 500), "slam1": (380, 330, 470, 500), "roar1": (200, 215, 250, 310)}
POSES = "crouch drift leap raise raise1 reel rise roar1 roar2 roar3 run1 run2 skid slam slam1 stomp1 stomp2 sweep1 sweep2 sweep3 walk1 walk2 walk3 walk4 walk5 walk6 walk7 walk8".split()

for pose in POSES:
    path = HERE / f"dueok_{pose}.png"
    art = np.array(Image.open(path).convert("RGBA")).astype(float)
    light, solid = art[..., :3].mean(-1), art[..., 3] > 200
    spots, _ = nd.label((light > WHITE) & solid)
    sizes = np.bincount(spots.ravel())
    changed = []
    for i, where in enumerate(nd.find_objects(spots), 1):
        if sizes[i] <= DOT[0]:
            continue
        near = tuple(slice(max(s.start - 10, 0), s.stop + 10) for s in where)      # 둘레만 떼어 본다
        spot, bright, full = spots[near] == i, light[near], solid[near]
        x, y = (where[1].start + where[1].stop) / 2, (where[0].start + where[0].stop) / 2
        gap = GAPS.get(pose)
        if gap and gap[0] < x < gap[2] and gap[1] < y < gap[3]:
            art[near][nd.binary_dilation(spot, iterations=4) & (bright > 120), 3] = 0
            changed.append(f"비움 {sizes[i]}")
        elif sizes[i] < DOT[1] and y > 330:
            ring = nd.binary_dilation(spot, iterations=7) & ~nd.binary_dilation(spot, iterations=2) & full
            if ring.any() and np.median(bright[ring]) < 125:
                art[near][nd.binary_dilation(spot, iterations=3) & (bright > 125), :3] = np.median(art[near][ring][:, :3], axis=0)
                changed.append(f"메움 {sizes[i]}")
    if changed:
        Image.fromarray(art.clip(0, 255).astype(np.uint8)).save(path, optimize=True)
        print(pose, changed)
