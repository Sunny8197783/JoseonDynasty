class_name IaiFlash
extends Node2D
## 발도의 빛. 검은 보이지 않고, 순식간에 그어진 선만 잠깐 남았다가 가늘어진다. 뒤이어 칼자루가 반짝인다.

const LINGER := 0.20
const GLINT := 0.16
## 번쩍임을 껐을 때의 짙기
const SOFT := 0.3

var _cut: Tween
var _shine: Tween

@onready var _line: Sprite2D = $Line
@onready var _glint: Sprite2D = $Glint


func _ready() -> void:
	_line.hide()
	_glint.hide()


func cut() -> void:
	if _cut:
		_cut.kill()
	_line.scale = Vector2(1.0, 1.0)
	_line.modulate.a = 1.0 if Settings.flash else SOFT
	_line.show()
	_cut = create_tween().set_parallel()
	_cut.tween_property(_line, ^"scale", Vector2(1.12, 0.72), LINGER).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_cut.tween_property(_line, ^"modulate:a", 0.0, LINGER * 0.6).set_delay(LINGER * 0.4)
	_cut.chain().tween_callback(_line.hide)


## 검이 검집에 다시 들어가는 순간의 반짝임
func click() -> void:
	if _shine:
		_shine.kill()
	_glint.scale = Vector2.ONE * 0.3
	_glint.rotation = 0.0
	_glint.visible = Settings.flash
	_shine = create_tween()
	_shine.tween_property(_glint, ^"scale", Vector2.ONE * 1.1, GLINT * 0.35)
	_shine.tween_property(_glint, ^"scale", Vector2.ZERO, GLINT * 0.65)
	_shine.parallel().tween_property(_glint, ^"rotation", 0.8, GLINT * 0.65)
	_shine.tween_callback(_glint.hide)
