"""큰 방울의 깨달음에 쓰는 두 그림. 방울 고리(player/bell_ring.png)에서 바깥 먹 선 한 줄만 남긴 메아리(awaken/echo_ring.png)와,
큰 방울에서 떨어져 나온 방울 한 알(awaken/bell_orb.png). 방울 알은 player/bell.png의 맨 위 알과 같은 붓으로 다시 그린다."""
import numpy as np
from PIL import Image
from scipy import ndimage

import tone
from paper_cut import INK, ROOT, art, soft


def echo():
    ring = np.asarray(art("player/bell_ring.png")).astype(float)
    high, wide = ring.shape[:2]
    yy, xx = np.mgrid[0:high, 0:wide]
    alpha = ring[..., 3] / 255
    cy, cx = ndimage.center_of_mass(alpha)
    far = np.hypot(yy - cy, xx - cx)
    vivid = ring[..., :3].max(axis=2) - ring[..., :3].min(axis=2)
    near = ndimage.gaussian_filter(((vivid > 40) & (alpha > 0.4)).astype(float), 3) > 0.12      # 노란 줄의 안쪽은 모두 지운다
    turn = np.arctan2(yy - cy, xx - cx)
    bins = ((turn + np.pi) / (2 * np.pi) * 359.99).astype(int)
    edge = np.zeros(360)
    for b in range(360):
        here = (bins == b) & near
        edge[b] = far[here].max() if here.any() else np.nan
    edge = np.where(np.isnan(edge), np.nanmedian(edge), edge)
    edge = ndimage.gaussian_filter1d(ndimage.maximum_filter1d(edge, 5, mode="wrap"), 2, mode="wrap")
    alpha = alpha * np.clip((far - edge[bins]) / 2.0, 0, 1)
    out = Image.fromarray(np.dstack([np.broadcast_to(INK, ring.shape[:2] + (3,)), alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")
    out.save(ROOT / "awaken/echo_ring.png", optimize=True)
    print("메아리", out.size)


def orb(side=112):
    fine = 4
    n = side * fine
    yy, xx = np.mgrid[0:n, 0:n] / (n - 1) * 2.0 - 1.0
    yy = yy - 0.08
    far, turn = np.hypot(xx, yy), np.arctan2(yy, xx)
    rough = 0.010 * soft((n, n), 14)
    disc = np.clip((0.74 - far - rough) * 60, 0, 1)
    streak = np.clip(soft((1, n), (0, 4)) - 0.55, 0, 1) * np.clip(soft((n, n), (70, 4)) + 0.7, 0, 1) * 0.8      # 붓이 마르며 내린 세로 결
    pale = np.array([244.0, 232, 204])
    lit = np.clip((0.12 - np.hypot(xx + 0.50, yy + 0.36)) * 5, 0, 0.6)      # 왼쪽 위의 빈 데
    streak = np.clip(np.maximum(streak, lit), 0, 1)
    body = tone.YELLOW + (pale - tone.YELLOW) * streak[..., None]
    thick = 0.080 + 0.050 * np.cos(turn - 0.35)      # 오른쪽이 굵고 왼쪽 위가 마른 붓 고리
    ring = np.clip((thick - np.abs(far - 0.78) + rough) * 45, 0, 1)
    dry = np.clip(soft((n, n), (3, 30)) - 0.2, 0, 1) * np.clip(np.cos(turn + 2.5), 0, 1)
    ring *= 1 - np.clip(dry * 1.6, 0, 1)
    level = yy - 0.30      # 방울의 벌어진 틈. 곧은 가로 틈과 양끝의 둥근 구멍
    slit = np.clip((0.052 - np.abs(level) + rough * 0.5) * 40, 0, 1) * (np.abs(xx) < 0.46)
    for side_at in (-0.46, 0.46):
        slit = np.maximum(slit, np.clip((0.088 - np.hypot(xx - side_at, level) + rough * 0.5) * 40, 0, 1))
    for belt, fat in ((-0.06, 0.020), (0.05, 0.028)):      # 배를 두른 띠 두 줄
        slit = np.maximum(slit, np.clip((fat - np.abs(yy - belt - 0.05 * (1 - (xx / 0.74) ** 2)) + rough * 0.5) * 40, 0, 1))
    loop = np.clip((0.048 - np.abs(np.hypot(xx, yy + 0.92) - 0.10)) * 45, 0, 1) * (far > 0.76)      # 꿰는 고리
    ink = np.maximum(np.maximum(ring, slit * (disc > 0.5)), loop)
    alpha = np.maximum(disc, ink)
    color = body * (1 - ink[..., None]) + INK * ink[..., None]
    out = Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA").resize((side, side), Image.LANCZOS)
    out.save(ROOT / "awaken/bell_orb.png", optimize=True)
    print("방울 알", out.size)


echo()
orb()
