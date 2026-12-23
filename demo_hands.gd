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
	if _asked("pack"):      # 묶음 시험은 누르는 것만 본다. 같은 화면은 원본 시험이 찍는다
		return
	var size := get_window().size
	get_viewport().get_texture().get_image().save_png("res://art_source/_menu_%s%s.png" % [title, "_%dx%d" % [size.x, size.y] if size != Vector2i(1280, 720) else ""])


func _tap(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(key: Key, down: bool) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = key
	press.pressed = down
	Input.parse_input_event(press)
	Input.flush_buffered_events()


func _click(row: Control) -> void:
	var at := _on_window(row) * Vector2(minf(60.0, row.size.x * 0.5), row.size.y * 0.5)
	for down in [true, false]:
		_button(at, down)


## 화면에 그려진 것이 창의 어느 점에 있는가. 창이 작으면 화면이 줄어들므로 그만큼 옮긴다.
func _on_window(what: Control) -> Transform2D:
	return get_viewport().get_final_transform() * what.get_global_transform_with_canvas()


func _middle(cell: Control) -> Vector2:
	return _on_window(cell) * (cell.size * 0.5)


func _button(at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = at
	press.global_position = at
	press.pressed = down
	Input.parse_input_event(press)


## 누른 채 옮기고 뗀다.
func _drag(from: Vector2, to: Vector2) -> void:
	_button(from, true)
	for i in 6:
		var slide := InputEventMouseMotion.new()
		slide.position = from.lerp(to, (i + 1) / 6.0)
		slide.global_position = slide.position
		slide.relative = (to - from) / 6.0
		slide.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(slide)
		await get_tree().process_frame
	_button(to, false)
	await _wait(0.4)
