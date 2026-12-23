class_name KingTiger
extends Strike
## 임금 호랑이의 몸. 화면 밖에서 달려와 정한 자리에 미끄러지며 멈추고, 몸을 낮췄다가 포효한 뒤 가던 쪽으로 달려 나간다. 그림은 왼쪽을 본다.

## 입을 벌려 포효하는 순간
signal roared

enum State { AWAY, COME, ROAR, GO }

const FRAMES: Array[Texture2D] = [preload("res://awaken/king_1.png"), preload("res://awaken/king_2.png"), preload("res://awaken/king_3.png"), preload("res://awaken/king_4.png")]
const ROARING := preload("res://awaken/king_roar.png")
const SHADOW := preload("res://player/shadow.png")
## 여느 호랑이의 1.4배. 그림은 두 배로 크게 그려 두었다.
const SCALE := 0.70
const SPEED := 1060.0
const BRAKE := 210.0
const FRAME_SECONDS := 0.082
const GATHER := 0.24
const ROAR_SECONDS := 1.15
const HALF := Vector2(130.0, 60.0)
const CHEST := Vector2(0, -36)
const LEAP := 16.0
## 발바닥이 그림의 맨 아래에서 이만큼 위에 있다.
const SOLE := 8.0

var ink: InkMarks
## 주인공이나 붉은 자국을 가리면 옅어진다. 깨달음이 정해 준다.
var clear := 1.0

var _state := State.AWAY
var _since := 0.0
var _beat := 0.0
var _stop := Vector2.ZERO
var _left := 0.0
var _size := 1.0
var _step := 0
var _skid := 0.0


func _init() -> void:
	top_level = true
	z_index = 1
	force = 1.9
	hide()


## from에서 달려와 stop에서 포효하고, far만큼 더 달려 사라진다.
func come(from: Vector2, stop: Vector2, far: float, size: float) -> void:
	global_position = from
	aim = from.direction_to(stop)
	_stop = stop
	_left = far
	_size = size
	_enter(State.COME)
	modulate.a = 0.0
	show()


func away() -> bool:
	return _state == State.AWAY


func stopped() -> bool:
	return _state == State.ROAR


## 그림이 차지하는 곳
func box() -> Rect2:
	var size := Vector2(300.0, 210.0) * _size
	return Rect2(global_position - Vector2(size.x * 0.5, size.y), size)


## 포효가 터져 나오는 입
func mouth() -> Vector2:
	return global_position + Vector2(118.0 * signf(aim.x), -132.0) * _size


func _enter(state: State) -> void:
	_state = state
	_since = 0.0
	if state in [State.COME, State.GO]:
		volley += 1
		swing = next_swing()


func _physics_process(delta: float) -> void:
	if _state == State.AWAY:
		return
	_since += delta
	modulate.a = move_toward(modulate.a, clear, delta * 6.0)
	match _state:
		State.COME:
			var gap := global_position.distance_to(_stop)
			var slow := clampf(gap / BRAKE, 0.16, 1.0)
			_run(minf(SPEED * slow * delta, gap), slow, delta)
			if slow < 0.85:      # 네 발로 버티며 미끄러진다
				_skid -= SPEED * slow * delta
				if _skid <= 0.0:
					_skid = 16.0
					ink.skid(global_position + aim * randf_range(-70.0, 70.0) * _size, aim * 30.0)
			if gap < 4.0:
				_enter(State.ROAR)
		State.ROAR:
			if _since >= GATHER and _since - delta < GATHER:
				roared.emit()
			if _since > GATHER + ROAR_SECONDS:
				_enter(State.GO)
		State.GO:
			var far := SPEED * clampf(0.3 + _since * 3.0, 0.0, 1.0)
			_run(far * delta, far / SPEED, delta)
			_left -= far * delta
			if _left <= 0.0:
				_enter(State.AWAY)
				hide()
	queue_redraw()


func _run(far: float, haste: float, delta: float) -> void:
	global_position += aim * far
	_beat += delta * maxf(haste, 0.4) / FRAME_SECONDS
	if int(_beat) != _step:
		_step = int(_beat)
		if _step % 4 == 2 and haste > 0.85:      # 앞발이 땅을 디딜 때 발자국이 패인다
			ink.skid(global_position, aim * 30.0)


## 뛰는 길 바깥쪽으로 튕겨 나간다.
func way_at(at: Vector2) -> Vector2:
	return aim.rotated(-0.6 * signf((at - CHEST - global_position).dot(aim.orthogonal())))


func live() -> bool:
	return _state in [State.COME, State.GO]


func touches(at: Vector2, radius: float) -> bool:
	var gap := (at - CHEST - global_position).abs()
	return gap.x < HALF.x * _size + radius and gap.y < HALF.y * _size + radius


func _draw() -> void:
	if _state == State.AWAY:
		return
	var picture: Texture2D = FRAMES[_step % 4]
	var up := LEAP * maxf(cos(fposmod(_beat, 4.0) / 4.0 * TAU), 0.0)
	var turn := aim.angle() if aim.x > 0.0 else aim.angle() - PI
	var shape := Vector2.ONE
	var shake := Vector2.ZERO
	if _state == State.ROAR:
		up = 0.0
		turn = 0.0
		if _since < GATHER:      # 숨을 들이마시며 몸을 낮춘다
			picture = FRAMES[2]
			var low := sin(clampf(_since / GATHER, 0.0, 1.0) * PI * 0.5)
			shape = Vector2(1.0 + 0.06 * low, 1.0 - 0.10 * low)
		else:
			picture = ROARING
			var t := _since - GATHER
			var pop := exp(-t * 9.0)
			shape = Vector2(1.0 - 0.05 * pop, 1.0 + 0.13 * pop)
			shake = Vector2(sin(t * 92.0), cos(t * 71.0)) * 2.2 * (1.0 - smoothstep(0.55, 1.0, t))
	draw_texture_rect(SHADOW, Rect2(-170.0 * _size, -26.0 * _size, 340.0 * _size, 56.0 * _size), false, Color(1, 1, 1, 0.85 - up / LEAP * 0.3))
	draw_set_transform(Vector2(0, -up) + shake, turn, Vector2(-1.0 if aim.x > 0.0 else 1.0, 1.0) * shape * SCALE * _size)
	draw_texture(picture, Vector2(-picture.get_width() * 0.5, -picture.get_height() + SOLE))
	draw_set_transform(Vector2.ZERO)
