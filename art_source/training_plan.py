"""수련 표(growth/training/*.tres)를 만든다. 수치와 값은 여기서 고치고 다시 실행한다."""
from pathlib import Path

ROOT = Path(__file__).parents[1]
STATS = ["power", "pace", "size", "crit", "feet", "pull", "wisdom", "vigor", "guard", "shove"]
# 이름: (화면 이름, 한마디, 능력치, 그림, 한 단계에 오르는 만큼, 단계마다의 값)
ROWS = {
    "power": ("힘", "모든 공격이 세진다", "power", "power", 0.03, [30, 60, 100, 150]),
    "pace": ("빠른 손", "모든 공격이 잦아진다", "pace", "pace", 0.03, [30, 60, 100, 150]),
    "feet": ("날랜 발", "더 빨리 달린다", "feet", "fast_feet", 0.02, [40, 80, 140]),
    "vigor": ("질긴 목숨", "목숨이 한 획 는다", "vigor", "vigor", 1.0, [250]),
    "pull": ("넋불 끌기", "넋불이 멀리서 온다", "pull", "pull", 0.10, [30, 60, 100, 150]),
    "wisdom": ("눈썰미", "경험을 더 얻는다", "wisdom", "wisdom", 0.05, [30, 60, 100, 150]),
}
out = ROOT / "growth" / "training"
out.mkdir(exist_ok=True)
for name, (title, line, stat, picture, each, prices) in ROWS.items():
    (out / f"{name}.tres").write_text(f'''[gd_resource type="Resource" script_class="Training" load_steps=3 format=3]

[ext_resource type="Script" path="res://growth/training.gd" id="1"]
[ext_resource type="Texture2D" path="res://growth/{picture}.png" id="2"]

[resource]
script = ExtResource("1")
id = &"{name}"
title = "{title}"
line = "{line}"
picture = ExtResource("2")
stat = {STATS.index(stat)}
each = {each}
prices = Array[int]({prices})
''', encoding="utf-8", newline="\n")
files = "".join(f'[ext_resource type="Resource" path="res://growth/training/{n}.tres" id="t{i}"]\n' for i, n in enumerate(ROWS))
(out / "book.tres").write_text(f'''[gd_resource type="Resource" script_class="TrainingBook" load_steps={3 + len(ROWS)} format=3]

[ext_resource type="Script" path="res://growth/training_book.gd" id="1"]
[ext_resource type="Script" path="res://growth/training.gd" id="2"]
{files}
[resource]
script = ExtResource("1")
trainings = Array[ExtResource("2")]([{", ".join(f'ExtResource("t{i}")' for i in range(len(ROWS)))}])
''', encoding="utf-8", newline="\n")
print(len(ROWS), "수련")
