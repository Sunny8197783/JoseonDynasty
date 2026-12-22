class_name Intro
extends CanvasLayer
## 게임을 켜면 한 번 나오는 첫 장면. 빈 종이를 내려다보고 있으면 먹 한 방울이 뚝 떨어지고, 먹이 번져 간 자리에 메인 화면이 드러난다.
## 아무 키나 누르면 건너뛴다.

## 빈 종이만 보이는 시간, 방울이 떨어지는 시간, 다 번질 때까지의 시간(초)
const STILL := 0.8
const FALL := 0.62
const SPREAD := 2.7
## 건너뛰면 이만큼 만에 걷힌다.
const HURRY := 0.25
## 화면이 잠깐 멈칫해도 장면을 건너뛰지 않게 한 번에 흐르는 시간을 묶는다.
const LONGEST := 0.05

var _time := 0.0
var _landed := false
var _skipped := false

@onready var _sheet: ColorRect = $Sheet
@onready var _look: ShaderMaterial = $Sheet.material


func _ready() -> void:
	hide()
	set_process(false)
	set_process_input(false)


func play() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.seed = 11
	var blot := NoiseTexture2D.new()
	blot.width = 256
	blot.height = 256
	blot.seamless = true
	blot.noise = noise
	_look.set_shader_parameter(&"blot", blot)
	_paint()
	show()
	set_process(true)
	set_process_input(true)


func playing() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	_time += minf(delta, LONGEST)
	if not _landed and _time >= STILL + FALL:
		_landed = true
		$Drop.play()
		$Spread.play()
	if _time > STILL + FALL + SPREAD:
		queue_free()
	_paint()


func _paint() -> void:
	_look.set_shader_parameter(&"size", _sheet.size)
	_look.set_shader_parameter(&"clock", _time)
	_look.set_shader_parameter(&"fall", (_time - STILL) / FALL)
	_look.set_shader_parameter(&"spread", _time - STILL - FALL)


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _skipped or not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	_skipped = true
	set_process(false)
	for sound: AudioStreamPlayer in [$Drop, $Spread]:
		sound.stop()
	var tween := create_tween()
	tween.tween_property(_sheet, "modulate:a", 0.0, HURRY)
	tween.tween_callback(queue_free)
