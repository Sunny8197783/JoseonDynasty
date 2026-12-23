extends Art
## 호랑이, 산신 호랑이: 노란 목줄을 맨 호랑이 한 마리가 늘 주인공 뒤를 따라다니며 가까운 귀신을 덮친다. 보스에게는 거듭 덮친다.

const EVERY := 1.5
const PART := 0.80
## 보스는 가볍게 여러 번 할퀸다: 세기, 한 번 나서면 거듭 덮치는 수, 다시 나서기까지
const BOSS_PART := 2.4
const AGAIN := 3
const BOSS_EVERY := 4.0
## 주인공에게서 이 안의 귀신을 덮친다.
const REACH := 330.0
const BOSS_REACH := 520.0
const BEHIND := Vector2(112.0, 62.0)
## 귀신의 이만큼 앞에 내려앉는다. 앞발이 귀신에게 닿는 거리
const SHORT := 44.0
## 할퀸 자국
const CLAWS := preload("res://awaken/claws.png")
const CLAW_SECONDS := 0.34

var _until := 0.5
var _left := 0
var _prey: Ghost
var _way := Vector2.LEFT
var _tiger := GuardTiger.new()
var _marks := Node2D.new()
var _age := INF
var _turn := 1.0
var _voice := AudioStreamPlayer.new()
var _paw := AudioStreamPlayer.new()


func wake() -> void:
	_way = Vector2(player.back(), 0.0)
	_tiger.home = _home()
	_tiger.landed.connect(_on_landed)
	add_strike(_tiger)
	_tiger.global_position = _tiger.home
	_marks.z_index = 2
	_marks.draw.connect(_draw_claws)
	add_child(_marks)
	_voice.stream = preload("res://player/sound/tiger.wav")
	_voice.volume_db = -15.0
	add_child(_voice)
	_paw.stream = preload("res://enemy/sound/swing_2.wav")
	_paw.volume_db = -14.0
	add_child(_paw)


## 주인공의 등 뒤. 위아래로 달릴 때도 몸이 겹치지 않게 옆으로 비켜선다.
func _home() -> Vector2:
	var side := signf(_way.x) if absf(_way.x) > 0.1 else 1.0
	return player.global_position + Vector2(side * BEHIND.x, _way.y * BEHIND.y)


func _physics_process(delta: float) -> void:
	if player.velocity.length() > 60.0:
		_way = _way.lerp(-player.velocity.normalized(), 1.0 - exp(-4.0 * delta))
	_tiger.home = _home()
	_tiger.master = player.global_position
	_tiger.clear = Veil.over(self, _tiger.box(), _tiger.global_position.y, 0.9)
	_tiger.watch = -_way
	if _age < CLAW_SECONDS:
		_age += delta
		_marks.queue_redraw()
	if not fighting():
		return
	_until -= delta
	if _left > 0 and _tiger.landed_now():
		_again()
	elif _tiger.free_now() and (_until <= 0.0 or _left > 0):
		_prey = _pick()
		if _prey:
			if _left <= 0:
				_left = AGAIN if _prey.data.boss else 1
				_until = (BOSS_EVERY if _prey.data.boss else EVERY) / pace()
				_voice.pitch_scale = randf_range(1.35, 1.5)
				_voice.play()
			_spring()


func _pick() -> Ghost:
	var here := player.global_position
	if ghosts.watch.here() and ghosts.watch.bosses[-1].can_be_hit() and here.distance_to(ghosts.watch.spot()) < BOSS_REACH:
		return ghosts.watch.bosses[-1]
	var near := ghosts.nearest_ghost(here)
	return near if near and here.distance_to(near.global_position) < REACH else null


## 귀신 바로 앞에 내려앉게 뛴다.
func _spring() -> void:
	var at := _prey.global_position
	_tiger.reach = 84.0 * wide()
	_tiger.pounce(at - _tiger.global_position.direction_to(at) * minf(_prey.data.radius + SHORT, _tiger.global_position.distance_to(at)))


func _again() -> void:
	_left -= 1
	if _left > 0:
		_tiger.recoil(_prey.global_position.direction_to(_tiger.global_position).rotated(randf_range(-0.9, 0.9)))


func _on_landed(_at: Vector2) -> void:
	_tiger.damage = hit(BOSS_PART if _prey.data.boss else PART)
	_tiger.volley += 1
	_tiger.swing = Strike.next_swing()
	_age = 0.0
	_turn = -_turn
	_marks.global_position = _prey.chest() if _prey.can_be_hit() else _tiger.global_position + Vector2(0, -40)
	_paw.pitch_scale = randf_range(0.8, 0.95)
	_paw.play()
	player.ink.skid(_tiger.global_position, Vector2(30.0 * _turn, 0.0))


## 발톱이 위에서 아래로 긋고 지나간 자국
func _draw_claws() -> void:
	if _age >= CLAW_SECONDS:
		return
	var part := ease(clampf(_age / 0.09, 0.0, 1.0), 0.5)
	var size := CLAWS.get_size()
	_marks.draw_set_transform(Vector2.ZERO, 0.35 * _turn, Vector2(_turn, 1.0) * 0.62 * wide())
	_marks.draw_texture_rect_region(CLAWS, Rect2(-size * 0.5, Vector2(size.x, size.y * part)), Rect2(Vector2.ZERO, Vector2(size.x, size.y * part)), Color(1, 1, 1, 1.0 - smoothstep(0.16, CLAW_SECONDS, _age)))
	_marks.draw_set_transform(Vector2.ZERO)
