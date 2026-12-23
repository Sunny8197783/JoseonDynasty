class_name Ghost
extends Node2D
## 귀신 하나. 주인공을 향해 바닥 위를 스르르 떠온다. 새벽이 오면 스러진다. 풀(GhostPack)이 만들고 되돌려 받는다.
## 모습은 GhostBody가 그리고, 붙들리고 느려지는 것은 GhostGrip이 센다.

enum State { RISE, DRIFT, ACT, REEL, FADE, LEAVE }

const RISE_SECONDS := 0.45
const REEL_SECONDS := 0.24
const FADE_SECONDS := 0.66
const LEAVE_SECONDS := 0.9
## 이보다 무거우면 맞아도 멈칫하지 않는다.
const HEAVY := 3.0
const KNOCKBACK := 400.0
## 이보다 높이 뛰어오르면 아래를 지나가도 닿지 않는다.
const OVERHEAD := 40.0
## 보스가 한 번에 그대로 맞아 주는 아픔은 몇 초어치인가, 그 뒤로는 얼마나 덜 아픈가(GhostData.endure)
const BURST := 3.0
const NUMB := 0.12
## 맞는 곳(가슴) 높이
const CHEST := Vector2(0, -36)

var data: GhostData
var pack: GhostPack
var velocity := Vector2.ZERO
var state := State.RISE
## 이 상태가 된 뒤 흐른 시간과, 스러지기 전에 기다리는 시간
var since := 0.0
var wait := 0.0
var grip := GhostGrip.new()
var body: GhostBody

## 하던 짓(GhostHabit)이 쓰는 값: 흐른 시간, 방향, 노린 자리, 몇째 동작인지, 무슨 짓인지, 몸 기울기와 떨림
var act_clock := 0.0
var act_way := Vector2.LEFT
var act_spot := Vector2.ZERO
var act_step := 0
var act_trick := 0
var act_lean := 0.0
var act_shake := 0.0
var act_lift := 0.0
## 먹 속으로 녹아든 정도(0~1). 다 녹으면 맞지도 닿지도 않는다(저승사자).
var act_fade := 0.0
## 보스가 지니고 다니며 싸울 때 쓰는 것(구미호의 꼬리와 구슬, 저승사자의 손과 줄)
var kit: Node2D
## 깎여서 성났는가(보스)
var angry := false
## 보스의 고비. 체력이 이 몫 아래로는 깎이지 않는다.
var least := 0.0
## 켜면 몸이 닿아도 아프지 않다(두억시니는 붉은 자국 안에서만 때린다).
var harmless := false

var _health := 0.0
var _full := 1.0
var _until_act := 0.0
var _speed := 0.0
var _hit_by: Dictionary[Strike, int] = {}
## 요 사이 몰아서 맞은 아픔(보스). 많이 쌓일수록 덜 깎인다.
var _ache := 0.0


func _init(blot: Texture2D) -> void:
	body = GhostBody.new(self, blot)
	add_child(body)


func on_spawn(new_data: GhostData, at: Vector2, toughness := 1.0, haste := 1.0) -> void:
	data = new_data
	_health = data.health * (1.0 if data.boss else toughness)      # 보스의 체력은 표에 적힌 그대로다
	_full = _health
	angry = false
	least = 0.0
	_ache = 0.0
	harmless = false
	kit = null      # 앞서 이 몸을 쓰던 보스의 것은 이미 사라졌다
	_until_act = data.habit.every * randf_range(0.2, 0.7) if data.habit else INF
	_speed = data.speed * (1.0 if data.boss else haste)
	velocity = Vector2.ZERO
	_hit_by.clear()
	grip.start(data.boss)
	body.start()
	modulate.a = 1.0
	act_trick = 0
	global_position = at
	_enter(State.RISE)
	show()
	if data.habit:
		data.habit.arrive(self)


func on_despawn() -> void:
	hide()


func chest() -> Vector2:
	return global_position + CHEST * body.size


func size() -> float:
	return body.size


## 닿으면 아픈가
func dangerous() -> bool:
	return state in [State.DRIFT, State.ACT] and act_lift < OVERHEAD and act_fade < 0.3 and not harmless and not grip.held()


## 남은 체력(0~1)
func vigor() -> float:
	return clampf(_health / _full, 0.0, 1.0)


## 가만히 있어도 체력이 part만큼 스러진다(먼동이 틀 때의 보스). 다 스러졌으면 true
func wither(part: float) -> bool:
	_health = maxf(_health - _full * part, 0.0)
	return _health <= 0.0


func play(name_of: StringName, t: float) -> void:
	body.play(name_of, t)


## x가 가리키는 쪽을 본다.
func look(x: float) -> void:
	if absf(x) > 0.05:
		body.facing = 1.0 if x < 0.0 else -1.0


