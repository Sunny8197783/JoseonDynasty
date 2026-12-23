extends Node
## 비급에 실을 그림을 찍는 자동 시험. "page=whirl"이면 빈 종이 위에 주인공과 귀신 몇만 두고 그 깨달음을 쓴다.
## 화면 표시와 풍경은 감춘다. 귀신은 쓰러지지 않고 느리게 다가온다. "solo"를 더하면 둘만, "run"을 더하면 주인공이 구불구불 달린다.
## "big"을 더하면 귀신 몇 대신 두억시니 하나가 오른쪽에 선다. "job=shaman"이면 무당으로. 자르고 다듬는 것은 art_source/way_page.py

const SPOTS: Array[Vector2] = [Vector2(-215, -60), Vector2(-150, 95), Vector2(190, -95), Vector2(230, 60), Vector2(75, 150), Vector2(-60, -165), Vector2(-300, 40), Vector2(120, -190)]

## "big"일 때 두억시니가 서는 자리
const BIG_AT := Vector2(262, 40)
## 장군의 주먹과 두억시니의 주먹이 붙어 보이지 않게 더 떼어 놓는다.
const BIG_APART := Vector2(58, 0)
## 무당은 벼락을 여럿 부르므로 귀신을 이만큼 더 멀리 세워 주인공이 묻히지 않게 한다.
const SHAMAN_FAR := 1.4

## "run"이면 이 차례로 달린다: 쪽들, 몇 초
const RUN: Array[Array] = [[[&"right"], 0.55], [[&"right", &"up"], 0.35], [[&"up"], 0.25], [[&"left", &"up"], 0.4], [[&"left"], 0.75], [[&"left", &"back"], 0.4], [[&"back"], 0.3], [[&"right", &"back"], 0.45], [[&"right"], 0.6]]

@export var awakenings: Awakenings
@export var ghosts: GhostPack


func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("page="):
			_set_up.call_deferred(word.trim_prefix("page="), OS.get_cmdline_user_args().has("solo"), OS.get_cmdline_user_args().has("big"))


func _set_up(id: String, few: bool, big: bool) -> void:
	seed(4)
	var path: WeaponPath = $"../DemoAwaken"._path_with(id)
	$"../DemoAwaken"._arm(path.weapon)
	$"../Run".hide()
	$"../Landmarks".hide()
	awakenings.night.process_mode = PROCESS_MODE_DISABLED
	awakenings.growth.first_need = 1e9
	awakenings.player.health.endless = true
	ghosts.toughness = 1e7
	ghosts.haste = 0.12
	ghosts.crowd = 0
	if big:
		_stand(ghosts.call_at(preload("res://enemy/dueok.tres"), awakenings.player.position + BIG_AT), BIG_AT + (BIG_APART if id == "general" else Vector2.ZERO))
	var far := SHAMAN_FAR if awakenings.player.job.id == &"shaman" else 1.0
	for spot: Vector2 in [] if big else SPOTS.slice(0, 2) if few else SPOTS:
		ghosts.call_at(ghosts.kind, awakenings.player.position + spot * far)
	await get_tree().create_timer(1.0, false).timeout
	awakenings.wake(path, path.way(id))
	var art: Art = awakenings.arts[path.weapon]
	if id == "general":      # 장군의 칼이 두억시니에게 가리지 않게
		art._blade.z_index = 4
		art._fist.z_index = 4
	if id == "guardian":      # 곧은 칼자국이 호랑이의 얼굴을 지나지 않게
		for ghost: Ghost in ghosts._awake:
			ghost.body._cut.self_modulate.a = 0.0
	while OS.get_cmdline_user_args().has("run"):
		for leg in RUN:
			for action: StringName in leg[0]:
				Input.action_press(action)
			await get_tree().create_timer(leg[1], false).timeout
			for action: StringName in leg[0]:
				Input.action_release(action)


## 두억시니가 덤비지 않고 그 자리에 서 있게 한다.
func _stand(boss: Ghost, at: Vector2) -> void:
	await get_tree().create_timer(0.5, false).timeout
	ghosts.set_physics_process(false)
	boss.modulate.a = 1.0
	boss.global_position = awakenings.player.position + at
	ghosts.omens.wipe()
