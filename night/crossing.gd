class_name Crossing
extends CanvasLayer
## 두억시니의 싸움터로 넘어가는 장면. 먹이 화면을 덮고, 어둠 속에서 발소리가 세 번 다가오고, 붉은 달 앞에 그림자가 일어서고, 이름이 새겨진다.

const VEIL := preload("res://ui/ink_veil.gdshader")
const MOON := preload("res://map/lair_moon.png")
const PEAK := preload("res://map/lair_peak1.png")
const FONT := preload("res://ui/font/NanumBrushScript-Regular.ttf")
const STEP := preload("res://enemy/sound/slam.wav")
const DRUM := preload("res://night/sound/drum.wav")
const PAPER := Color(0.945, 0.918, 0.86)
const CLOSED := -160.0

## 덮는 시간, 발소리 사이, 그림자가 일어서는 시간, 이름을 다 새기고 머무는 시간, 걷히는 시간
const CLOSE := 0.85
const STEPS: Array[float] = [0.35, 0.62, 0.62]
const RISE := 0.75
const LETTER := 0.13
const HOLD := 1.0
const OPEN := 0.85
## 발소리마다 달이 드러나는 정도
const MOONLIGHT: Array[float] = [0.16, 0.38, 1.0]
const SHAKE := 26.0

var _ink := ColorRect.new()
## 흔들리는 무대. 화면 한가운데가 (0, 0)이다.
var _stage := Node2D.new()
var _moon := Sprite2D.new()
var _peaks: Array[Sprite2D] = []
var _shadow := Sprite2D.new()
var _letters: Array[Label] = []
var _voice := AudioStreamPlayer.new()
var _drum := AudioStreamPlayer.new()
var _shaken := 0.0
var _clock := 0.0
var _once: Array[Texture2D] = []


func _ready() -> void:
	layer = 6
	hide()
	set_process(false)
	_ink.material = ShaderMaterial.new()
	(_ink.material as ShaderMaterial).shader = VEIL
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.seed = 4
	var blot := NoiseTexture2D.new()
	blot.width = 256
	blot.height = 256
	blot.seamless = true
	blot.noise = noise
	(_ink.material as ShaderMaterial).set_shader_parameter(&"blot", blot)
	_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ink)
	add_child(_stage)
	_moon.texture = MOON
	_stage.add_child(_moon)
	for side: float in [-1.0, 1.0]:
		var peak := Sprite2D.new()
		peak.texture = PEAK
		peak.modulate = Color(0.55, 0.5, 0.55)
		peak.scale = Vector2(side * 1.35, 1.15)
		peak.position = Vector2(side * 455.0, 215.0)
		_stage.add_child(peak)
		_peaks.append(peak)
	_shadow.centered = false
	_stage.add_child(_shadow)
	_voice.stream = STEP
	_voice.max_polyphony = 3
	add_child(_voice)
	_drum.stream = DRUM
	add_child(_drum)


