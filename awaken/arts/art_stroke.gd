extends Art
## 검, 한칼: 세 번째로 휘두를 때마다 겨눈 쪽으로 곧은 붓획 하나가 화면 끝에서 끝까지 단숨에 그어진다.
## 획은 바닥에 그려지고 붓털 결을 따라 금세 마른다.

const EVERY := 3
const PART := 2.9
const WIDTH := 172.0
const KEPT := 2
const INK := Color(0.07, 0.06, 0.075)
const CHEST := Vector2(0, -30)
## 획의 양옆으로 먹이 튀는 자리 수
const DROPS := 9

var _cuts: Array[ScreenCut] = []
var _next := 0
var _count := 0
var _voice := AudioStreamPlayer.new()


func wake() -> void:
	for i in KEPT:
		var cut := ScreenCut.new()
		cut.picture = preload("res://ui/big_stroke.png")
		cut.tint = INK
		add_strike(cut)
		_cuts.append(cut)
	_voice.stream = preload("res://enemy/sound/swing_3.wav")
	_voice.volume_db = -11.0
	add_child(_voice)
	player.swung.connect(_on_swung)


func _process(_delta: float) -> void:
	for cut in _cuts:
		if cut.visible:
			cut.fade(yields())


func _on_swung(aim: Vector2) -> void:
	_count += 1
	if _count % EVERY != 0 or not fighting():
		return
	var cut := _cuts[_next]
	_next = (_next + 1) % KEPT
	cut.damage = hit(PART)
	cut.swing = player.arsenal.swing
	var view := ghosts.camera.seen()
	var from := player.global_position + CHEST
	cut.cut(from, aim, view, WIDTH * wide())
	for i in DROPS:
		var at := from + aim * lerpf(-0.45, 0.45, (i + randf()) / DROPS) * view.size.x
		player.ink.shed(at, aim.rotated(PI * 0.5 * (1.0 if i % 2 else -1.0)), 0.6, 1.0)
	_voice.pitch_scale = randf_range(0.72, 0.80)
	_voice.play()
	player.arsenal.pounded.emit(0.25)
