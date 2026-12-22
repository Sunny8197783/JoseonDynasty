class_name DemoHands
extends Node
## 자동 시험의 손과 눈. 진짜처럼 키와 마우스를 누르고, 화면을 찍고, 맞는지 적는다.

## 다시 불러온 뒤에도 이어서 센다.
static var _failed := 0


func _asked(word: String) -> bool:
	return OS.get_cmdline_user_args().has(word)


func _check(what: String, good: bool) -> void:
	print("%s %s" % ["통과" if good else "실패", what])
	if not good:
		_failed += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	var size := get_window().size
	get_viewport().get_texture().get_image().save_png(("user://" if _asked("pack") else "res://art_source/") + "_menu_%s%s.png" % [title, "_%dx%d" % [size.x, size.y] if size != Vector2i(1280, 720) else ""])


func _tap(key: Key) -> void:
	for down in [true, false]:
		var press := InputEventKey.new()
		press.physical_keycode = key
		press.pressed = down
		Input.parse_input_event(press)
	Input.flush_buffered_events()


func _click(row: Control) -> void:
	var at := row.get_screen_transform() * Vector2(60.0, row.size.y * 0.5)
	for down in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = at
		press.global_position = at
		press.pressed = down
		Input.parse_input_event(press)
