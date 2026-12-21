class_name GhostPack
extends Node2D
## 귀신들을 화면 가장자리에서 불러내고, 움직이고, 공격과 접촉을 살핀다. 귀신은 미리 만들어 돌려쓴다.

## 귀신 하나를 벴다. dead면 그 베기로 쓰러졌다.
signal struck(aim: Vector2, dead: bool)
## 귀신 하나가 쓰러졌다. worth는 남기는 경험치
signal fell(at: Vector2, worth: float)

## 옆 귀신과 이보다 가까우면 서로 밀어낸다.
const ELBOW := 66.0
## 주인공을 둘러싸는 거리와, 주인공이 막 맞았을 때 물러나 있는 거리
const REACH := 26.0
const STAND_OFF := 92.0
## 쓰러진 주인공에게서 물러서는 거리
const MOURN := 250.0
## 주인공이 맞을 때 이 안의 귀신들을 밀어낸다. 둘러싸여도 빠져나갈 틈이 생긴다.
const BURST := 170.0
const BURST_PUSH := 620.0
## 주인공 앞을 가린 귀신은 이만큼 옅어진다.
const THIN := 0.16
const COVER := Vector2(66, 128)
## 화면 밖 이만큼 떨어진 곳에서 나오고, 이보다 멀리 뒤처지면 다시 화면 근처로 옮긴다.
const BEYOND := 60.0
const LEFT_BEHIND := 1250.0
## 떼로 올 때 한 줄에 서는 수와 줄 사이 거리
const RANK := 12
const RANK_GAP := 70.0
## 새벽에 해 뜨는 쪽(오른쪽)부터 차례로 스러지는 시간
const SCATTER_SECONDS := 1.3

@export var player: Player
@export var kind: GhostData
@export var arena: Arena
@export var camera: FollowCamera
## 미리 만들어 두는 수. 가장 깊은 밤의 수(crowd)에 떼까지 한꺼번에 와도 모자라지 않게 넉넉히 둔다.
@export var most := 240
@export var first_after := 1.6

## 지금까지 벤 귀신 수
var felled := 0
## 나오는 간격(초), 한꺼번에 나와 있을 수, 체력과 빠르기의 배수. 밤(Night)이 시간에 따라 바꾼다.
var every := 1.1
var crowd := 200
var toughness := 1.0
var haste := 1.0

var _idle: Array[Ghost] = []
var _awake: Array[Ghost] = []
var _cells: Dictionary[Vector2i, Array] = {}
var _until_next := 0.0
var _gone := false


func _ready() -> void:
	y_sort_enabled = true
	_until_next = first_after
	player.seek = nearest
	player.arsenal.seek_many = nearest_many
	player.hurt.connect(_on_player_hurt)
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
	if _until_next <= 0.0 and not player.fallen() and not _gone:
		_until_next = every
		if _awake.size() < crowd:
			call_one()
	_sort_into_cells()
	var ground := arena.ground()
	var reach := STAND_OFF if player.safe() else REACH
	if player.fallen():
		reach = MOURN
	for i in range(_awake.size() - 1, -1, -1):
		var ghost := _awake[i]
		_check_strikes(ghost)
		if ghost.dangerous() and ghost.global_position.distance_to(player.global_position) < ghost.data.radius + Player.RADIUS:
			player.touched(ghost.global_position)
		if ghost.advance(player.global_position, reach, _room(ghost), delta):
			ghost.on_despawn()
			_awake.remove_at(i)
			_idle.append(ghost)
			continue
		_clear_view(ghost, delta)
		ghost.position = ghost.position.clamp(ground.position, ground.end)
		if ghost.position.distance_to(player.position) > LEFT_BEHIND:
			ghost.position = _outside_view()


## 주인공 앞에 선 귀신을 옅게 해서 주인공이 늘 보이게 한다.
func _clear_view(ghost: Ghost, delta: float) -> void:
	var gap := ghost.position - player.position
	var cover := COVER * ghost.size()
	var covers := gap.y > 0.0 and gap.y < cover.y and absf(gap.x) < cover.x
	ghost.modulate.a = move_toward(ghost.modulate.a, THIN if covers else 1.0, delta * 5.0)


func _on_player_hurt(_push: Vector2) -> void:
	burst()


## 주인공 둘레의 귀신을 밀어낸다.
func burst() -> void:
	for ghost in _awake:
		var gap := ghost.position - player.position
		if gap.length() < BURST:
			ghost.shove(gap.normalized() * BURST_PUSH * (1.0 - 0.5 * gap.length() / BURST))


## 가장 가까운 귀신의 자리. 없으면 from 그대로
func nearest(from: Vector2) -> Vector2:
	var best := from
	for ghost in _awake:
		if ghost.can_be_hit() and (best == from or from.distance_squared_to(ghost.global_position) < from.distance_squared_to(best)):
			best = ghost.global_position
	return best


