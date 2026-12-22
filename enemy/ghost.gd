class_name Ghost
extends Node2D
## 귀신 하나. 주인공을 향해 바닥 위를 스르르 떠온다. 새벽이 오면 스러진다. 풀(GhostPack)이 만들고 되돌려 받는다.

enum State { RISE, DRIFT, ACT, REEL, FADE, LEAVE }

const SHADOW := preload("res://player/shadow.png")
const SHADER := preload("res://enemy/ghost.gdshader")
const RISE_SECONDS := 0.45
const REEL_SECONDS := 0.24
const FADE_SECONDS := 0.66
const LEAVE_SECONDS := 0.9
## 이보다 무거우면 맞아도 멈칫하지 않는다.
const HEAVY := 3.0
## 그림자와 칼자국, 가슴 높이를 정할 때 기준이 된 그림 크기
const USUAL_SCALE := 0.37
const USUAL_FOOT := 336.0
## 두 동강 난 몸이 미끄러지는 시간과 거리
const SPLIT_SECONDS := 0.20
const SLIDE := 0.085
const KNOCKBACK := 400.0
## 이보다 높이 뛰어오르면 아래를 지나가도 닿지 않는다.
const OVERHEAD := 40.0
## 바닥에서 떠 있는 높이와 맞는 곳(가슴) 높이
const HOVER := 7.0
const CHEST := Vector2(0, -36)

var data: GhostData
var pack: GhostPack
var velocity := Vector2.ZERO
var state := State.RISE

## 하던 짓(GhostHabit)이 쓰는 값: 흐른 시간, 방향, 노린 자리, 몇째 동작인지, 무슨 짓인지, 몸 기울기와 떨림
var act_clock := 0.0
var act_way := Vector2.LEFT
var act_spot := Vector2.ZERO
var act_step := 0
var act_trick := 0
var act_lean := 0.0
var act_shake := 0.0
var act_lift := 0.0
## 반쯤 깎여 성났는가(보스)
var angry := false

var _health := 0.0
var _full := 1.0
var _until_act := 0.0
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
var _walk := GhostWalk.new()
var _picture := Sprite2D.new()
var _cut := GhostCut.new()
var _look := ShaderMaterial.new()


func _init(blot: Texture2D) -> void:
	_look.shader = SHADER
	_look.set_shader_parameter(&"blot", blot)
	_picture.material = _look
	_picture.centered = false
	add_child(_picture)
	add_child(_cut)


func on_spawn(new_data: GhostData, at: Vector2, toughness := 1.0, haste := 1.0) -> void:
	data = new_data
	_health = data.health * toughness
	_full = _health
	angry = false
	_until_act = data.habit.every * randf_range(0.2, 0.7) if data.habit else INF
	_picture.offset = -data.foot
	_look.set_shader_parameter(&"sway", 1.0 if data.floats else 0.0)
	_speed = data.speed * haste
	_size = data.picture_scale / USUAL_SCALE * data.foot.y / USUAL_FOOT
	_cut.position = CHEST * _size
	velocity = Vector2.ZERO
	_hit_by.clear()
	_spring = Vector2.ONE
	_flash = 0.0
	modulate.a = 1.0
	_cut.close()
	_walk.start()
	act_trick = 0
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
	return state in [State.DRIFT, State.ACT] and act_lift < OVERHEAD


## 남은 체력(0~1)
func vigor() -> float:
	return clampf(_health / _full, 0.0, 1.0)


## 동작 그림을 t(0~1)에 맞춰 넘긴다. 그 동작의 그림이 없으면 그대로 둔다.
func play(name_of: StringName, t: float) -> void:
	var frames: Array = data.acts.get(name_of, [])
	if not frames.is_empty():
		_picture.texture = frames[clampi(int(t * frames.size()), 0, frames.size() - 1)]


## x가 가리키는 쪽을 본다.
func look(x: float) -> void:
	if absf(x) > 0.05:
		_facing = 1.0 if x < 0.0 else -1.0


func squash(shape: Vector2) -> void:
	_spring = shape
	_spring_speed = Vector2.ZERO


## 주인공이 맞으며 터져 나온 기운에 밀려난다.
func shove(push: Vector2) -> void:
	if not dangerous() or data.boss:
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
			elif state == State.DRIFT and data.habit:
				_until_act -= delta
				if _until_act <= 0.0 and not pack.player.fallen() and data.habit.fits(self, goal):
					_enter(State.ACT)
					data.habit.begin(self, goal)
		State.ACT:
			act_clock += delta
			if data.habit.act(self, goal, delta):
				_until_act = data.habit.every * randf_range(0.85, 1.15) * (data.habit.fury if angry else 1.0)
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
	if not can_be_hit() or (_hit_by.has(strike) and not strike.fresh(_hit_by[strike])):
		return false
	_hit_by[strike] = strike.volley
	_health -= strike.damage
	_flash = 1.6 if not data.boss else 0.45      # 1을 넘는 만큼 새까만 채로 버틴다
	squash(Vector2(0.72, 1.16) if not data.boss else Vector2(0.96, 1.02))
	var way := strike.way_at(chest())
	_cut.open(way.angle() + randf_range(0.22, 0.5) * (1.0 if randf() < 0.5 else -1.0))
	if absf(way.x) > 0.2 and not data.boss:
		_facing = 1.0 if way.x > 0.0 else -1.0      # 맞은 쪽을 본 채 뒤로 밀린다
	if _health <= 0.0:
		velocity = way * KNOCKBACK * strike.force / sqrt(data.weight)
		_enter(State.FADE)
	elif data.weight < HEAVY:
		velocity = way * KNOCKBACK * strike.force / data.weight
		_enter(State.REEL)
	else:
		velocity *= 0.55
	return true


