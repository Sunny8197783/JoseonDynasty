class_name GhostPack
extends Node2D
## 귀신들을 화면 가장자리에서 불러내고, 움직이고, 공격과 접촉을 살핀다. 귀신은 미리 만들어 돌려쓴다.

## 귀신 하나를 벴다. dead면 그 베기로 쓰러졌다.
signal struck(aim: Vector2, dead: bool)

## 옆 귀신과 이보다 가까우면 서로 밀어낸다.
const ELBOW := 66.0
## 주인공을 둘러싸는 거리와, 주인공이 막 맞았을 때 물러나 있는 거리
const REACH := 26.0
const STAND_OFF := 92.0

@export var player: Player
@export var kind: GhostData
@export var most := 14
@export var first_after := 1.6
@export var every := 1.1

## 지금까지 벤 귀신 수
var felled := 0

var _idle: Array[Ghost] = []
var _awake: Array[Ghost] = []
var _until_next := 0.0


func _ready() -> void:
	y_sort_enabled = true
	_until_next = first_after
	player.seek = nearest
	var noise := FastNoiseLite.new()
	noise.frequency = 0.035
	var blot := NoiseTexture2D.new()
	blot.width = 128
	blot.height = 128
	blot.seamless = true
	blot.noise = noise
	for i in most:
		var ghost := Ghost.new(blot)
		ghost.hide()
		add_child(ghost)
		_idle.append(ghost)


func _physics_process(delta: float) -> void:
	_until_next -= delta
	if _until_next <= 0.0 and not _idle.is_empty():
		_until_next = every
		_call_one()
	var reach := STAND_OFF if player.safe() else REACH
	for i in range(_awake.size() - 1, -1, -1):
		var ghost := _awake[i]
		_check_strikes(ghost)
		if ghost.dangerous() and ghost.global_position.distance_to(player.global_position) < ghost.data.radius + Player.RADIUS:
			player.touched(ghost.global_position)
		if ghost.advance(player.global_position, reach, _room(ghost), delta):
			ghost.on_despawn()
			_awake.remove_at(i)
			_idle.append(ghost)


## 가장 가까운 귀신의 자리. 없으면 from 그대로
func nearest(from: Vector2) -> Vector2:
	var best := from
	for ghost in _awake:
		if ghost.can_be_hit() and (best == from or from.distance_squared_to(ghost.global_position) < from.distance_squared_to(best)):
			best = ghost.global_position
	return best


func _call_one() -> void:
	var ghost: Ghost = _idle.pop_back()
	_awake.append(ghost)
	ghost.on_spawn(kind, _edge())


## 화면 가장자리의 한 점. 주인공 코앞에서는 나오지 않는다.
func _edge() -> Vector2:
	var view := get_viewport_rect().size
	var at := Vector2.ZERO
	for i in 8:
		at = Vector2(randf_range(60.0, view.x - 60.0), 110.0 if randf() < 0.5 else view.y - 40.0)
		if randf() < 0.6:
			at = Vector2(40.0 if randf() < 0.5 else view.x - 40.0, randf_range(130.0, view.y - 60.0))
		if at.distance_to(player.global_position) > 260.0:
			break
	return at


func _check_strikes(ghost: Ghost) -> void:
	for strike in player.strikes:
		if strike.visible and strike.touches(ghost.chest(), ghost.data.radius) and ghost.suffer(strike):
			felled += int(ghost.dead())
			player.ink.spray(ghost.chest(), strike.aim, 1.4 if ghost.dead() else 0.6)
			struck.emit(strike.aim, ghost.dead())


## 옆 귀신과 겹치지 않게 벌어지는 방향
func _room(ghost: Ghost) -> Vector2:
	var push := Vector2.ZERO
	for other in _awake:
		var gap := ghost.global_position - other.global_position
		var far := gap.length()
		if other != ghost and far < ELBOW:
			push += (gap / far if far > 0.1 else Vector2.from_angle(randf() * TAU)) * (1.0 - far / ELBOW)
	return push
