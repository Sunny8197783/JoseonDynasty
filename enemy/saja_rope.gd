class_name SajaRope
extends Node2D
## 저승사자가 던지는 오랏줄. 손에서 풀려 나가 붉은 길 끝까지 뻗고, 맨 앞에는 올가미가 달려 있다. 다 뻗으면 도로 거둔다.

const ROPE := preload("res://enemy/saja_rope.png")
const WIDE := 11.0
## 줄 한 마디의 길이. 그림을 이어 붙인다.
const LINK := 26.0
## 다 뻗는 때, 거두기 시작하는 때, 다 거두는 때
const REACHED := 0.11
const HELD := 0.30
const SECONDS := 0.62
## 바닥에서 뜬 높이
const HIGH := 14.0
const LOOP := Vector2(40, 23)

var _hand := Vector2.ZERO
var _from := Vector2.ZERO
var _way := Vector2.LEFT
var _long := 0.0
var _age := SECONDS
var _line := Line2D.new()
var _loop := Line2D.new()


func _init() -> void:
	z_index = 3
	for line: Line2D in [_line, _loop]:
		line.texture = ROPE
		line.texture_mode = Line2D.LINE_TEXTURE_TILE
		line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		line.width = WIDE
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(line)
	_loop.closed = true
	hide()


## hand는 줄을 쥔 손, from은 바닥에서 길이 시작되는 자리
func throw(hand: Vector2, from: Vector2, way: Vector2, long: float) -> void:
	_hand = hand
	_from = from
	_way = way
	_long = long
	_age = 0.0
	show()


func busy() -> bool:
	return _age < SECONDS


func _physics_process(delta: float) -> void:
	if not busy():
		return
	_age += delta
	visible = busy()
	var out := ease(minf(_age / REACHED, 1.0), 0.6) * (1.0 - ease(clampf((_age - HELD) / (SECONDS - HELD), 0.0, 1.0), 2.2))
	var reach := (_long - LOOP.x) * out
	var loose := (1.0 - out) * 16.0      # 뻗는 동안과 거두는 동안에는 줄이 출렁인다
	var points := PackedVector2Array([_hand])
	var steps := maxi(int(reach / LINK), 2)
	for i in range(1, steps + 1):
		var far := reach * i / steps
		var aloft := 1.0 - far / _long      # 손 높이에서 나와 길 끝에 닿을 때까지 천천히 내려온다
		points.append(_from + _way * far - Vector2(0.0, HIGH) + (_hand - _from) * aloft * aloft + _way.orthogonal() * sin(far * 0.045 - _age * 26.0) * loose * minf(far / 90.0, 1.0))
	_line.points = points
	var end := points[-1]
	var ring := PackedVector2Array()
	for i in 18:
		var turn := TAU * i / 18.0
		ring.append(end + (Vector2(cos(turn), sin(turn)) * LOOP * 0.5 + Vector2(LOOP.x * 0.5, 0.0)).rotated(_way.angle()))
	_loop.points = ring
