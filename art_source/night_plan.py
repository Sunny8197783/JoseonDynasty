"""한 판의 난이도 표(night/first_night.tres)를 만든다. 수치는 여기서 고치고 다시 실행한다."""
from pathlib import Path

# 시각, 나오는 간격, 나와 있는 수, 체력 배수, 빠르기 배수
HOURS = [(0, 1.05, 14, 1.0, 1.0), (30, 0.70, 28, 1.15, 1.04), (60, 0.55, 42, 1.4, 1.08), (120, 0.36, 75, 2.6, 1.18),
         (180, 0.25, 115, 5.0, 1.30), (240, 0.18, 155, 10.0, 1.42), (300, 0.13, 190, 19.0, 1.55)]
# 시각, 종류(1 보통, 2 큰 것), 수, 몇 쪽, 알리는 말
SWARM, BIG = "귀신 떼가 몰려온다", "커다란 귀신이 온다"
EVENTS = [(60, 1, 24, 1, SWARM), (90, 2, 1, 1, BIG), (120, 1, 36, 2, SWARM), (150, 2, 2, 2, BIG),
          (180, 1, 48, 4, SWARM), (210, 2, 3, 1, BIG), (240, 1, 60, 4, SWARM), (270, 2, 4, 4, BIG)]

s = f"""[gd_resource type="Resource" script_class="NightPlan" load_steps={7 + len(HOURS) + len(EVENTS)} format=3]

[ext_resource type="Script" path="res://night/night_plan.gd" id="p"]
[ext_resource type="Script" path="res://night/night_hour.gd" id="h"]
[ext_resource type="Script" path="res://night/night_event.gd" id="e"]
[ext_resource type="Resource" path="res://enemy/dalgyal.tres" id="1"]
[ext_resource type="Resource" path="res://enemy/dalgyal_big.tres" id="2"]

[sub_resource type="Gradient" id="sky"]
offsets = PackedFloat32Array(0, 0.22, 0.6, 0.86, 1)
colors = PackedColorArray(1, 0.97, 0.93, 1, 0.88, 0.89, 0.94, 1, 0.74, 0.77, 0.87, 1, 0.80, 0.80, 0.87, 1, 0.98, 0.90, 0.84, 1)

"""
for i, (at, every, crowd, tough, haste) in enumerate(HOURS):
    s += f'[sub_resource type="Resource" id="h{i}"]\nscript = ExtResource("h")\nat = {float(at)}\nevery = {every}\ncrowd = {crowd}\ntoughness = {tough}\nhaste = {haste}\n\n'
for i, (at, kind, count, sides, words) in enumerate(EVENTS):
    s += f'[sub_resource type="Resource" id="e{i}"]\nscript = ExtResource("e")\nat = {float(at)}\nkind = ExtResource("{kind}")\ncount = {count}\nsides = {sides}\nwarning = "{words}"\n\n'
listed = lambda letter, rows: ", ".join(f'SubResource("{letter}{i}")' for i in range(len(rows)))
s += f"""[resource]
script = ExtResource("p")
length = 300.0
hours = Array[ExtResource("h")]([{listed("h", HOURS)}])
events = Array[ExtResource("e")]([{listed("e", EVENTS)}])
sky = SubResource("sky")
"""
(Path(__file__).parents[1] / "night" / "first_night.tres").write_text(s, encoding="utf-8", newline="\n")
