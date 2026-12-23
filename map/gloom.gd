class_name Gloom
extends CanvasLayer
## 싸움터를 조이는 어둠. 화면 가장자리가 먹빛으로 어둡고, 재가 천천히 날린다. 글씨와 막대(Run)보다 아래에 있다.

const DUSK := preload("res://map/lair_dusk.png")
const ASH := preload("res://map/lair_ash.png")
const FLAKES := 34

var _dusk := TextureRect.new()
var _ash := CPUParticles2D.new()


func _ready() -> void:
	layer = 1
	_dusk.texture = DUSK
	_dusk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dusk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dusk)
	_ash.texture = ASH
	_ash.amount = FLAKES
	_ash.lifetime = 9.0
	_ash.preprocess = 9.0
	_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ash.direction = Vector2(-1, 0.35)
	_ash.spread = 24.0
	_ash.gravity = Vector2(-4, 5)
	_ash.initial_velocity_min = 18.0
	_ash.initial_velocity_max = 62.0
	_ash.angular_velocity_min = -70.0
	_ash.angular_velocity_max = 70.0
	_ash.angle_max = 360.0
	_ash.scale_amount_min = 0.25
	_ash.scale_amount_max = 0.85
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	_ash.color_ramp = fade
	add_child(_ash)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var view := get_viewport().get_visible_rect().size
	_ash.position = view * Vector2(0.62, 0.45)
	_ash.emission_rect_extents = view * 0.6


## 날이 밝아 온다. part(0~1)만큼 어둠이 걷힌다.
func lift(part: float) -> void:
	_dusk.modulate.a = 1.0 - part
	_ash.modulate.a = 1.0 - part
