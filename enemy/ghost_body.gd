class_name GhostBody
extends Node2D
## 귀신의 모습. 걸음과 기울기, 맞을 때의 눌림과 번쩍임, 두 동강 나며 먹으로 풀리는 것, 발밑 그림자를 그린다.

const SHADOW := preload("res://player/shadow.png")
const SHADER := preload("res://enemy/ghost.gdshader")
## 그림자와 칼자국, 가슴 높이를 정할 때 기준이 된 그림 크기
const USUAL_SCALE := 0.37
const USUAL_FOOT := 336.0
## 두 동강 난 몸이 미끄러지는 시간과 거리
const SPLIT_SECONDS := 0.20
const SLIDE := 0.085
## 바닥에서 떠 있는 높이
const HOVER := 7.0
## 큰 보스가 내딛는 앞발의 자리(왼쪽을 볼 때, 크기 1에서)
const STEP_AT := Vector2(-34, -4)
## 두억시니의 칼자국이 나는 높이(발에서부터, 키에 대한 비율)와 흩어지는 정도. 얼굴과 다리 사이를 비켜 가슴과 배에 난다.
const CUT_HIGH := 0.47
const CUT_LOOSE := Vector2(30, 14)
## 보스의 칼자국: 가로에서 기우는 끝, 길이의 배수
const CUT_LEAN := 0.55
const CUT_SHORT := 0.55
## 겁에 질려 주저앉은 모양
const COWER := Vector2(1.16, 0.70)

## 주인공을 얼마나 넓게 가리는가(달걀귀신이 1)
var size := 1.0
## 1 = 왼쪽(그림 그대로), -1 = 오른쪽
var facing := 1.0
var pace := 1.0
var beat := 0.0

var _ghost: Ghost
var _turn := 1.0
var _spring := Vector2.ONE
var _spring_speed := Vector2.ZERO
var _flash := 0.0
var _walk := GhostWalk.new()
var _picture := Sprite2D.new()
var _cut := GhostCut.new()
var _look := ShaderMaterial.new()


func _init(ghost: Ghost, blot: Texture2D) -> void:
	_ghost = ghost
	_look.shader = SHADER
	_look.set_shader_parameter(&"blot", blot)
	_picture.material = _look
	_picture.centered = false
	add_child(_picture)
	add_child(_cut)


func start() -> void:
	var data := _ghost.data
	_picture.offset = -data.foot
	_look.set_shader_parameter(&"sway", 1.0 if data.floats else 0.0)
	size = data.picture_scale / USUAL_SCALE * data.foot.y / USUAL_FOOT
	_cut.position = _cut_at()
	_cut.z_index = 0 if data.boss else 2      # 보스의 칼자국은 앞에 선 주인공을 지나가지 않는다
	_spring = Vector2.ONE
	_flash = 0.0
	_cut.close()
	_walk.start()
	beat = randf() * TAU
	pace = randf_range(0.88, 1.12)


## 상태가 바뀌었다.
func change(hurt: bool) -> void:
	_picture.texture = _ghost.data.reel if hurt else _ghost.data.drift
	queue_redraw()


## 동작 그림을 t(0~1)에 맞춰 넘긴다. 그 동작의 그림이 없으면 그대로 둔다.
func play(name_of: StringName, t: float) -> void:
	var frames: Array = _ghost.data.acts.get(name_of, [])
	if not frames.is_empty():
		_picture.texture = frames[clampi(int(t * frames.size()), 0, frames.size() - 1)]


## 그림에 붙어 함께 움직이고 뒤집히고 스러지는 것(구미호의 꼬리)을 등 뒤에 단다.
func wear(thing: Node2D) -> void:
	thing.show_behind_parent = true
	thing.use_parent_material = true
	_picture.add_child(thing)


func squash(shape: Vector2) -> void:
	_spring = shape
	_spring_speed = Vector2.ZERO


## 맞았다. way는 밀려나는 쪽, much는 새까매지는 정도
func wince(way: Vector2, much: float) -> void:
	_flash = much
	var lean := way.angle() + randf_range(0.22, 0.5) * (1.0 if randf() < 0.5 else -1.0)
	if _ghost.data.boss:      # 큰 몸에서는 윗몸을 비스듬히 지난다. 다리 사이에 곧게 서지 않게
		lean = clampf(wrapf(lean, -PI * 0.5, PI * 0.5), -CUT_LEAN, CUT_LEAN)
	_cut.position = _cut_at()
	_cut.open(lean)


## 칼자국의 가운데. 쓰러질 때 두 동강 나는 자리(허리)와 맞춘다. 두억시니는 동강 나지 않으므로 가슴께에서 흩어진다.
func _cut_at() -> Vector2:
	var data := _ghost.data
	if not data.heavy:
		return Ghost.CHEST * size
	return Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * CUT_LOOSE - Vector2(0.0, data.foot.y * data.picture_scale * CUT_HIGH)


