extends Node
## 움직임을 확인할 때 쓰는 자동 조작. "-- demo" 정해진 동작, "-- fight" 귀신과 싸우기,
## "-- edges" 맵 네 끝까지 달리기, "-- crowd" 귀신 200마리로 속도 재기,
## "-- death" 가만히 맞아 쓰러지고 다시 시작하기("corner"를 더하면 맵 구석에서),
## "-- crowd mortal" 귀신 200마리에게 정말로 닿아 쓰러지기.

const STEPS := [
	[2.3, []], [1.5, [&"right"]], [2.2, [&"left"]], [1.0, [&"right", &"up"]], [1.0, [&"back"]], [0.3, []],
	[0.5, [&"throw"]], [0.4, [&"right"]], [0.4, [&"right", &"throw"]], [0.5, [&"right"]],
	[1.5, [&"hurt"]], [1.2, [&"left"]], [0.8, []],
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
@export var run: Run

## 다시 시작한 뒤에도 남는 판 수
static var _rounds := 0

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
	player.health.endless = (_crowd and not asked.has("mortal")) or asked.has("edges")
	player.health.lost.connect(func(left: int) -> void: print("맞음 %.1f초, 남은 목숨 %d" % [run.seconds, left]))
	if asked.has("corner"):
		player.position = player.arena.size
	if asked.has("death"):
		seed(5)
		_die_and_retry()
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
			if action == &"hurt":
				player.touched(player.position + Vector2(-20, 0))
			else:
				Input.action_press(action)
		await get_tree().create_timer(step[0]).timeout
		for action: StringName in step[1]:
			if action != &"hurt":
				Input.action_release(action)
		print("발 위치 %s, 보이는 곳 %s" % [player.position.round(), ghosts.camera.seen()])
	get_tree().quit()


## 가만히 서서 다섯 번 맞고 쓰러진 뒤, 스페이스로 다시 시작해 처음 상태인지 본다.
func _die_and_retry() -> void:
	_rounds += 1
	print("%d번째 판: 목숨 %d, 처치 %d, 시간 %.1f, 빠르기 %.2f" % [_rounds, player.health.left, ghosts.felled, run.seconds, Engine.time_scale])
	if _rounds == 2:
		await get_tree().create_timer(3.0).timeout
		print("다시 시작한 판이 흐른다: 시간 %.1f, 쓰러짐 %s" % [run.seconds, player.fallen()])
		get_tree().quit()
		return
	for i in 5:
		await get_tree().create_timer(1.6).timeout
		player.touched(player.position + Vector2(20 if i % 2 else -20, 0))
	while not run.waiting():
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SPACE
	press.pressed = true
	Input.parse_input_event(press)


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
		print("처치 %d, 남은 목숨 %d" % [ghosts.felled, player.health.left])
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
