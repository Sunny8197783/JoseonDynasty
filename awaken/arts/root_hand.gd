class_name RootHand
extends Node2D
## 땅에서 솟아 귀신을 움켜쥐는 뿌리 손아귀. 한 밑동에서 갈라진 마디진 뿌리 넷이 벌어진 채 솟았다가, 둘은 등 뒤에서 둘은 앞에서 오므라든다.

const CLAWS: Array[Texture2D] = [preload("res://awaken/root_claw_1.png"), preload("res://awaken/root_claw_2.png"), preload("res://awaken/root_claw_3.png")]
const BLOB := preload("res://player/shadow.png")
## 그림에서 뿌리가 땅에 닿는 점
const FOOT := Vector2(105, 173)
const SHOWN := 0.61
const RISE := 0.12
const CLOSE := 0.17
## 벌어졌을 때의 각도
const OPEN := 0.70
## 등 뒤의 뿌리는 귀신의 발보다 이만큼 위에서 솟아 귀신에게 가려진다.
const BACK := 14.0

var _size := 1.0
var _flip := 1.0
var _kind := 0
var _up := 0.0
var _open := 0.0
var _back := Node2D.new()


func _init() -> void:
	y_sort_enabled = true
	_back.position.y = -BACK
	_back.draw.connect(_draw_back)
	add_child(_back)


func start(index: int, size: float) -> void:
	_kind = index % 2
	_flip = -1.0 if (index / 2) % 2 else 1.0
	_size = size * randf_range(0.94, 1.08)
	modulate.a = 1.0
	hide()


## age는 솟기 시작한 뒤 흐른 시간, sink는 거두는 정도(0~1)
func show_at(age: float, sink: float, veil: float) -> void:
	visible = age > 0.0
	if not visible:
		return
	modulate.a = move_toward(modulate.a, veil, 0.12)
	_up = ease(clampf(age / RISE, 0.0, 1.0), 0.45) * (1.0 - ease(sink, 1.8))
	var shut := ease(clampf((age - RISE * 0.6) / CLOSE, 0.0, 1.0), 2.4)
	_open = OPEN * (1.0 - shut) + 0.4 * sink + 0.07 * sin(age * 21.0) * exp(-age * 3.0)
	queue_redraw()
	_back.queue_redraw()


func _draw() -> void:
	var wide := 46.0 * _size
	draw_texture_rect(BLOB, Rect2(-wide * 1.3, -wide * 0.36, wide * 2.6, wide * 0.80), false, Color(1, 1, 1, _up))      # 갈라진 땅의 그늘
	_claw(self, _kind, Vector2(-4, 4), 1.0, 1.0)
	_claw(self, 1 - _kind, Vector2(5, 6), -1.0, 1.0)


func _draw_back() -> void:
	_claw(_back, 2, Vector2(-8, BACK - 4), 1.0, 1.22)
	_claw(_back, 2, Vector2(10, BACK - 4), -1.0, 1.08)


## 뿌리 하나. side가 1이면 왼쪽에서 솟아 오른쪽으로 굽는다.
func _claw(on: Node2D, picture: int, at: Vector2, side: float, tall: float) -> void:
	var way := side * _flip
	var shown := SHOWN * _size * tall
	on.draw_set_transform(Vector2(at.x * _flip, at.y) * _size, -_open * way, Vector2(shown * way, shown * maxf(_up, 0.01)))
	on.draw_texture_rect(CLAWS[picture], Rect2(-FOOT, CLAWS[picture].get_size()), false)
	on.draw_set_transform(Vector2.ZERO)
