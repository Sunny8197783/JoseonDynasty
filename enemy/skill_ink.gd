class_name SkillInk
extends Node2D
## 보스 기술의 먹 이펙트. 종류마다 터지는 순간, 가장 큰 순간, 흩어지는 순간의 그림 세 장을 넘겨 보여 준다.

enum Kind { CRACK, FISSURE, CLAW, ROAR, DUST }

const PICTURES: Array[Array] = [
	[preload("res://enemy/fx_crack1.png"), preload("res://enemy/fx_crack2.png"), preload("res://enemy/fx_crack3.png")],
	[preload("res://enemy/fx_fissure1.png"), preload("res://enemy/fx_fissure2.png"), preload("res://enemy/fx_fissure3.png")],
	[preload("res://enemy/fx_claw1.png"), preload("res://enemy/fx_claw2.png"), preload("res://enemy/fx_claw3.png")],
	[preload("res://enemy/fx_roar1.png"), preload("res://enemy/fx_roar2.png"), preload("res://enemy/fx_roar3.png")],
	[preload("res://enemy/fx_dust1.png"), preload("res://enemy/fx_dust2.png"), preload("res://enemy/fx_dust3.png")],
]
## 다음 그림으로 넘어가는 때(0~1)
const SECOND := 0.14
const THIRD := 0.55
## 터지는 순간의 크기(다 퍼졌을 때가 1). 여기 없는 것은 거의 제 크기로 터진다.
const BORN := {Kind.ROAR: 0.35}
const BORN_USUAL := 0.82


class Burst:
	var kind: Kind
	var at: Vector2
	var size: Vector2
	var turn: float
	var seconds: float
	var age: float


var _live: Array[Burst] = []


## size는 다 퍼졌을 때의 크기. 가로가 음수면 좌우로 뒤집는다. after초 뒤에 터진다.
func burst(kind: Kind, at: Vector2, size: Vector2, turn := 0.0, seconds := 0.6, after := 0.0) -> void:
	var made := Burst.new()
	made.kind = kind
	made.at = at
	made.size = size
	made.turn = turn
	made.seconds = seconds
	made.age = -after
	_live.append(made)


func _physics_process(delta: float) -> void:
	if _live.is_empty():
		return
	for i in range(_live.size() - 1, -1, -1):
		_live[i].age += delta
		if _live[i].age > _live[i].seconds:
			_live.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for made in _live:
		if made.age < 0.0:
			continue
		var t := made.age / made.seconds
		var step := 0 if t < SECOND else 1 if t < THIRD else 2
		var size := made.size.abs() * lerpf(BORN.get(made.kind, BORN_USUAL), 1.04, ease(t, 0.25))
		draw_set_transform(made.at, made.turn, Vector2(signf(made.size.x), 1.0))
		draw_texture_rect(PICTURES[made.kind][step], Rect2(-size * 0.5, size), false, Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, t)))
	draw_set_transform(Vector2.ZERO)
