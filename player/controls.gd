class_name Controls
## 조작 키. 처음 한 번만 등록한다.

const KEYS := {
	&"left": [KEY_A, KEY_LEFT], &"right": [KEY_D, KEY_RIGHT], &"up": [KEY_W, KEY_UP], &"back": [KEY_S, KEY_DOWN],
	&"throw": [KEY_K], &"again": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
	&"choose": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], &"escape": [KEY_ESCAPE, KEY_P], &"shuffle": [KEY_R],
}
const BUTTONS := {&"throw": MOUSE_BUTTON_RIGHT, &"again": MOUSE_BUTTON_LEFT}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):      # 다시 시작했을 때
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if BUTTONS.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = BUTTONS[action]
			InputMap.action_add_event(action, click)