## 가까운 차례로 count마리의 자리. reach보다 멀면 뺀다.
func nearest_many(from: Vector2, count: int, reach: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for ghost in _awake:
		if ghost.can_be_hit() and from.distance_to(ghost.global_position) < reach:
			found.append(ghost.global_position)
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return from.distance_squared_to(a) < from.distance_squared_to(b))
	found.resize(mini(found.size(), count))
	return found


func call_one() -> void:
	_call(kind, _outside_view())


## 떼로 부른다. sides가 1이면 한쪽, 2면 마주 보는 양쪽, 4면 사방에서 줄지어 온다.
func call_many(which: GhostData, count: int, sides: int) -> void:
	var first := randi() % 4
	var step := 2 if sides == 2 else 1
	var ring := camera.seen().grow(BEYOND)
	if sides == 1:      # 종이가 끝난 쪽에서는 떼로 올 수 없다
		for turn in 4:
			if arena.ground().has_point(ring.get_center() + Vector2.RIGHT.rotated(PI * 0.5 * first).round() * ring.size * 0.5):
				break
			first = (first + 1) % 4
	var per_side := ceili(float(count) / sides)
	for i in count:
		var out := Vector2.RIGHT.rotated(PI * 0.5 * (first + (i % sides) * step)).round()
		@warning_ignore("integer_division")
		var place := i / sides
		@warning_ignore("integer_division")
		var rank := place / RANK
		var in_rank := mini(RANK, per_side - rank * RANK)
		var along := ((place % RANK) + (0.75 if rank % 2 else 0.25)) / in_rank - 0.5 if count > sides else randf_range(-0.35, 0.35)
		var at := ring.get_center() + out * (ring.size * 0.5 + Vector2.ONE * rank * RANK_GAP) + out.orthogonal() * ring.size * along
		_call(which, at if arena.ground().has_point(at) else _outside_view())


## 새벽이 왔다. 해 뜨는 쪽부터 차례로 스러지고 더는 나오지 않는다.
func scatter() -> void:
	_gone = true
	var view := camera.seen()
	for ghost in _awake:
		ghost.leave(clampf((view.end.x - ghost.position.x) / view.size.x, 0.0, 1.0) * SCATTER_SECONDS)


func _call(which: GhostData, at: Vector2) -> void:
	if _idle.is_empty() or _gone:
		return
	var ghost: Ghost = _idle.pop_back()
	_awake.append(ghost)
	ghost.on_spawn(which, at, toughness, haste)


## 화면 바로 바깥의 한 점. 맵 끝에 몰려 있으면 종이가 남은 쪽에서만 나온다.
func _outside_view() -> Vector2:
	var ring := camera.seen().grow(BEYOND)
	var ground := arena.ground()
	var around := (ring.size.x + ring.size.y) * 2.0
	for i in 24:
		var along := randf() * around
		var at := ring.position
		if along < ring.size.x * 2.0:
			at += Vector2(fmod(along, ring.size.x), 0.0 if along < ring.size.x else ring.size.y)
		else:
			along -= ring.size.x * 2.0
			at += Vector2(0.0 if along < ring.size.y else ring.size.x, fmod(along, ring.size.y))
		if ground.has_point(at):
			return at
	return ground.get_center()


func _check_strikes(ghost: Ghost) -> void:
	for strike in player.arsenal.strikes:
		if strike.visible and strike.touches(ghost.chest(), ghost.data.radius) and ghost.suffer(strike):
			if ghost.dead():
				felled += 1
				fell.emit(ghost.global_position, ghost.data.experience)
			player.ink.spray(ghost.chest(), strike.aim, 1.4 if ghost.dead() else 0.6)
			struck.emit(strike.aim, ghost.dead())


## 귀신들을 바둑판 칸에 나눠 담는다. 수백 마리라도 이웃 칸만 보면 된다.
func _sort_into_cells() -> void:
	_cells.clear()
	for ghost in _awake:
		var cell := Vector2i((ghost.position / ELBOW).floor())
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(ghost)


## 옆 귀신과 겹치지 않게 벌어지는 방향
func _room(ghost: Ghost) -> Vector2:
	var push := Vector2.ZERO
	var here := Vector2i((ghost.position / ELBOW).floor())
	for x in range(here.x - 1, here.x + 2):
		for y in range(here.y - 1, here.y + 2):
			for other: Ghost in _cells.get(Vector2i(x, y), []):
				var gap := ghost.position - other.position
				var far := gap.length()
				if other != ghost and far < ELBOW:
					push += (gap / far if far > 0.1 else Vector2.from_angle(randf() * TAU)) * (1.0 - far / ELBOW)
	return push


## 지금 나와 있는 귀신 수
func count() -> int:
	return _awake.size()


func full() -> bool:
	return _idle.is_empty()
