"""한 판의 난이도 표(night/first_night.tres)를 만든다. 수치는 여기서 고치고 다시 실행한다.
밤은 10분이고, 8분 36초(LAST_AT)에 떼가 물러가고 두억시니의 싸움터로 넘어간다."""
from pathlib import Path

# 시각, 나오는 간격, 나와 있는 수, 체력 배수, 빠르기 배수
LENGTH, LAST_AT = 600.0, 516.0
HOURS = [(0, 1.00, 16, 1.0, 1.0), (45, 0.86, 23, 1.05, 1.01), (90, 0.78, 28, 1.12, 1.02), (170, 0.62, 42, 1.4, 1.04),
         (210, 0.50, 55, 1.75, 1.05), (270, 0.40, 74, 2.4, 1.07), (340, 0.30, 100, 3.5, 1.10), (380, 0.24, 124, 4.5, 1.13),
         (450, 0.18, 158, 6.2, 1.16), (520, 0.13, 195, 8.5, 1.18)]
# 시각, 종류(아래 KINDS의 번호), 수, 몇 쪽, 알리는 말
KINDS = {1: "dalgyal", 2: "dalgyal_big", 3: "subi", 4: "mongdal", 5: "cheonyeo", 6: "dueok", 7: "gumiho", 8: "saja"}
SWARM, SMALL, BIG = "귀신 떼가 몰려온다", "잡귀 떼가 달려온다", "커다란 귀신이 온다"
# 가운데 보스(구미호, 저승사자) 앞 15초와 뒤 45초에는 떼를 보내지 않는다.
EVENTS = [(60, 3, 8, 1, SMALL), (100, 1, 15, 1, SWARM), (125, 2, 1, 1, BIG), (145, 3, 12, 2, SMALL),
          (170, 7, 1, 1, "구미호가 온다"), (230, 2, 1, 1, BIG), (255, 1, 30, 4, SWARM), (300, 2, 2, 2, BIG), (320, 3, 30, 4, SMALL),
          (340, 8, 1, 1, "저승사자가 온다"), (400, 1, 40, 4, SWARM), (430, 2, 2, 2, BIG), (470, 3, 36, 4, SMALL), (495, 2, 3, 2, BIG)]
# 섞여 나오기 시작하는 시각, 종류, 나오는 귀신 가운데 몫, 한꺼번에 나와 있을 수 있는 수
GUESTS = [(70, 3, 0.14, 24), (195, 4, 0.06, 7), (215, 5, 0.05, 6)]

ROOT = Path(__file__).parents[1]
# 아직 만들지 않은 귀신은 빼고 만든다.
KINDS = {i: name for i, name in KINDS.items() if (ROOT / f"enemy/{name}.tres").exists()}
EVENTS = [event for event in EVENTS if event[1] in KINDS]

s = f"""[gd_resource type="Resource" script_class="NightPlan" load_steps={6 + len(KINDS) + len(HOURS) + len(EVENTS) + len(GUESTS)} format=3]

[ext_resource type="Script" path="res://night/night_plan.gd" id="p"]
[ext_resource type="Script" path="res://night/night_hour.gd" id="h"]
[ext_resource type="Script" path="res://night/night_event.gd" id="e"]
[ext_resource type="Script" path="res://night/night_guest.gd" id="g"]
{"".join(f'[ext_resource type="Resource" path="res://enemy/{name}.tres" id="{i}"]' + chr(10) for i, name in KINDS.items())}
[sub_resource type="Gradient" id="sky"]
offsets = PackedFloat32Array(0, 0.22, 0.6, 0.86, 1)
colors = PackedColorArray(1, 0.98, 0.95, 1, 0.92, 0.91, 0.90, 1, 0.80, 0.79, 0.79, 1, 0.85, 0.84, 0.83, 1, 0.99, 0.95, 0.90, 1)

"""
for i, (at, every, crowd, tough, haste) in enumerate(HOURS):
    s += f'[sub_resource type="Resource" id="h{i}"]\nscript = ExtResource("h")\nat = {float(at)}\nevery = {every}\ncrowd = {crowd}\ntoughness = {tough}\nhaste = {haste}\n\n'
for i, (at, kind, count, sides, words) in enumerate(EVENTS):
    s += f'[sub_resource type="Resource" id="e{i}"]\nscript = ExtResource("e")\nat = {float(at)}\nkind = ExtResource("{kind}")\ncount = {count}\nsides = {sides}\nwarning = "{words}"\n\n'
for i, (at, kind, share, most) in enumerate(GUESTS):
    s += f'[sub_resource type="Resource" id="g{i}"]\nscript = ExtResource("g")\nat = {float(at)}\nkind = ExtResource("{kind}")\nshare = {share}\nmost = {most}\n\n'
listed = lambda letter, rows: ", ".join(f'SubResource("{letter}{i}")' for i in range(len(rows)))
s += f"""[resource]
script = ExtResource("p")
length = {LENGTH}
last = ExtResource("6")
last_at = {LAST_AT}
hours = Array[ExtResource("h")]([{listed("h", HOURS)}])
events = Array[ExtResource("e")]([{listed("e", EVENTS)}])
guests = Array[ExtResource("g")]([{listed("g", GUESTS)}])
sky = SubResource("sky")
"""
(ROOT / "night" / "first_night.tres").write_text(s, encoding="utf-8", newline="\n")
