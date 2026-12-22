class_name Tiger
extends Strike
## 산에서 내려온 호랑이. 화면 밖에서 뛰어들어 귀신들을 밟고 반대쪽으로 사라진다. 그림은 왼쪽을 본다.

const SPEED := 1180.0
const FRAMES: Array[Texture2D] = [preload("res://player/tiger_1.png"), preload("res://player/tiger_2.png"), preload("res://player/tiger_3.png"), preload("res://player/tiger_4.png")]
const FRAME_SECONDS := 0.075
const SHADOW := preload("res://player/shadow.png")
const HALF := Vector2(96.0, 46.0)
const CHEST := Vector2(0, -36)
const LEAP := 16.0

var ink: InkMarks

var _left := 0.0
var _wait := 0.0
var _clock := 0.0
var _size := 1.0
var _step := -1


func _init() -> void:
	top_level = true
	z_index = 1
	force = 1.7
	hide()


func rush(from: Vector2, to: Vector2, size: float, after: float) -> void:
	global_position = from
	aim = from.direction_to(to)
	_left = from.distance_to(to)
	_wait = after
	_clock = 0.0
	_size = size
	_step = -1
	volley += 1
	show()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_clock += delta
	_left -= SPEED * delta
	global_position += aim * SPEED * delta
	if _left <= 0.0:
		hide()
	var step := int(_clock / FRAME_SECONDS)
	if step != _step:
		_step = step
		if step % 4 == 2:      # 앞발이 땅을 디딜 때 발자국이 패인다
			ink.skid(global_position, aim * 30.0)
	queue_redraw()


## 뛰는 길 바깥쪽으로 튕겨 나간다.
func way_at(at: Vector2) -> Vector2:
	var side := signf((at - CHEST - global_position).dot(aim.orthogonal()))
	return aim.rotated(-0.6 * side)


func live() -> bool:
	return visible and _wait <= 0.0


func touches(at: Vector2, radius: float) -> bool:
	var gap := (at - CHEST - global_position).abs()
	return gap.x < HALF.x * _size + radius and gap.y < HALF.y * _size + radius


func _draw() -> void:
	if _wait > 0.0 or _step < 0:
		return
	var picture := FRAMES[_step % 4]
	var beat := fposmod(_clock / FRAME_SECONDS, 4.0) / 4.0
	var up := LEAP * maxf(cos(beat * TAU), 0.0)
	draw_texture_rect(SHADOW, Rect2(-110.0 * _size, -18.0, 220.0 * _size, 40.0), false, Color(1, 1, 1, 0.8 - up / LEAP * 0.3))
	draw_set_transform(Vector2(0, -up), aim.angle() if aim.x > 0.0 else aim.angle() - PI, Vector2(-1.0 if aim.x > 0.0 else 1.0, 1.0) * _size)
	draw_texture(picture, Vector2(-picture.get_width() * 0.5, -picture.get_height() + 14.0))
	draw_set_transform(Vector2.ZERO)