func dead() -> bool:
	return state == State.FADE


func _enter(new_state: State) -> void:
	if state == State.ACT:      # 하던 짓이 끝났거나 끊겼다
		pack.omens.clear(self)
		pack.tears.spill(self)
		_until_act = maxf(_until_act, 0.9)
	act_clock = 0.0
	act_step = 0
	act_lean = 0.0
	act_shake = 0.0
	act_lift = 0.0
	state = new_state
	_clock = 0.0
	queue_redraw()
	_picture.texture = data.reel if state in [State.REEL, State.FADE] else data.drift


func _show_body(delta: float) -> void:
	_spring_speed += ((Vector2.ONE - _spring) * 520.0 - _spring_speed * 24.0) * delta
	_spring += _spring_speed * delta
	_flash = maxf(_flash - delta * 15.0, 0.0)
	_cut.thin_out((0.85 if state == State.FADE else 0.62) * _size, delta)
	if state in [State.RISE, State.DRIFT]:
		_step(delta)
	_beat += delta * (4.6 if state != State.REEL else 11.0) * _pace
	_turn = move_toward(_turn, _facing, delta * 9.0)
	var gone := 0.0
	var lean := velocity.x / 148.0 * 0.07 * _facing + 0.035 * sin(_beat * 0.9 + 0.8)
	if not data.floats:
		lean = 0.045 * sin(_beat)
	match state:
		State.ACT:
			lean = act_lean
		State.RISE:
			gone = 1.0 - _clock / RISE_SECONDS
		State.REEL:
			lean = 0.26 * (1.0 - _clock / REEL_SECONDS)
		State.FADE:
			gone = ease(clampf((_clock - 0.14) / (FADE_SECONDS - 0.14), 0.0, 1.0), 1.3)
			lean = 0.22
		State.LEAVE:
			gone = ease(clampf((_clock - _wait) / LEAVE_SECONDS, 0.0, 1.0), 1.6)
	_picture.position.y = -HOVER - 2.5 * sin(_beat) if data.floats else -5.0 * absf(sin(_beat)) * minf(velocity.length() / 60.0, 1.0)
	_picture.position.y -= act_lift
	_picture.position.x = randf_range(-act_shake, act_shake)
	_picture.rotation = lean * signf(_turn)
	var side := signf(_turn) * maxf(absf(_turn), 0.12)
	_picture.scale = Vector2(side, 1.0) * _spring * data.picture_scale
	_look.set_shader_parameter(&"beat", _beat)
	_look.set_shader_parameter(&"flash", minf(_flash, 1.0))
	var apart := 0.0 if state != State.FADE else SLIDE * ease(minf(_clock / SPLIT_SECONDS, 1.0), 0.35)
	var line := Vector2.from_angle(_cut.line)
	_look.set_shader_parameter(&"slide", apart)
	_look.set_shader_parameter(&"line", Vector2(line.x * signf(_turn), line.y))
	_look.set_shader_parameter(&"gone", clampf(gone, 0.0, 1.0))
	if state in [State.RISE, State.FADE, State.LEAVE]:
		queue_redraw()


## 걷는다. 보스는 발을 디딜 때마다 바닥이 울리고 먼지가 인다.
func _step(delta: float) -> void:
	var moved := velocity.length() * delta
	_picture.texture = _walk.picture(data, moved, delta)
	if data.boss and _walk.landed(data, moved):
		pack.quaked.emit(0.16)
		pack.omens.ground.burst(SkillInk.Kind.DUST, global_position + Vector2(-24.0 * _facing, -8.0), Vector2(120, 60), 0.0, 0.4)


func _draw() -> void:
	var there := 1.0
	if state == State.RISE:
		there = _clock / RISE_SECONDS
	elif state == State.FADE:
		there = 1.0 - _clock / FADE_SECONDS
	elif state == State.LEAVE:
		there = 1.0 - (_clock - _wait) / LEAVE_SECONDS
	draw_texture_rect(SHADOW, Rect2(-36.0 * _size, -10.0 * _size, 72.0 * _size, 22.0 * _size), false, Color(1, 1, 1, clampf(there, 0.0, 1.0) * 0.6))
