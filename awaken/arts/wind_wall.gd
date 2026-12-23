class_name WindWall
extends Strike
## 부채가 일으킨 바람벽 하나. 넓은 붓으로 쓸어낸 듯한 벽이 끝이 말린 바람 줄을 달고 밀려가며 귀신을 앞에 모아 밀고, 화면 끝에서 내리친다.
## 지나가며 치는 것은 밀리지 않는 무거운 것뿐이고(앞머리와 꼬리로 두 번), 밀려온 귀신은 끝에서 slam에 맞는다. 바닥에 그려 붉은 자국을 가리지 않는다.

signal crashed(at: Vector2, aim: Vector2)

const LINES := preload("res://awaken/wind_line.png")
const VEIL := preload("res://awaken/wind_veil.png")
const ROWS := 4
const HIGH := 420.0
const SECONDS := 1.2
const SLOWEST := 330.0
const FASTEST := 760.0
const FADE := 0.40
## 바람 줄의 모양(그림의 몇째 줄), 놓이는 자리(-0.5~0.5), 길이의 배수
const STREAMS: Array[Vector3] = [Vector3(1, -0.45, 0.72), Vector3(0, -0.29, 0.92), Vector3(3, -0.20, 0.80), Vector3(2, -0.06, 1.08), Vector3(1, 0.06, 0.70), Vector3(0, 0.23, 1.0), Vector3(3, 0.31, 0.86), Vector3(2, 0.42, 0.80)]
const LONG := 400.0
## 벽의 몸이 앞으로 불룩한 만큼(그림과 같다)과 짙기
const BULGE := 64.0
const THICK := 0.58
## 벽 앞에서 귀신을 붙드는 깊이와, 모아 두는 거리
const DEEP := 74.0
const HOLD_AT := 36.0
## 몸이 이보다 크면 밀리지 않는 무거운 것이다.
const HEAVY_BODY := 26.0
const CHEST := Vector2(0, -36)
## 꼬리가 앞머리보다 이만큼 뒤에서 따라온다.
const BEHIND := 230.0


## 끝에서 밀려온 귀신을 한꺼번에 치는 것
class Slam:
	extends Strike
	var ticks := 0
	var half := 210.0

	func live() -> bool:
		return ticks > 0

	func touches(at: Vector2, radius: float) -> bool:
		var gap := (at - CHEST - global_position).rotated(-aim.angle())
		return gap.x > -60.0 - radius and gap.x < DEEP + 40.0 + radius and absf(gap.y) < half + radius


## 벽의 꼬리. 밀리지 않는 무거운 것이 바람 속에 있는 동안 한 번 더 친다.
class Tail:
	extends Strike
	var wall: WindWall

	func live() -> bool:
		return wall.live() and wall._gone > BEHIND

	func touches(at: Vector2, radius: float) -> bool:
		return wall.passes(at, radius, BEHIND)


var ghosts: GhostPack
var slam := Slam.new()
var tail := Tail.new()
var thin := 1.0

var _size := 1.0
var _fast := 500.0
var _far := 600.0
var _gone := 0.0
var _fading := 0.0
var _clock := 0.0


func _init() -> void:
	top_level = true
	z_index = -2
	staggers = false
	slam.force = 1.6
	tail.wall = self
	tail.staggers = false
	hide()


## from에서 aim 쪽으로, room(발이 닿는 곳 가운데 보이는 데)의 끝까지 밀고 나간다.
func blow(from: Vector2, toward: Vector2, size: float, room: Rect2) -> void:
	aim = toward
	global_position = from
	rotation = aim.angle()
	volley += 1
	swing = next_swing()
	tail.aim = aim
	tail.volley += 1
	tail.swing = swing
	_size = size
	_far = _reach(from, room)
	_fast = clampf(_far / SECONDS, SLOWEST, FASTEST)
	_gone = 0.0
	_fading = 0.0
	_clock = randf() * 9.0
	show()


## 벽이 멈추는 곳까지의 거리. 밀려온 귀신이 화면 안에서 맞게 조금 앞에서 멈춘다.
func _reach(from: Vector2, room: Rect2) -> float:
	var far := INF
	for axis in 2:
		if absf(aim[axis]) > 0.15:
			far = minf(far, ((room.end[axis] if aim[axis] > 0.0 else room.position[axis]) - from[axis]) / aim[axis])
	return maxf(far - HOLD_AT - 20.0, 120.0)