## 먹이 화면 가장자리에서 밀려와 온통 까매진다.
func close() -> Signal:
	var view := get_viewport().get_visible_rect().size
	_stage.position = view * 0.5
	_stage.hide()
	var look := _ink.material as ShaderMaterial
	look.set_shader_parameter(&"size", view)
	look.set_shader_parameter(&"center", view * 0.5)
	look.set_shader_parameter(&"soft", 18.0)
	look.set_shader_parameter(&"strength", 1.0)
	_ink.self_modulate.a = 1.0
	_set_hole(view.length() + 130.0)
	show()
	var tween := create_tween()
	tween.tween_method(_set_hole, view.length() * 0.56, CLOSED, CLOSE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return tween.finished


## 발소리가 세 번 다가오고, 달 앞에 그림자가 일어서고, 이름이 새겨진다.
func approach(boss: GhostData) -> void:
	_shadow.texture = boss.drift
	_shadow.offset = -boss.foot
	_shadow.modulate = Color(0.10, 0.08, 0.09, 0.0)
	_shadow.scale = Vector2.ONE * 1.02
	_moon.modulate.a = 0.0
	_moon.scale = Vector2.ONE * 1.62
	_moon.position = Vector2(0, 40)
	_write(boss.title)
	_stage.modulate.a = 1.0
	_stage.show()
	set_process(true)
	for i in STEPS.size():
		await _wait(STEPS[i])
		_step(i)
	await _wait(0.4)
	var tween := create_tween().set_parallel()
	_shadow.position = Vector2(0, 720)
	tween.tween_property(_shadow, "modulate:a", 1.0, 0.2)
	tween.tween_property(_shadow, "position:y", 344.0, RISE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_voice.pitch_scale = 0.42
	_voice.play()
	await _wait(RISE * 0.8)
	for i in _letters.size():
		_carve(_letters[i])
		await _wait(LETTER)
	await _wait(HOLD)


## 먹이 걷히며 싸움터가 드러난다.
func open() -> void:
	var view := get_viewport().get_visible_rect().size
	(_ink.material as ShaderMaterial).set_shader_parameter(&"center", view * Vector2(0.5, 0.42))
	var tween := create_tween().set_parallel()
	tween.tween_property(_stage, "modulate:a", 0.0, 0.30)
	tween.tween_method(_set_hole, CLOSED, view.length() + 130.0, OPEN).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tween.finished
	hide()
	set_process(false)


## 까만 화면 뒤에서 이 보스의 그림을 모두 한 번씩 그려 둔다.
func show_once(boss: GhostData) -> void:
	for frames: Array in boss.acts.values():
		_once.append_array(frames)
	_once.append_array(boss.walk)
	var spots := Node2D.new()
	spots.draw.connect(func() -> void:
		for i in _once.size():
			spots.draw_texture_rect(_once[i], Rect2(8.0 + i * 5.0, 8, 4, 4), false, Color(1, 1, 1, 0.02)))
	add_child(spots)
	get_tree().create_timer(0.3, false).timeout.connect(spots.queue_free)


## 쿵. 발소리에 어둠이 울리고 달이 조금 더 드러난다.
func _step(count: int) -> void:
	_shaken = 0.55 + 0.25 * count
	_voice.volume_db = -7.0 + 3.5 * count
	_voice.pitch_scale = 0.62 - 0.05 * count
	_voice.play()
	_drum.volume_db = -10.0 + 4.0 * count
	_drum.pitch_scale = 0.6
	_drum.play()
	var tween := create_tween().set_parallel()
	tween.tween_property(_moon, "modulate:a", MOONLIGHT[count], 0.16)
	tween.tween_property(_moon, "position:y", 26.0 - 28.0 * count, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## 이름을 오른쪽에 세로로 적어 둔다. 아직은 보이지 않는다.
func _write(title: String) -> void:
	for letter in _letters:
		letter.queue_free()
	_letters.clear()
	var tall := 146.0
	for i in title.length():
		var letter := Label.new()
		letter.text = title[i]
		letter.add_theme_font_override(&"font", FONT)
		letter.add_theme_font_size_override(&"font_size", 190)
		letter.add_theme_color_override(&"font_color", PAPER)
		letter.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.05, 0.9))
		letter.add_theme_constant_override(&"outline_size", 22)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.size = Vector2(220, 220)
		letter.pivot_offset = letter.size * 0.5
		letter.position = Vector2(465.0, (i - (title.length() - 1) * 0.5) * tall) - letter.size * 0.5 + Vector2(9.0 * sin(i * 2.4), 0)
		letter.modulate.a = 0.0
		_stage.add_child(letter)
		_letters.append(letter)


func _carve(letter: Label) -> void:
	_shaken = maxf(_shaken, 0.45)
	_drum.volume_db = -7.0
	_drum.pitch_scale = 1.0
	_drum.play()
	letter.scale = Vector2.ONE * 1.7
	var tween := create_tween().set_parallel()
	tween.tween_property(letter, "modulate:a", 1.0, 0.07)
	tween.tween_property(letter, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_clock += delta
	_shaken *= exp(-5.5 * delta)
	_stage.position = get_viewport().get_visible_rect().size * 0.5
	if Settings.shake:
		_stage.position += Vector2(sin(_clock * 71.0) * 0.4, cos(_clock * 58.0)) * SHAKE * _shaken


func _set_hole(hole: float) -> void:
	(_ink.material as ShaderMaterial).set_shader_parameter(&"hole", hole)


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
