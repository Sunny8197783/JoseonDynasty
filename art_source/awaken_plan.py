"""무기마다의 깨달음 표(awaken/ways/*.tres 열여덟, awaken/paths/*.tres 열)를 만든다. 말과 수치는 여기서 고치고 다시 실행한다.
무당으로 따로 찍은 비급 그림(awaken/pages/shaman/<id>.png)이 있으면 무당에게는 그것을 보인다.
비급 그림(awaken/pages/<id>.png)과 싸우는 코드(awaken/arts/art_<id>.gd)가 아직 없으면 임시 것을 물린다."""
from pathlib import Path

ROOT = Path(__file__).parents[1]
CROWD, ONE, BOTH = range(3)
HIT, KILL = range(2)
JOBS = ("shaman",)
# id: (이름, 비급에 적는 한마디, 언제 강한가)
WAYS = {
    "stroke": ("한칼", "검이 세 번째마다\n화면을 통째로 가른다", CROWD),
    "heirloom": ("칠성검", "검기를 따르던 별 일곱이\n하나씩 떨어져 박힌다", ONE),
    "storm": ("옮겨붙는 번개", "벼락이 떨어진 자리에서\n옆 귀신에게 옮겨붙는다", CROWD),
    "volley": ("벼락 몰아치기", "벼락이 한 자리에\n다섯 번 거듭 내리꽂힌다", ONE),
    "flame": ("타오르는 부적", "부적이 귀신에게 붙어\n타오르다 터진다", CROWD),
    "fence": ("부적 울타리", "부적 여덟 장이 둘러서서\n닿은 귀신을 멈춘다", BOTH),
    "echo": ("메아리", "방울 소리에 맞은 귀신이\n다시 울려 옆을 친다", CROWD),
    "dance": ("일곱 방울", "방울 일곱이 흩어져\n차례로 울린다", BOTH),
    "whirl": ("돌개바람", "부채 바람이 돌며\n귀신을 빨아들인다", CROWD),
    "wall": ("바람벽", "부채 바람이 벽이 되어\n끝까지 밀어붙인다", ONE),
    "general": ("장군 내림", "신칼을 모아 쥔 장군이\n앞을 크게 쓸어 벤다", ONE),
    "blades": ("칼춤", "신칼이 넓게 퍼졌다가\n다시 모이며 벤다", CROWD),
    "place": ("뿌리내린 장승", "장승의 뿌리가 뻗어\n귀신을 움켜쥔다", CROWD),
    "couple": ("장승 부부", "장승 한 쌍이 마주 서서\n번갈아 땅을 구른다", BOTH),
    "king": ("산의 임금", "임금 호랑이가 달려와\n크게 포효한다", CROWD),
    "guardian": ("산신 호랑이", "호랑이 한 마리가 곁에서\n함께 싸운다", ONE),
    "serpent": ("먹 이무기", "먹물 속에서 이무기가\n솟아 후려친다", ONE),
    "trail": ("먹길", "달린 자리마다\n먹물이 길게 남는다", CROWD),
}
# 파일: (무기, 화면 이름, 처음 쥔 직업, 세는 법, 한 번에 맞힐 수, 몇 번, 두 갈래)
PATHS = {
    "sword": ("sword", "검", "swordsman", HIT, 3, 14, ("stroke", "heirloom")),
    "rite": ("heaven", "천벌", "shaman", HIT, 3, 6, ("storm", "volley")),
    "heaven": ("heaven", "천벌", "swordsman", HIT, 2, 9, ("storm", "volley")),
    "talismans": ("talismans", "부적", "", HIT, 1, 16, ("flame", "fence")),
    "bell": ("bell", "큰 방울", "", HIT, 3, 7, ("echo", "dance")),
    "fan": ("fan", "부채", "", HIT, 3, 8, ("whirl", "wall")),
    "knives": ("knives", "신칼", "", KILL, 1, 26, ("general", "blades")),
    "totem": ("totem", "장승", "", HIT, 3, 5, ("place", "couple")),
    "tiger": ("tiger", "호랑이", "", HIT, 2, 6, ("king", "guardian")),
    "pool": ("pool", "먹물", "", HIT, 1, 32, ("serpent", "trail")),
}
for name, (title, line, good) in WAYS.items():
    art = f"awaken/arts/art_{name}.gd" if (ROOT / f"awaken/arts/art_{name}.gd").exists() else "awaken/art.gd"
    page = f"awaken/pages/{name}.png" if (ROOT / f"awaken/pages/{name}.png").exists() else "awaken/pages/stroke.png"
    line = line.replace("\n", "\\n")
    own = [job for job in JOBS if (ROOT / f"awaken/pages/{job}/{name}.png").exists()]      # 직업마다의 그림
    more = "".join(f'[ext_resource type="Texture2D" path="res://awaken/pages/{job}/{name}.png" id="{job}"]\n' for job in own)
    pages = "pages = Dictionary[StringName, Texture2D]({\n" + ",\n".join(f'&"{job}": ExtResource("{job}")' for job in own) + "\n})\n" if own else ""
    (ROOT / f"awaken/ways/{name}.tres").write_text(f'''[gd_resource type="Resource" script_class="Awakening" load_steps={4 + len(own)} format=3]

[ext_resource type="Script" path="res://awaken/awakening.gd" id="1"]
[ext_resource type="Texture2D" path="res://{page}" id="2"]
[ext_resource type="Script" path="res://{art}" id="3"]
{more}
[resource]
script = ExtResource("1")
id = &"{name}"
title = "{title}"
line = "{line}"
good = {good}
page = ExtResource("2")
{pages}art = ExtResource("3")
''', encoding="utf-8", newline="\n")
for name, (weapon, title, job, how, many, need, ways) in PATHS.items():
    files = "".join(f'[ext_resource type="Resource" path="res://awaken/ways/{w}.tres" id="w{i}"]\n' for i, w in enumerate(ways))
    (ROOT / f"awaken/paths/{name}.tres").write_text(f'''[gd_resource type="Resource" script_class="WeaponPath" load_steps=5 format=3]

[ext_resource type="Script" path="res://awaken/weapon_path.gd" id="1"]
[ext_resource type="Script" path="res://awaken/awakening.gd" id="2"]
{files}
[resource]
script = ExtResource("1")
weapon = &"{weapon}"
title = "{title}"
icon = &"{name}"
job = &"{job}"
how = {how}
many = {many}
need = {need}
ways = Array[ExtResource("2")]([ExtResource("w0"), ExtResource("w1")])
''', encoding="utf-8", newline="\n")
print(len(WAYS), "갈래", len(PATHS), "길")
