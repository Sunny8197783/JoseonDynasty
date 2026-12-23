extends SceneTree
## 모든 화면 장면의 글씨와 그림 자리를 적는다. 원본과 웹 묶음에서 각각 돌려 견주면 묶을 때 자리가 풀린 것을 찾는다. (art_source/rects.sh)

const SCENES := ["res://ui/run.tscn", "res://ui/card.tscn", "res://menu/main_menu.tscn", "res://menu/pause.tscn", "res://menu/menu_screen.tscn", "res://menu/settings_screen.tscn", "res://menu/result_board.tscn",
	"res://menu/pages/stage_page.tscn", "res://menu/pages/training_page.tscn", "res://menu/pages/weapon_page.tscn", "res://menu/pages/job_page.tscn", "res://menu/pages/codex_page.tscn"]


func _init() -> void:
	for path: String in SCENES:
		var made: Node = (load(path) as PackedScene).instantiate()
		made.set_script(null)
		_write(made, made, path.get_file())
		made.free()
	quit()


func _write(node: Node, top: Node, scene: String) -> void:
	if node is Control:
		var c: Control = node
		print("자리 %s %s %s %s" % [scene, top.get_path_to(node), [c.anchor_left, c.anchor_top, c.anchor_right, c.anchor_bottom], [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom]])
	for child in node.get_children():
		_write(child, top, scene)
