class_name Totem
extends Strike
## 장승 하나. 하늘에서 귀신들 가운데로 내리꽂힌 뒤, 그 자리에 서서 쿵쿵 구르며 둘레를 친다.

signal pounded(strength: float)

const FALL := 0.24
const HIGH := 520.0
const BEAT := 0.8
const HOP := 0.26
const HOP_HIGH := 22.0
const LEAVE := 0.45
const LIVE_TICKS := 2
const RADIUS := 122.0
const FLOOR := 0.62
const CHEST := Vector2(0, -36)
const SHADOW := preload("res://player/shadow.png")
const RING := preload("res://player/pound.png")
## 그림에서 물결이 놓인 반지름의 비율
const RING_AT := 0.86
const POST := preload("res://player/jangseung.png")
const TALL := 212.0
## 주인공 앞을 가리면 이만큼 옅어진다.
const THIN := 0.3
const COVER := Vector2(74, 200)

var ink: InkMarks
## 깨달음이 바꾸는 것: 그림과 키, 기운 각도
var picture: Texture2D = POST
var tall := TALL
var lean := 0.0
## 선 뒤로 몇 번 굴렀는가
var beats := 0

var _age := 0.0
var _stay := 3.6
var _size := 1.0
var _hit := 9.0
var _ticks := 0
var _since := 9.0
var _shown := 1.0


func _init() -> void:
	top_level = true
	force = 0.8
	hide()


func plant(at: Vector2, size: float, stay: float, hit: float, after: float) -> void:
	global_position = at
	_size = size
	_stay = stay
	_hit = hit
	_age = -after
	beats = 0
	_ticks = 0
	_since = 9.0
	show()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_since += delta
	_ticks = maxi(_ticks - 1, 0)
	if _age > FALL + _stay + LEAVE:
		hide()
	elif _age >= FALL + BEAT * beats and _age < FALL + _stay:
		_pound()
	queue_redraw()


## 주인공이 뒤에 서면 옅어져 늘 보이게 한다.
func clear_view(of: Vector2, delta: float) -> void:
	var gap := global_position - of
	var covers := gap.y > 0.0 and gap.y < COVER.y and absf(gap.x) < COVER.x
	_shown = move_toward(_shown, THIN if covers else 1.0, delta * 5.0)


func _pound() -> void:
	var first := beats == 0
	beats += 1
	_since = 0.0
	_ticks = LIVE_TICKS
	volley += 1
	swing = next_swing()
	damage = _hit * (1.0 if first else 0.6)
	ink.thud(global_position + Vector2(0, -2), Vector2(30, 10))
	pounded.emit(0.36 if first else 0.0)


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at - CHEST)


## 땅을 구르는 순간에만 때린다.
func live() -> bool:
	return visible and _ticks > 0


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * _size + radius


func _draw() -> void:
	if _age < 0.0:
		return
	var fall := minf(_age / FALL, 1.0)
	var left := 1.0 - clampf((_age - FALL - _stay) / LEAVE, 0.0, 1.0)
	draw_texture_rect(SHADOW, Rect2(-46.0 * fall, -13.0 * fall, 92.0 * fall, 28.0 * fall), false, Color(1, 1, 1, fall * left))
	var ring := _since / 0.34
	if ring < 1.0:
		var half := Vector2(1.0, FLOOR) * RADIUS * _size / RING_AT * lerpf(0.35, 1.0, ease(ring, 0.3))
		draw_texture_rect(RING, Rect2(-half, half * 2.0), false, Color(1, 1, 1, 1.0 - ring * ring))
	# 다음 박자 바로 앞에 살짝 뛰어올랐다가 내려찍는다.
	var until := FALL + BEAT * beats - _age
	var up := HIGH * (1.0 - fall) * (1.0 - fall * 0.4)
	if beats > 0 and until < HOP and _age + until < FALL + _stay:
		up = HOP_HIGH * sin(clampf(1.0 - until / HOP, 0.0, 1.0) * PI)
	var squash := 0.20 * exp(-_since * 13.0) * cos(_since * 30.0)
	var high := tall * (1.0 - squash) * (0.35 + 0.65 * left)
	var wide := picture.get_width() * tall / picture.get_height() * (1.0 + squash * 0.8)
	draw_set_transform(Vector2(0, -up), lean * minf(up / HOP_HIGH, 1.0))      # 뛸 때만 기울어 마주 본 쪽으로 구른다
	draw_texture_rect(picture, Rect2(-wide * 0.5, 8.0 - high, wide, high), false, Color(1, 1, 1, left * _shown))
