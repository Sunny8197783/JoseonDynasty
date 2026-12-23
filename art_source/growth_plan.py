"""강화 카드의 단계표(growth/*.tres)를 만든다. 수치는 여기서 고치고 다시 실행한다.
한 단계에 한 가지만 나아지게 적는다. 카드의 말과 수치가 어긋나지 않게 함께 고친다."""
from pathlib import Path

HERE = Path(__file__).parents[1] / "growth"
KINDS = ["more_waves", "big_wave", "fast_blade", "behind", "talismans", "stat", "mend", "bell", "fan", "heaven", "knives", "totem", "tiger", "pool", "deepen", "way"]
STATS = ["power", "pace", "size", "crit", "feet", "pull", "wisdom", "vigor", "guard", "shove"]
AGAIN = [("더 넓게 {}", 1, 1.0, 1, 1.12), ("더 세게 {}", 1, 1.5, 1, 1.12), ("더 넓게 {}", 1, 1.5, 1, 1.25), ("더 세게 {}", 1, 1.7, 1, 1.25),
         ("더 넓게 {}", 1, 1.7, 1, 1.4), ("더 세게 {}", 1, 1.9, 1, 1.4)]
FASTER = [("더 자주 {}", 1, 1, every, 1) for every in (0.92, 0.85, 0.78, 0.72, 0.66, 0.60)]
say = lambda rows, word: [(line.format(word), *rest) for line, *rest in rows]
# 능력치는 단계마다 같은 만큼 오른다. 급소와 목숨은 0에서, 나머지는 1에서 시작한다(player/stats.gd의 PLAIN).
rise = lambda line, first, each, many: [(line, 1, round(first + each * (i + 1), 4), 1, 1) for i in range(many)]
# 이름: (종류, 카드 이름, 직업, [(카드에 보일 말, 수, 세기, 간격, 크기), ...])
CARDS = {
    "more_waves": ("more_waves", "여러 검기", "swordsman", [("검기 한 줄기 더", 1, 0.5, 1, 1), ("옆 검기가 더 세게", 1, 0.8, 1, 1), ("또 한 줄기 더", 2, 0.8, 1, 1), ("옆 검기가 더 세게", 2, 1.0, 1, 1), ("또 한 줄기 더", 3, 1.0, 1, 1)]),
    "big_wave": ("big_wave", "커다란 검기", "swordsman", say(AGAIN, "벤다")),
    "fast_blade": ("fast_blade", "재빠른 칼", "swordsman", say(FASTER, "벤다")),
    "behind": ("behind", "뒤로도 베기", "swordsman", [("등 뒤까지 함께 벤다", 1, 0.7, 1, 1), ("등 뒤를 더 세게", 1, 1.0, 1, 1)]),
    "big_bolt": ("big_wave", "커다란 벼락", "shaman", say(AGAIN, "친다")),
    "fast_bell": ("fast_blade", "잦은 벼락", "shaman", say(FASTER, "떨어진다")),
    "talismans": ("talismans", "부적", "", [("저절로 날아가 맞힌다", 1, 0.7, 1.8, 1), ("더 세게 박힌다", 1, 1.0, 1.8, 1), ("한 장 더", 2, 1.0, 1.8, 1), ("더 자주 던진다", 2, 1.0, 1.5, 1), ("한 장 더", 3, 1.0, 1.5, 1), ("한 장 더", 4, 1.0, 1.5, 1)]),
    "bell": ("bell", "큰 방울", "", [("소리로 둘레를 친다", 1, 0.65, 3.0, 0.85), ("더 넓게 울린다", 1, 0.65, 3.0, 1.0), ("더 세게 울린다", 1, 1.0, 3.0, 1.0), ("더 자주 울린다", 1, 1.0, 2.4, 1.0), ("더 세게 울린다", 1, 1.5, 2.4, 1.0), ("더 세게 울린다", 1, 2.2, 2.4, 1.0)]),
    "fan": ("fan", "부채", "", [("귀신을 멀리 밀어낸다", 1, 0.6, 3.2, 0.85), ("바람이 더 커진다", 1, 0.6, 3.2, 1.0), ("더 세게 부친다", 1, 0.9, 3.2, 1.0), ("더 세게 부친다", 1, 1.5, 3.2, 1.0), ("더 자주 부친다", 1, 1.5, 2.4, 1.0), ("더 세게 부친다", 1, 2.4, 2.4, 1.0)]),
    "heaven": ("heaven", "천벌", "swordsman", [("귀신 머리 위로 벼락", 1, 1.3, 2.8, 1), ("벼락 한 줄기 더", 2, 1.3, 2.8, 1), ("더 세게 내리친다", 2, 1.7, 2.8, 1), ("벼락 한 줄기 더", 3, 1.7, 2.8, 1), ("더 자주 내리친다", 3, 1.7, 2.3, 1), ("벼락 두 줄기 더", 5, 1.7, 2.3, 1)]),
    # 무당은 처음부터 벼락을 부르므로, 같은 카드가 그 벼락을 키운다(세기와 간격은 기본 공격에 곱한다).
    "more_bolts": ("heaven", "천벌", "shaman", [("벼락 한 줄기 더", 1, 1, 1, 1), ("더 세게 내리친다", 1, 1.25, 1, 1), ("벼락 한 줄기 더", 2, 1.25, 1, 1), ("더 자주 내리친다", 2, 1.25, 0.9, 1), ("더 세게 내리친다", 2, 1.5, 0.9, 1), ("벼락 두 줄기 더", 4, 1.5, 0.9, 1)]),
    "knives": ("knives", "신칼", "", [("둘레를 돌며 벤다", 1, 0.9, 1, 1), ("한 자루 더", 2, 0.9, 1, 1), ("한 자루 더", 3, 0.9, 1, 1), ("더 세게 벤다", 3, 1.2, 1, 1), ("한 자루 더", 4, 1.2, 1, 1), ("두 자루 더", 6, 1.2, 1, 1)]),
    "totem": ("totem", "장승", "", [("서서 둘레를 친다", 1, 1.3, 6.2, 0.85), ("더 넓게 울린다", 1, 1.3, 6.2, 1.0), ("더 세게 구른다", 1, 1.8, 6.2, 1.0), ("더 자주 선다", 1, 1.8, 5.0, 1.0), ("하나 더 선다", 2, 1.8, 5.0, 1.0), ("하나 더 선다", 3, 1.8, 5.0, 1.0)]),
    "tiger": ("tiger", "호랑이", "", [("달려와 밟고 간다", 1, 1.6, 6.2, 0.9), ("더 세게 밟는다", 1, 2.1, 6.2, 0.9), ("더 자주 달려온다", 1, 2.1, 5.2, 0.9), ("한 마리 더", 2, 2.1, 5.2, 0.9), ("더 세게 밟는다", 2, 2.8, 5.2, 1.0), ("한 마리 더", 3, 2.8, 5.2, 1.0)]),
    "pool": ("pool", "먹물", "", [("고인 먹물이 태운다", 1, 0.28, 3.6, 0.85), ("한 웅덩이 더", 2, 0.28, 3.6, 0.85), ("더 넓게 고인다", 2, 0.28, 3.6, 1.0), ("더 세게 태운다", 2, 0.40, 3.6, 1.0), ("한 웅덩이 더", 3, 0.40, 3.6, 1.0), ("더 자주 고인다", 3, 0.40, 2.8, 1.0)]),
    "power": ("stat", "힘", "", rise("모든 공격이 세진다", 1, 0.10, 5)),
    "pace": ("stat", "빠른 손", "", rise("모든 공격이 잦아진다", 1, 0.08, 4)),
    "size": ("stat", "넓은 공격", "", rise("모든 공격이 커진다", 1, 0.08, 3)),
    "crit": ("stat", "급소", "", rise("두 배로 때릴 기회", 0, 0.10, 4)),
    "shove": ("stat", "묵직한 손", "", rise("귀신을 더 멀리 민다", 1, 0.20, 3)),
    "fast_feet": ("stat", "날랜 발", "", rise("더 빨리 달린다", 1, 0.05, 4)),
    "pull": ("stat", "넋불 끌기", "", rise("넋불이 멀리서 온다", 1, 0.25, 3)),
    "wisdom": ("stat", "눈썰미", "", rise("경험을 더 얻는다", 1, 0.20, 3)),
    "guard": ("stat", "굳센 몸", "", rise("맞은 뒤 더 오래 안전", 1, 0.25, 3)),
    "vigor": ("stat", "질긴 목숨", "", rise("목숨이 한 획 는다", 0, 1, 2)),
    "mend": ("mend", "숨 고르기", "", []),
    # 깨달음을 키우는 카드의 본. 이름과 그림은 깨달은 갈래의 것으로 바뀐다(awaken/awakening.gd).
    "deepen": ("deepen", "깊은 깨달음", "", [("깨달음이 깊어진다", 1, 1.3, 1, 1), ("깨달음이 더 깊어진다", 1, 1.6, 1, 1)]),
}
PICTURES = {"more_bolts": "heaven"}      # 다른 카드의 그림을 함께 쓰는 것
SHAMAN = ("talismans", "fast_feet", "bell", "fan", "knives")      # 주인공이 나와 무당 그림이 따로 있는 것(cards.py shaman)
PRICES = {"heaven": 80, "tiger": 150}      # 메인 화면의 무구 장에서 엽전으로 여는 것
LINES = {"mend": "잃은 목숨 한 획이 돌아온다"}
for name, (kind, title, job, steps) in CARDS.items():
    s = f'''[gd_resource type="Resource" script_class="Upgrade" load_steps={4 + (name in SHAMAN) + len(steps)} format=3]

[ext_resource type="Script" path="res://growth/upgrade.gd" id="1"]
[ext_resource type="Script" path="res://growth/growth_step.gd" id="3"]
[ext_resource type="Texture2D" path="res://growth/{PICTURES.get(name, name)}.png" id="2"]
'''
    s += (f'[ext_resource type="Texture2D" path="res://growth/shaman/{name}.png" id="4"]\n' if name in SHAMAN else "") + "\n"
    for i, (line, count, force, every, size) in enumerate(steps):
        s += f'[sub_resource type="Resource" id="s{i}"]\nscript = ExtResource("3")\nline = "{line}"\ncount = {count}\nforce = {float(force)}\nevery = {float(every)}\nsize = {float(size)}\n\n'
    s += f'[resource]\nscript = ExtResource("1")\nid = &"{name}"\nkind = {KINDS.index(kind)}\n' + (f"stat = {STATS.index(name.replace('fast_feet', 'feet'))}\n" if kind == "stat" else "") + f'title = "{title}"\n' + ("" if steps else f'line = "{LINES[name]}"\n') + 'picture = ExtResource("2")\n' + ('pictures = Dictionary[StringName, Texture2D]({\n&"shaman": ExtResource("4")\n})\n' if name in SHAMAN else "")
    if steps:
        s += 'steps = Array[ExtResource("3")]([' + ", ".join(f'SubResource("s{i}")' for i in range(len(steps))) + "])\n"
    s += f'job = &"{job}"\n' if job else ""
    s += f"price = {PRICES[name]}\n" if name in PRICES else ""
    (HERE / f"{name}.tres").write_text(s, encoding="utf-8", newline="\n")
print(len(CARDS), "장")