func squash(shape: Vector2) -> void:
	body.squash(shape)


## 주인공이 맞으며 터져 나온 기운에 밀려난다.
func shove(push: Vector2) -> void:
	if not dangerous() or data.boss:
		return
	velocity = push / sqrt(data.weight)
	_enter(State.REEL)


## after초 뒤 먹으로 스러진다.
func leave(after: float) -> void:
	if state in [State.FADE, State.LEAVE]:
		return
	_enter(State.LEAVE)
	wait = after


func can_be_hit() -> bool:
	return not leaving() and act_fade < 1.0


## 쓰러졌거나 떠나는 중인가
func leaving() -> bool:
	return state in [State.FADE, State.LEAVE]


## goal에서 reach만큼 떨어진 곳까지 떠간다. 그보다 가까우면 물러난다. apart는 옆 귀신과 겹치지 않게 미는 힘이다. 다 사라졌으면 true
func advance(goal: Vector2, reach: float, apart: Vector2, delta: float) -> bool:
	since += delta
	if data.endure > 0.0:
		_ache = maxf(_ache - _full / data.endure * delta, 0.0)
	position += grip.tick(delta)
	if grip.held() and can_be_hit():
		if state != State.DRIFT:
			_enter(State.DRIFT)
		velocity = Vector2.ZERO
		body.show_body(delta)
		return false
	match state:
		State.RISE, State.DRIFT:
			var way := global_position.direction_to(goal) * clampf((global_position.distance_to(goal) - reach) / 10.0, -0.8, 1.0)
			# 스르르 밀려왔다가 멈칫한다.
			var surge := 1.0 + 0.32 * sin(body.beat * 0.9)
			var slow := (0.3 if state == State.RISE else 1.0) * grip.speed()
			velocity = velocity.lerp((way * _speed * body.pace + apart * 230.0) * surge * slow, 1.0 - exp(-7.0 * delta))
			if absf(goal.x - global_position.x) > (50.0 if data.boss else 6.0):      # 큰 몸이 앞에서 자꾸 뒤집히지 않게
				look(goal.x - global_position.x)
			if state == State.RISE and since > RISE_SECONDS:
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
			if since > REEL_SECONDS:
				_enter(State.DRIFT)
		State.FADE, State.LEAVE:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	position += velocity * delta
	body.show_body(delta)
	return (state == State.FADE and since > FADE_SECONDS) or (state == State.LEAVE and since > wait + LEAVE_SECONDS)


## 베였다. 한 번의 공격에는 한 번만 맞는다. 맞았으면 true. times는 급소처럼 더 아프게 맞는 배수, push는 더 멀리 밀리는 배수
func suffer(strike: Strike, times := 1.0, push := 1.0) -> bool:
	if not can_be_hit() or (_hit_by.has(strike) and not strike.fresh(_hit_by[strike])):
		return false
	_hit_by[strike] = strike.volley
	_health = maxf(_health - _bear(strike.damage * times * grip.times()), least * _full)
	squash(Vector2(0.72, 1.16) if not data.boss and strike.staggers else Vector2(0.96, 1.02))
	var way := strike.way_at(chest())
	body.wince(way, 1.6 if not data.boss else 0.45)      # 1을 넘는 만큼 새까만 채로 버틴다
	if absf(way.x) > 0.2 and not data.boss:
		look(-way.x)      # 맞은 쪽을 본 채 뒤로 밀린다
	if _health <= 0.0:
		velocity = way * KNOCKBACK * push * strike.force / sqrt(data.weight)
		_enter(State.FADE)
	elif data.weight < HEAVY and strike.staggers and not grip.held():
		velocity = way * KNOCKBACK * push * strike.force / data.weight
		_enter(State.REEL)
	else:
		velocity *= 0.55
	return true


## 보스는 한꺼번에 녹지 않는다. 몰아서 맞을수록 덜 깎이고, 숨을 돌리면 다시 그대로 맞는다.
func _bear(damage: float) -> float:
	if data.endure > 0.0:
		damage *= clampf(1.0 - _ache * data.endure / (_full * BURST), NUMB, 1.0)
		_ache += damage
	return damage


func dead() -> bool:
	return state == State.FADE


## 하던 짓을 그만두고 바로 이 짓에 들어간다(보스의 고비).
func turn_to(trick: int) -> void:
	pack.omens.hazards.cancel(self)
	_enter(State.ACT)
	act_trick = trick


## 이만큼 아무 짓도 하지 않고 제자리에 서 있는다.
func wait_still(seconds: float) -> void:
	_until_act = seconds
	_speed = 0.0 if seconds == INF else data.speed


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
	act_fade = 0.0
	state = new_state
	since = 0.0
	if state in [State.FADE, State.LEAVE]:
		pack.omens.hazards.cancel(self)
	body.change(state in [State.REEL, State.FADE])
