class_name BossBar
extends Control
## 보스의 이름과 남은 체력. 보스가 나타나면 화면 아래에 붉은 붓줄로 그어지고, 쓰러지거나 새벽이 오면 사라진다.

const LINE := preload("res://ui/growth_line.png")
const EMPTY := Color(0.11, 0.098, 0.115, 0.28)
const LOST := Color(0.11, 0.098, 0.115, 0.75)
const FULL := Color(0.66, 0.14, 0.19)
const LINE_HIGH := 30.0

var _boss: Ghost
var _shown := 0.0

@onready var _name: Label = $Name


func _ready() -> void:
	modulate.a = 0.0


func watch(boss: Ghost) -> void:
	_boss = boss
	_shown = 0.0
	_name.text = boss.data.title
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	if not _boss:
		return
	_shown = lerpf(_shown, _boss.vigor(), 1.0 - exp(-5.0 * delta))
	queue_redraw()
	if not _boss.can_be_hit():
		_boss = null
		_shown = 0.0
		create_tween().tween_property(self, "modulate:a", 0.0, 0.8)


func _draw() -> void:
	var left := _boss.vigor() if _boss else 0.0
	_stroke(1.0, EMPTY)
	_stroke(maxf(_shown, left), LOST)
	_stroke(minf(left, _shown), FULL)


func _stroke(part: float, color: Color) -> void:
	var span := LINE.get_size()
	draw_texture_rect_region(LINE, Rect2(0, size.y - LINE_HIGH, size.x * part, LINE_HIGH), Rect2(0, 0, span.x * part, span.y), color)
