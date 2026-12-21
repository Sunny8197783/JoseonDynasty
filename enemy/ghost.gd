class_name Ghost
extends Node2D
## 귀신 하나. 주인공을 향해 바닥 위를 스르르 떠온다. 새벽이 오면 스러진다. 풀(GhostPack)이 만들고 되돌려 받는다.

enum State { RISE, DRIFT, REEL, FADE, LEAVE }

const SHADOW := preload("res://player/shadow.png")
const SHADER := preload("res://enemy/ghost.gdshader")
const FOOT_IN_PICTURE := Vector2(192, 336)
const RISE_SECONDS := 0.45
const REEL_SECONDS := 0.24
const FADE_SECONDS := 0.66
const LEAVE_SECONDS := 0.9
## 이보다 무거우면 맞아도 멈칫하지 않는다.
const HEAVY := 3.0
## 그림자와 칼자국, 가슴 높이를 정할 때 기준이 된 그림 크기
const USUAL_SCALE := 0.37
## 두 동강 난 몸이 미끄러지는 시간과 거리(그림 크기에 대한 비율)
const SPLIT_SECONDS := 0.20
const SLIDE := 0.085
const KNOCKBACK := 400.0
const CUT := preload("res://enemy/cut.png")
const CUT_SECONDS := 0.16
## 바닥에서 떠 있는 높이와 맞는 곳(가슴) 높이
const HOVER := 7.0
const CHEST := Vector2(0, -36)

var data: GhostData
var velocity := Vector2.ZERO
var state := State.RISE

var _health := 0.0
var _speed := 0.0
var _size := 1.0
var _wait := 0.0
var _clock := 0.0
var _beat := 0.0
var _pace := 1.0
var _facing := 1.0      # 1 = 왼쪽(그림 그대로), -1 = 오른쪽
var _turn := 1.0
var _hit_by: Dictionary[Strike, int] = {}
var _spring := Vector2.ONE
var _spring_speed := Vector2.ZERO
var _flash := 0.0
var _cut_clock := 1.0
var _cut_line := 0.0
var _picture := Sprite2D.new()
var _cut := Sprite2D.new()
var _look := ShaderMaterial.new()


func _init(blot: Texture2D) -> void:
	_look.shader = SHADER
	_look.set_shader_parameter(&"blot", blot)
	_picture.material = _look
	_picture.centered = false
	_picture.offset = -FOOT_IN_PICTURE
	add_child(_picture)
	_cut.texture = CUT
	_cut.position = CHEST
	_cut.z_index = 2
	_cut.hide()
	add_child(_cut)


func on_spawn(new_data: GhostData, at: Vector2, toughness := 1.0, haste := 1.0) -> void:
	data = new_data
	_health = data.health * toughness
	_speed = data.speed * haste
	_size = data.picture_scale / USUAL_SCALE
	_cut.position = CHEST * _size
	velocity = Vector2.ZERO
	_hit_by.clear()
	_spring = Vector2.ONE
	_flash = 0.0
	modulate.a = 1.0
	_cut_clock = CUT_SECONDS
	_beat = randf() * TAU
	_pace = randf_range(0.88, 1.12)
	global_position = at
	_enter(State.RISE)
	show()


func on_despawn() -> void:
	hide()


func chest() -> Vector2:
	return global_position + CHEST * _size


## 주인공을 얼마나 넓게 가리는가(달걀귀신이 1)
func size() -> float:
	return _size


## 닿으면 아픈가
func dangerous() -> bool:
	return state == State.DRIFT


## 주인공이 맞으며 터져 나온 기운에 밀려난다.
func shove(push: Vector2) -> void:
	if state != State.DRIFT:
		return
	velocity = push / sqrt(data.weight)
	_enter(State.REEL)


## 새벽빛에 after초 뒤 스러진다.
func leave(after: float) -> void:
	if state == State.FADE:
		return
	_enter(State.LEAVE)
	_wait = after


func can_be_hit() -> bool:
	return state not in [State.FADE, State.LEAVE]


## goal에서 reach만큼 떨어진 곳까지 떠간다. 그보다 가까우면 물러난다. apart는 옆 귀신과 겹치지 않게 미는 힘이다. 다 사라졌으면 true
func advance(goal: Vector2, reach: float, apart: Vector2, delta: float) -> bool:
	_clock += delta
	match state:
		State.RISE, State.DRIFT:
			var way := global_position.direction_to(goal) * clampf((global_position.distance_to(goal) - reach) / 10.0, -0.8, 1.0)
			# 스르르 밀려왔다가 멈칫한다.
			var surge := 1.0 + 0.32 * sin(_beat * 0.9)
			var slow := 0.3 if state == State.RISE else 1.0
			velocity = velocity.lerp((way * _speed * _pace + apart * 230.0) * surge * slow, 1.0 - exp(-7.0 * delta))
			if absf(goal.x - global_position.x) > 6.0:
				_facing = 1.0 if goal.x < global_position.x else -1.0
			if state == State.RISE and _clock > RISE_SECONDS:
				_enter(State.DRIFT)
		State.REEL:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-11.0 * delta))
			if _clock > REEL_SECONDS:
				_enter(State.DRIFT)
		State.FADE, State.LEAVE:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	position += velocity * delta
	_show_body(delta)
	return (state == State.FADE and _clock > FADE_SECONDS) or (state == State.LEAVE and _clock > _wait + LEAVE_SECONDS)


