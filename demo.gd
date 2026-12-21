extends Node
## 움직임을 확인할 때 쓰는 자동 조작. "-- demo" 정해진 동작, "-- fight" 귀신과 싸우기,
## "-- edges" 맵 네 끝까지 달리기, "-- crowd" 귀신 200마리로 속도 재기.

const STEPS := [
	[2.3, []], [1.5, [&"right"]], [2.2, [&"left"]], [1.0, [&"right", &"up"]], [1.0, [&"back"]], [0.3, []],
	[0.5, [&"throw"]], [0.4, [&"right"]], [0.4, [&"right", &"throw"]], [0.5, [&"right"]],
	[0.8, [&"hurt"]], [1.5, [&"down"]], [1.2, [&"left"]], [0.8, []],
]
const EDGES := [[7.8, [&"left", &"up"]], [3.0, [&"left"]], [15.0, [&"right"]], [9.5, [&"back"]], [1.0, []]]
const FIGHT_SECONDS := 16.0
const CROWD := 200
const CROWD_SECONDS := 20.0
## 처음 몇 초는 불러오느라 느리므로 재지 않는다.
const WARM_UP := 3.0
const MOVES: Array[StringName] = [&"left", &"right", &"up", &"back"]

@export var player: Player
@export var ghosts: GhostPack

var _clock := 0.0
var _crowd := false
var _last_tick := 0
var _frames := PackedFloat32Array()


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	_crowd = asked.has("crowd")
	set_physics_process(asked.has("fight") or _crowd)
	set_process(_crowd)
	if asked.has("fight") or _crowd:
		seed(3)
	if _crowd:
		for i in CROWD:
			ghosts.call_one.call_deferred()
	elif asked.has("demo"):
		seed(7)
		_play(STEPS)
	elif asked.has("edges"):
		seed(7)
		_play(EDGES)


func _play(steps: Array) -> void:
	for step: Array in steps:
		for action: StringName in step[1]:
			Input.action_press(action)
		await get_tree().create_timer(step[0]).timeout
		for action: StringName in step[1]:
			Input.action_release(action)
		print("발 위치 %s, 보이는 곳 %s" % [player.position.round(), ghosts.camera.seen()])
	get_tree().quit()


## 가까운 귀신에게 다가가다가, 붙으면 돌면서 물러난다.
func _physics_process(delta: float) -> void:
	_clock += delta
	var gap := ghosts.nearest(player.global_position) - player.global_position
	var way := gap.normalized()
	if gap.length() < 190.0:      # 뱀서류답게 피하면서 벤다. 구석에 몰리지 않게 가운데로도 끌린다.
		way = (-way + (player.arena.ground().get_center() - player.global_position) / 1400.0 + way.orthogonal() * 0.5).normalized()
	for action in MOVES:
		Input.action_release(action)
	if gap != Vector2.ZERO:
		if absf(way.x) > 0.35:
			Input.action_press(&"right" if way.x > 0.0 else &"left")
		if absf(way.y) > 0.35:
			Input.action_press(&"back" if way.y > 0.0 else &"up")
	if _clock > (CROWD_SECONDS if _crowd else FIGHT_SECONDS):
		print("처치 %d" % ghosts.felled)
		if _crowd:
			_report()
		get_tree().quit()


func _process(_delta: float) -> void:
	while ghosts.count() < CROWD and _clock > 0.1:
		ghosts.call_one()
		if ghosts.full():
			break
	var now := Time.get_ticks_usec()
	if _clock > WARM_UP:
		_frames.append((now - _last_tick) / 1000.0)
	_last_tick = now


func _report() -> void:
	_frames.sort()
	var total := 0.0
	for frame in _frames:
		total += frame
	print("귀신 %d마리, 화면 %d장, 평균 %.2fms, 느린 1%% %.2fms, 가장 느린 것 %.2fms" % [
		ghosts.count(), _frames.size(), total / _frames.size(), _frames[int(_frames.size() * 0.99)], _frames[-1]])
