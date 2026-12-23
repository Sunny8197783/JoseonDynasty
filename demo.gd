extends Node
## 움직임을 확인할 때 쓰는 자동 조작. "-- demo" 정해진 동작, "-- fight" 귀신과 싸우기,
## "-- edges" 맵 네 끝까지 달리기, "-- crowd" 귀신 200마리로 속도 재기,
## "-- death" 가만히 맞아 쓰러지고 다시 시작하기("corner"를 더하면 맵 구석에서),
## "-- grow" 넋불을 줍고 카드를 고르며 자라기, "-- full" 모든 강화를 익히고 200마리와 싸우기,
## "-- night" 새벽까지 한 판 통째로("seed=3"으로 다른 판, "idle"이면 가만히 서 있기, "endless"면 쓰러지지 않기), "-- dawn" 새벽 직전부터 끝까지,
## "-- swarm" 첫 귀신 떼 직전부터, "-- late" 강화를 익히고 깊은 밤부터, "-- crowd mortal" 귀신 200마리에게 정말로 닿아 쓰러지기,
## "-- arms" 천벌·신칼·장승·호랑이만 익히고 싸우기("arms=tiger"면 그 하나만), 어느 시험에나 "job=shaman"을 더하면 무당으로,
## "wise"를 더하면 카드를 아무거나 고르지 않고 익히던 공격을 이어서 고른다.
## "-- guests" 새 귀신들과 방울·부채, "-- boss" 강화를 익히고 두억시니와 싸우기, "-- fox"와 "-- saja" 그때쯤 익혔을 카드로 구미호, 저승사자와 싸우기.

const STEPS := [
	[2.3, []], [1.5, [&"right"]], [2.2, [&"left"]], [1.0, [&"right", &"up"]], [1.0, [&"back"]], [0.3, []],
	[0.5, [&"throw"]], [0.4, [&"right"]], [0.4, [&"right", &"throw"]], [0.5, [&"right"]],
	[1.5, [&"hurt"]], [1.2, [&"left"]], [0.8, []],
]
const EDGES := [[7.8, [&"left", &"up"]], [3.0, [&"left"]], [15.0, [&"right"]], [9.5, [&"back"]], [1.0, []]]
const FIGHT_SECONDS := 16.0
const CROWD := 200
const CROWD_SECONDS := 20.0
const GROW_SECONDS := 45.0
const SWARM_SECONDS := 32.0
const LATE_SECONDS := 40.0
const GUESTS_SECONDS := 24.0
const BOSS_SECONDS := 200.0
const ARMS_SECONDS := 20.0
const MID_SECONDS := 45.0
## 한 판을 통째로 할 때는 사람처럼 늦게 알아채고(초) 조금 어긋나게(라디안) 달린다.
const REACTION := 0.3
const SLIP := 0.6
## 처음 몇 초는 불러오느라 느리므로 재지 않는다.
const WARM_UP := 3.0
const MOVES: Array[StringName] = [&"left", &"right", &"up", &"back"]

@export var player: Player
@export var ghosts: GhostPack
@export var run: Run
@export var souls: Souls

## 다시 시작한 뒤에도 남는 판 수
static var _rounds := 0

