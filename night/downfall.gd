class_name Downfall
extends Node2D
## 두억시니의 끝. 비틀거리다 무릎이 꺾이고, 위에서부터 먹으로 풀려 무너져 내린다.

signal ended

const SECONDS := 3.7
const REEL := preload("res://enemy/dueok_reel.png")
const KNEEL := preload("res://enemy/dueok_slam.png")
const SHADER := preload("res://night/downfall.gdshader")
const FOOT := Vector2(360, 630)
const BIG := 0.68
## 무릎이 꺾이는 때, 풀리기 시작하는 때, 다 풀린 때
const DROP_AT := 0.85
const MELT_AT := 1.35
const GONE_AT := 3.35

var pack: GhostPack
var facing := 1.0

var _clock := 0.0
var _dropped := false
var _until_drip := 0.0
var _done := false
var _body := Sprite2D.new()
var _look := ShaderMaterial.new()


func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	var blot := NoiseTexture2D.new()
	blot.width = 128
	blot.height = 128
	blot.seamless = true
	blot.noise = noise
	_look.shader = SHADER
	_look.set_shader_parameter(&"blot", blot)
	_body.material = _look
	_body.texture = REEL
	_body.centered = false
	_body.offset = -FOOT
	_body.scale = Vector2(facing, 1.0) * BIG
	add_child(_body)


func _process(delta: float) -> void:
	_clock += delta
	var melt := clampf((_clock - MELT_AT) / (GONE_AT - MELT_AT), 0.0, 1.0)
	var shake := 3.0 if _clock < DROP_AT else 5.0 * (1.0 - melt)
	_body.position = Vector2(randf_range(-shake, shake), 0.0)
	_body.rotation = 0.07 * sin(_clock * 9.0) * facing if not _dropped else 0.0
	_look.set_shader_parameter(&"gone", melt)
	if not _dropped and _clock > DROP_AT:
		_drop()
	if _clock > MELT_AT and melt < 0.92:
		_drip(delta, melt)
	if _clock > SECONDS and not _done:
		_done = true
		ended.emit()


## 무릎과 두 주먹이 바닥을 친다.
func _drop() -> void:
	_dropped = true
	_body.texture = KNEEL
	_body.scale = Vector2(facing * 1.12, 0.84) * BIG
	create_tween().tween_property(_body, "scale", Vector2(facing, 1.0) * BIG, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pack.omens.ground.burst(SkillInk.Kind.CRACK, global_position, Vector2(620, 390), 0.0, 1.6)
	pack.omens.air.burst(SkillInk.Kind.DUST, global_position + Vector2(0, -20), Vector2(520, 240), 0.0, 0.8)
	pack.quaked.emit(1.0)


## 풀린 먹이 둘레로 튀며 흘러내린다.
func _drip(delta: float, melt: float) -> void:
	_until_drip -= delta
	if _until_drip > 0.0:
		return
	_until_drip = 0.11
	var at := global_position + Vector2(randf_range(-110, 110), -lerpf(300.0, 20.0, melt))
	pack.player.ink.spray(at, Vector2(randf_range(-0.8, 0.8), randf_range(0.2, 1.0)).normalized(), 0.8)
	if randf() < 0.35:
		pack.player.ink.thud(global_position, Vector2(150, 50))
		pack.quaked.emit(0.24)
