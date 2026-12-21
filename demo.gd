extends Node
## "-- demo"로 실행하면 정해진 순서대로 조작하고 끝낸다. 움직임을 영상으로 확인할 때 쓴다.

const STEPS := [
	[2.3, []], [1.5, [&"right"]], [2.2, [&"left"]], [1.0, [&"right", &"up"]], [1.0, [&"back"]], [0.3, []],
	[0.5, [&"throw"]], [0.4, [&"right"]], [0.4, [&"right", &"throw"]], [0.5, [&"right"]],
	[0.8, [&"hurt"]], [1.5, [&"down"]], [1.2, [&"left"]], [0.8, []],
]


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("demo"):
		return
	for step: Array in STEPS:
		for action: StringName in step[1]:
			Input.action_press(action)
		await get_tree().create_timer(step[0]).timeout
		for action: StringName in step[1]:
			Input.action_release(action)
	get_tree().quit()
