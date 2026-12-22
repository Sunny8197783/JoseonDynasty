"""한 판의 난이도 표(night/first_night.tres)를 만든다. 수치는 여기서 고치고 다시 실행한다."""
from pathlib import Path

# 시각, 나오는 간격, 나와 있는 수, 체력 배수, 빠르기 배수
HOURS = [(0, 1.05, 14, 1.0, 1.0), (30, 0.80, 22, 1.0, 1.02), (60, 0.64, 33, 1.15, 1.05), (120, 0.45, 55, 1.5, 1.10),
         (180, 0.34, 80, 2.0, 1.17), (240, 0.23, 118, 2.5, 1.25), (300, 0.17, 155, 3.2, 1.36)]
# 시각, 종류(아래 KINDS의 번호), 수, 몇 쪽, 알리는 말
KINDS = {1: "dalgyal", 2: "dalgyal_big", 3: "subi", 4: "mongdal", 5: "cheonyeo", 6: "dueok"}
SWARM, SMALL, BIG = "귀신 떼가 몰려온다", "잡귀 떼가 달려온다", "커다란 귀신이 온다"
EVENTS = [(45, 3, 8, 1, SMALL), (75, 1, 18, 1, SWARM), (105, 2, 1, 1, BIG), (130, 3, 22, 2, SMALL), (155, 2, 1, 1, BIG),
          (172, 1, 34, 4, SWARM), (200, 2, 2, 2, BIG), (230, 6, 1, 1, "두억시니가 온다"), (272, 3, 32, 4, SMALL)]
# 섞여 나오기 시작하는 시각, 종류, 나오는 귀신 가운데 몫, 한꺼번에 나와 있을 수 있는 수
GUESTS = [(50, 3, 0.14, 20), (85, 4, 0.06, 6), (140, 5, 0.05, 5)]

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
length = 300.0
hours = Array[ExtResource("h")]([{listed("h", HOURS)}])
events = Array[ExtResource("e")]([{listed("e", EVENTS)}])
guests = Array[ExtResource("g")]([{listed("g", GUESTS)}])
sky = SubResource("sky")
"""
(Path(__file__).parents[1] / "night" / "first_night.tres").write_text(s, encoding="utf-8", newline="\n")