var _clock := 0.0
var _crowd := false
var _night := false
var _idle := false
var _until_look := 0.0
var _heading := Vector2.ZERO
var _seconds := FIGHT_SECONDS
var _until_choice := 0.0
var _last_tick := 0
var _frames := PackedFloat32Array()


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	process_mode = PROCESS_MODE_ALWAYS
	_crowd = asked.has("crowd") or asked.has("full")
	if _crowd:
		_seconds = CROWD_SECONDS
	elif asked.has("grow"):
		_seconds = GROW_SECONDS
	elif asked.has("swarm"):
		_seconds = SWARM_SECONDS
		run.night.skip_to(74.0)
	elif asked.has("late"):
		_seconds = LATE_SECONDS
		run.night.skip_to(340.0)
		DemoPilot.study(run, player, 22, asked)
	elif asked.has("guests"):
		_seconds = GUESTS_SECONDS
		seed(4)
		for upgrade in run.growth.choices:
			if upgrade.kind in [Upgrade.Kind.BELL, Upgrade.Kind.FAN]:
				run.growth.learn(upgrade)
		_call_guests.call_deferred()
	elif asked.has("boss"):
		_seconds = BOSS_SECONDS
		run.night.skip_to(run.night.plan.last_at - 4.0)
		DemoPilot.study(run, player, 32, asked)
		DemoPilot.tell_hits(run, player)
	elif asked.has("fox") or asked.has("saja"):
		_seconds = MID_SECONDS
		DemoPilot.before_boss(run, player, &"gumiho" if asked.has("fox") else &"saja", 9 if asked.has("fox") else 19, asked)
	if not asked.is_empty() and not asked.has("menu") and not asked.has("new"):
		DemoPilot.unlock(asked, (get_parent() as Main).trainings)
	DemoPilot.dress(player, (get_parent() as Main).jobs, asked)
	var arms := DemoPilot.arm(run.growth, asked)
	if arms:
		_seconds = ARMS_SECONDS
	if asked.has("dawn") and _rounds == 1:      # 새벽을 보고 다시 시작한 판
		_check_new_round()
		return
	_night = asked.has("night") or asked.has("dawn") or asked.has("late") or asked.has("boss") or asked.has("guests") or asked.has("fox") or asked.has("saja")
	_idle = asked.has("idle")
	set_physics_process(arms or asked.has("fight") or asked.has("grow") or asked.has("swarm") or _night or _crowd)
	if _night:
		if _seconds == FIGHT_SECONDS:
			_seconds = INF
		seed(3)
		for word in asked:
			if word.begins_with("seed="):
				seed(int(word))
		if asked.has("dawn"):
			run.night.skip_to(run.night.plan.last_at - 6.0)
			ghosts.boss_came.connect(func(boss: Ghost) -> void: boss._health = 40.0)
			player.health.endless = true
			for i in 60:
				ghosts.call_one.call_deferred()
		_wait_for_end()
	for cards: Cards in [run.pauses.cards, run.pauses.scrolls]:
		cards.chosen.connect(func(upgrade: Upgrade) -> void: print("고름: %s" % upgrade.title))
	run.growth.leveled.connect(func(level: int) -> void: print("레벨 %d: %.1f초, 처치 %d" % [level, run.night.seconds, ghosts.felled]))
	set_process(_crowd)
	if asked.has("full"):
		for upgrade in run.growth.choices:
			while upgrade.after(run.growth.taken.get(upgrade, 0)):
				run.growth.learn(upgrade)
	if asked.has("fight") or asked.has("grow") or asked.has("swarm") or _crowd:
		seed(3)
	player.health.endless = ((_crowd or asked.has("boss")) and not asked.has("mortal")) or ["edges", "dawn", "guests", "fox", "saja", "endless"].any(func(word: String) -> bool: return asked.has(word))
	DemoPilot.tell_boss(run)
	player.health.lost.connect(func(left: int) -> void: print("맞음 %.1f초, 남은 목숨 %d, 곁에 %s" % [run.night.seconds, left, DemoPilot.blame(player, ghosts)]))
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


## 섞여 나오는 귀신들을 처음부터 한꺼번에 부른다.
func _call_guests() -> void:
	await get_tree().create_timer(1.0).timeout
	for guest in run.night.plan.guests:
		ghosts.call_many(guest.kind, 4 if guest.kind.habit else 12, 2)
	ghosts.guests = run.night.plan.guests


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
	print("%d번째 판: 목숨 %d, 처치 %d, 시간 %.1f, 빠르기 %.2f" % [_rounds, player.health.left, ghosts.felled, run.night.seconds, Engine.time_scale])
	if _rounds == 2:
		await get_tree().create_timer(3.0).timeout
		print("다시 시작한 판이 흐른다: 시간 %.1f, 쓰러짐 %s" % [run.night.seconds, player.fallen()])
		get_tree().quit()
		return
	for i in 5:
		await get_tree().create_timer(1.6).timeout
		player.touched(player.position + Vector2(20 if i % 2 else -20, 0))
	while not run.waiting():
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	_tap(KEY_SPACE)