func show_body(delta: float) -> void:
	var state := _ghost.state
	var since := _ghost.since
	var rest := COWER if _ghost.grip.held() and _ghost.grip.cowering else Vector2.ONE
	_spring_speed += ((rest - _spring) * 520.0 - _spring_speed * 24.0) * delta
	_spring += _spring_speed * delta
	_flash = maxf(_flash - delta * 15.0, 0.0)
	_cut.thin_out((0.85 if state == Ghost.State.FADE else 0.62) * size * (CUT_SHORT if _ghost.data.boss else 1.0), delta)
	if state in [Ghost.State.RISE, Ghost.State.DRIFT]:
		_step(delta)
	beat += delta * (4.6 if state != Ghost.State.REEL else 11.0) * pace
	_turn = move_toward(_turn, facing, delta * 9.0)
	var gone := 0.0
	var lean := _ghost.velocity.x / 148.0 * 0.07 * facing + 0.035 * sin(beat * 0.9 + 0.8)
	if not _ghost.data.floats:
		lean = 0.045 * sin(beat)
	match state:
		Ghost.State.ACT:
			lean = _ghost.act_lean
			gone = _ghost.act_fade
		Ghost.State.RISE:
			gone = 1.0 - since / Ghost.RISE_SECONDS
		Ghost.State.REEL:
			lean = 0.26 * (1.0 - since / Ghost.REEL_SECONDS)
		Ghost.State.FADE:
			gone = ease(clampf((since - 0.14) / (Ghost.FADE_SECONDS - 0.14), 0.0, 1.0), 1.3)
			lean = 0.22
		Ghost.State.LEAVE:
			gone = ease(clampf((since - _ghost.wait) / Ghost.LEAVE_SECONDS, 0.0, 1.0), 1.6)
	var shake := maxf(_ghost.act_shake, 1.7 if _ghost.grip.held() else 0.0)
	_picture.position.y = -HOVER - 2.5 * sin(beat) if _ghost.data.floats else -5.0 * absf(sin(beat)) * minf(_ghost.velocity.length() / 60.0, 1.0)
	_picture.position.y -= _ghost.act_lift
	_picture.position.x = randf_range(-shake, shake)
	_picture.rotation = lean * signf(_turn)
	_picture.scale = Vector2(signf(_turn) * maxf(absf(_turn), 0.12), 1.0) * _spring * _ghost.data.picture_scale
	_look.set_shader_parameter(&"beat", beat)
	_look.set_shader_parameter(&"flash", minf(_flash, 1.0))
	var line := Vector2.from_angle(_cut.line)
	_look.set_shader_parameter(&"slide", 0.0 if state != Ghost.State.FADE else SLIDE * ease(minf(since / SPLIT_SECONDS, 1.0), 0.35))
	_look.set_shader_parameter(&"line", Vector2(line.x * signf(_turn), line.y))
	_look.set_shader_parameter(&"gone", clampf(gone, 0.0, 1.0))
	if gone > 0.0 or state == Ghost.State.RISE:
		queue_redraw()


## 걷는다. 보스는 발을 디딜 때마다 바닥이 울리고, 내딛는 발 밑(몸 뒤)에서 먼지가 인다. 다리 사이에서는 일지 않는다.
func _step(delta: float) -> void:
	var data := _ghost.data
	var moved := _ghost.velocity.length() * delta
	_picture.texture = _walk.picture(data, moved, delta)
	if data.heavy and _walk.landed(data, moved):
		_ghost.pack.quaked.emit(minf(0.072 * size, 0.28))
		_ghost.pack.omens.ground.burst(SkillInk.Kind.DUST, _ghost.global_position + STEP_AT * Vector2(facing, 1.0) * size, Vector2(46, 23) * size, 0.0, 0.4)


func _draw() -> void:
	var there := 1.0
	match _ghost.state:
		Ghost.State.RISE:
			there = _ghost.since / Ghost.RISE_SECONDS
		Ghost.State.ACT:
			there = 1.0 - _ghost.act_fade
		Ghost.State.FADE:
			there = 1.0 - _ghost.since / Ghost.FADE_SECONDS
		Ghost.State.LEAVE:
			there = 1.0 - (_ghost.since - _ghost.wait) / Ghost.LEAVE_SECONDS
	draw_texture_rect(SHADOW, Rect2(-36.0 * size, -10.0 * size, 72.0 * size, 22.0 * size), false, Color(1, 1, 1, clampf(there, 0.0, 1.0) * 0.6))