## 베였다. 한 번의 공격에는 한 번만 맞는다. 맞았으면 true
func suffer(strike: Strike) -> bool:
	if not can_be_hit() or _hit_by.get(strike, -1) == strike.volley:
		return false
	_hit_by[strike] = strike.volley
	_health -= strike.damage
	_flash = 1.6      # 1을 넘는 만큼 새까만 채로 버틴다
	_spring = Vector2(0.72, 1.16)
	_spring_speed = Vector2.ZERO
	_cut_clock = 0.0
	_cut_line = strike.aim.angle() + randf_range(0.22, 0.5) * (1.0 if randf() < 0.5 else -1.0)
	if absf(strike.aim.x) > 0.2:
		_facing = 1.0 if strike.aim.x > 0.0 else -1.0      # 맞은 쪽을 본 채 뒤로 밀린다
	if _health <= 0.0:
		velocity = strike.aim * KNOCKBACK / sqrt(data.weight)
		_enter(State.FADE)
	elif data.weight < HEAVY:
		velocity = strike.aim * KNOCKBACK / data.weight
		_enter(State.REEL)
	else:
		velocity *= 0.55
	return true


func dead() -> bool:
	return state == State.FADE


func _enter(new_state: State) -> void:
	state = new_state
	_clock = 0.0
	queue_redraw()
	_picture.texture = data.reel if state in [State.REEL, State.FADE] else data.drift


func _show_body(delta: float) -> void:
	_spring_speed += ((Vector2.ONE - _spring) * 520.0 - _spring_speed * 24.0) * delta
	_spring += _spring_speed * delta
	_flash = maxf(_flash - delta * 15.0, 0.0)
	_show_cut(delta)
	_beat += delta * (4.6 if state != State.REEL else 11.0) * _pace
	_turn = move_toward(_turn, _facing, delta * 9.0)
	var gone := 0.0
	var lean := velocity.x / 148.0 * 0.07 * _facing + 0.035 * sin(_beat * 0.9 + 0.8)
	match state:
		State.RISE:
			gone = 1.0 - _clock / RISE_SECONDS
		State.REEL:
			lean = 0.26 * (1.0 - _clock / REEL_SECONDS)
		State.FADE:
			gone = ease(clampf((_clock - 0.14) / (FADE_SECONDS - 0.14), 0.0, 1.0), 1.3)
			lean = 0.22
		State.LEAVE:
			gone = ease(clampf((_clock - _wait) / LEAVE_SECONDS, 0.0, 1.0), 1.6)
	_picture.position.y = -HOVER - 2.5 * sin(_beat)
	_picture.rotation = lean * signf(_turn)
	var side := signf(_turn) * maxf(absf(_turn), 0.12)
	_picture.scale = Vector2(side, 1.0) * _spring * data.picture_scale
	_look.set_shader_parameter(&"beat", _beat)
	_look.set_shader_parameter(&"flash", minf(_flash, 1.0))
	var apart := 0.0 if state != State.FADE else SLIDE * ease(minf(_clock / SPLIT_SECONDS, 1.0), 0.35)
	var line := Vector2.from_angle(_cut_line)
	_look.set_shader_parameter(&"slide", apart)
	_look.set_shader_parameter(&"line", Vector2(line.x * signf(_turn), line.y))
	_look.set_shader_parameter(&"gone", clampf(gone, 0.0, 1.0))
	if state in [State.RISE, State.FADE, State.LEAVE]:
		queue_redraw()


## 몸을 가로지르는 칼자국. 순식간에 그어지고 실처럼 가늘어진다.
func _show_cut(delta: float) -> void:
	_cut.visible = _cut_clock < CUT_SECONDS
	if not _cut.visible:
		return
	var t := _cut_clock / CUT_SECONDS
	var size := 0.85 if state == State.FADE else 0.62
	_cut.rotation = _cut_line
	_cut.scale = Vector2(lerpf(0.75, 1.15, ease(t, 0.3)), 1.0 - t * t) * size * _size * 0.6
	_cut_clock += delta


func _draw() -> void:
	var there := 1.0
	if state == State.RISE:
		there = _clock / RISE_SECONDS
	elif state == State.FADE:
		there = 1.0 - _clock / FADE_SECONDS
	elif state == State.LEAVE:
		there = 1.0 - (_clock - _wait) / LEAVE_SECONDS
	draw_texture_rect(SHADOW, Rect2(-36.0 * _size, -10.0 * _size, 72.0 * _size, 22.0 * _size), false, Color(1, 1, 1, clampf(there, 0.0, 1.0) * 0.6))