## 한 판이 끝나면 결과를 적고 닫는다.
func _wait_for_end() -> void:
	while not run.waiting():
		await get_tree().process_frame
	print("끝: %s, 버틴 시간 %.0f, 레벨 %d, 처치 %d, 남은 목숨 %d" % ["새벽" if run.night.over else "쓰러짐", run.night.seconds, run.growth.level, ghosts.felled, player.health.left])
	await get_tree().create_timer(2.5).timeout
	if OS.get_cmdline_user_args().has("dawn"):
		_rounds += 1
		_tap(KEY_SPACE)
	else:
		get_tree().quit()


func _check_new_round() -> void:
	set_physics_process(false)
	set_process(false)
	await get_tree().create_timer(3.0).timeout
	print("새벽 뒤 새 판: 시간 %.1f, 처치 %d, 레벨 %d, 귀신 %d, 끝남 %s" % [run.night.seconds, ghosts.felled, run.growth.level, ghosts.count(), run.night.over])
	get_tree().quit()


## 가까운 귀신에게 다가가다가, 붙으면 돌면서 물러난다.
func _physics_process(delta: float) -> void:
	if get_tree().paused:
		_choose(delta)
		return
	_clock += delta
	var gap := ghosts.nearest(player.global_position) - player.global_position
	var way := gap.normalized()
	if gap.length() < 190.0:      # 뱀서류답게 피하면서 벤다. 구석에 몰리지 않게 가운데로도 끌린다.
		way = (-way + (player.arena.ground().get_center() - player.global_position) / 1400.0 + way.orthogonal() * 0.5).normalized()
	elif gap == Vector2.ZERO or gap.length() > 260.0:      # 한가하면 넋불을 주우러 간다
		var soul := souls.nearest(player.global_position) - player.global_position
		if soul != Vector2.ZERO:
			gap = soul
			way = soul.normalized()
	if _night:
		_until_look -= delta
		if _until_look <= 0.0:
			_until_look = REACTION
			_heading = DemoPilot.dodge(player, ghosts, souls).rotated(randf_range(-SLIP, SLIP))
		way = _heading
		gap = way
	if _idle:
		gap = Vector2.ZERO
	for action in MOVES:
		Input.action_release(action)
	if gap != Vector2.ZERO:
		if absf(way.x) > 0.35:
			Input.action_press(&"right" if way.x > 0.0 else &"left")
		if absf(way.y) > 0.35:
			Input.action_press(&"back" if way.y > 0.0 else &"up")
	if _clock > _seconds:
		print("처치 %d, 남은 목숨 %d" % [ghosts.felled, player.health.left])
		if _crowd:
			_report()
		get_tree().quit()


## 카드가 펼쳐지면 잠깐 보고 고른다. 한 번은 마우스로 첫 카드를 누르고, 한 번은 오른쪽으로 옮긴 뒤 스페이스를 누른다.
func _choose(delta: float) -> void:
	_until_choice -= delta
	if not run.choosing():
		_until_choice = 0.7
	elif _until_choice <= 0.0:
		_until_choice = 9.0
		var cards: Cards = run.pauses.scrolls if run.pauses.scrolls.waiting() else run.pauses.cards
		if run.growth.level % 2 == 1 and DisplayServer.get_name() != "headless" and not DemoPilot.way:      # 창이 없으면 마우스 자리가 맞지 않는다
			_click((cards.get_node(^"One") as Control).get_global_rect().get_center())
			return
		var steps := randi_range(1, 3)
		if OS.get_cmdline_user_args().has("wise"):
			steps = DemoPilot.favor(cards._offer, run.growth, player) + 1
		for i in steps:
			_tap(KEY_D)
			await get_tree().create_timer(0.18).timeout
		_tap(KEY_SPACE)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	await get_tree().create_timer(0.3).timeout
	for down in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = at
		press.global_position = at
		press.pressed = down
		Input.parse_input_event(press)


func _tap(key: Key) -> void:
	for down in [true, false]:
		var press := InputEventKey.new()
		press.physical_keycode = key
		press.pressed = down
		Input.parse_input_event(press)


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
