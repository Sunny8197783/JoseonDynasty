extends Node
## 움직임을 영상으로 확인할 때 쓴다. "-- demo"는 정해진 순서대로 조작하고, "-- fight"는 귀신과 싸운 뒤 끝낸다.

const STEPS := [
	[2.3, []], [1.5, [&"right"]], [2.2, [&"left"]], [1.0, [&"right", &"up"]], [1.0, [&"back"]], [0.3, []],
	[0.5, [&"throw"]], [0.4, [&"right"]], [0.4, [&"right", &"throw"]], [0.5, [&"right"]],
	[0.8, [&"hurt"]], [1.5, [&"down"]], [1.2, [&"left"]], [0.8, []],
]
const FIGHT_SECONDS := 16.0
const MOVES: Array[StringName] = [&"left", &"right", &"up", &"back"]

@export var player: Player
@export var ghosts: GhostPack

var _clock := 0.0


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	set_physics_process(asked.has("fight"))
	if asked.has("fight"):
		seed(3)
	if not asked.has("demo"):
		return
	seed(7)
	for step: Array in STEPS:
		for action: StringName in step[1]:
			Input.action_press(action)
		await get_tree().create_timer(step[0]).timeout
		for action: StringName in step[1]:
			Input.action_release(action)
	get_tree().quit()


## 가까운 귀신에게 다가가다가, 붙으면 돌면서 물러난다.
func _physics_process(delta: float) -> void:
	_clock += delta
	var gap := ghosts.nearest(player.global_position) - player.global_position
	var way := gap.normalized()
	if gap.length() < 190.0:      # 뱀서류답게 피하면서 벤다. 구석에 몰리지 않게 가운데로도 끌린다.
		way = (-way + (player.get_viewport_rect().size * 0.5 - player.global_position) / 260.0 + way.orthogonal() * 0.5).normalized()
	for action in MOVES:
		Input.action_release(action)
	if gap.length() < 420.0 and gap != Vector2.ZERO:
		if absf(way.x) > 0.35:
			Input.action_press(&"right" if way.x > 0.0 else &"left")
		if absf(way.y) > 0.35:
			Input.action_press(&"back" if way.y > 0.0 else &"up")
	if _clock > FIGHT_SECONDS:
		print("처치 %d" % ghosts.felled)
		get_tree().quit()