func _physics_process(delta: float) -> void:
	slam.ticks -= 1
	if not visible:
		return
	_clock += delta
	queue_redraw()
	if _fading > 0.0:
		_fading += delta
		if _fading > FADE:
			hide()
		return
	_gone += _fast * delta
	global_position += aim * _fast * delta
	_push()
	if _gone >= _far:
		_crash()


## 앞에 놓인 귀신을 벽 앞에 모아 함께 밀고 간다.
func _push() -> void:
	var half := HIGH * 0.5 * _size
	for ghost in ghosts.around(global_position, half + DEEP):
		var gap := (ghost.global_position - global_position).rotated(-rotation)
		if ghost.data.boss or ghost.data.weight >= Ghost.HEAVY or absf(gap.y) > half or gap.x < -DEEP or gap.x > HOLD_AT + 12.0:
			continue
		ghost.grip.hold(0.08)
		ghost.grip.drag(aim * (_fast + (HOLD_AT - gap.x) * 9.0))


func _crash() -> void:
	_fading = 0.001
	slam.aim = aim
	slam.global_position = global_position
	slam.half = HIGH * 0.5 * _size
	slam.volley += 1
	slam.swing = swing
	slam.ticks = 2
	crashed.emit(global_position + aim * HOLD_AT, aim)


func live() -> bool:
	return visible and _fading == 0.0


func touches(at: Vector2, radius: float) -> bool:
	return passes(at, radius, 0.0)


## 앞머리에서 behind만큼 뒤가 무거운 몸을 지나는 중인가
func passes(at: Vector2, radius: float, behind: float) -> bool:
	if radius < HEAVY_BODY:
		return false
	var gap := (at - CHEST - global_position).rotated(-rotation)
	return absf(gap.x + behind) < 40.0 + radius and absf(gap.y) < HIGH * 0.5 * _size + radius * 0.5


func _draw() -> void:
	var born := clampf(_gone / 150.0, 0.0, 1.0)
	var out := _fading / FADE
	var there := minf(born * 1.6, 1.0) * (1.0 - out * out) * thin
	var wide := HIGH * _size * lerpf(0.35, 1.0, ease(born, 0.5))
	var pile := ease(clampf(out / 0.35, 0.0, 1.0), 0.4)      # 끝에 부딪히면 앞으로 쏠려 납작하고 짙어진다
	var body := VEIL.get_size() * Vector2(minf(0.9, (_gone + 70.0) / VEIL.get_width()) * _size, wide * 1.06 / VEIL.get_height())
	body.x *= (1.0 + 0.05 * sin(_clock * 11.0)) * lerpf(1.0, 0.42, pile)
	draw_texture_rect(VEIL, Rect2(HOLD_AT * pile + 8.0 - body.x, -body.y * 0.5, body.x, body.y), false, Color(1, 1, 1, there * lerpf(THICK, 1.0, pile)))
	var down := -1.0 if aim.x < 0.0 else 1.0      # 왼쪽으로 불 때도 위아래가 뒤집히지 않게
	var row_high := LINES.get_height() / float(ROWS)
	for i in STREAMS.size():
		var stream := STREAMS[i]
		var rush := sin(_clock * 13.0 + i * 2.3)
		var long := minf(LONG * _size * stream.z * (1.0 + 0.08 * rush), _gone + 90.0)
		var tall := row_high * 0.74 * _size
		var front := 30.0 + 13.0 * rush - BULGE * pow(stream.y * 2.0, 2.0) + out * 30.0 * sin(i * 3.1)
		draw_set_transform(Vector2(front, stream.y * wide * (1.0 + 0.10 * pile)), 0.10 * rush * out, Vector2(1.0, down))
		draw_texture_rect_region(LINES, Rect2(-long, -tall * 0.5, long, tall), Rect2(0, stream.x * row_high, LINES.get_width(), row_high), Color(1, 1, 1, there))
	draw_set_transform(Vector2.ZERO)
