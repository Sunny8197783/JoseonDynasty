class_name FollowCamera
extends Camera2D
## 주인공을 부드럽게 따라가고, 맵 끝에서는 멈춰 선다.

const FOLLOW := 9.0

@export var arena: Arena


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	var limit := arena.view_limit()
	limit_left = int(limit.position.x)
	limit_top = int(limit.position.y)
	limit_right = int(limit.end.x)
	limit_bottom = int(limit.end.y)
	position_smoothing_enabled = true
	position_smoothing_speed = FOLLOW
	reset_smoothing()


## 지금 화면에 보이는 곳
func seen() -> Rect2:
	var view := get_viewport_rect().size
	return Rect2(get_screen_center_position() - view * 0.5, view)
