class_name BossHabit
extends GhostHabit
## 두억시니가 하는 짓. 가까우면 내려치거나 휩쓸고, 멀면 돌진하거나 땅을 가르거나 뛰어올라 찍는다. 반쯤 깎이면 한 번 포효해 잡귀를 부른다.

enum Trick { NONE, SLAM, SWEEP, CHARGE, FISSURE, LEAP, ROAR }

const NEAR: Array[Trick] = [Trick.SLAM, Trick.SWEEP]
const FAR: Array[Trick] = [Trick.CHARGE, Trick.FISSURE, Trick.LEAP]
## 할퀸 자국 그림의 가로에 대한 세로
const CLAW_TALL := 0.94

@export var near_from := 235.0
@export var rest := 0.75
@export_group("내려치기")
@export var slam_radius := 125.0
@export var slam_reach := 150.0
@export_group("휩쓸기")
@export var sweep_radius := 135.0
@export var sweep_ahead := 95.0
@export_group("돌진")
@export var dash_speed := 620.0
@export var dash_seconds := 0.62
@export var dash_brake := 14.0
@export_group("땅 가르기")
@export var fissure_size := Vector2(480, 70)
@export var fissure_spread := 0.44
@export_group("뛰어 찍기")
@export var leap_radius := 150.0
@export var leap_reach := 430.0
@export var leap_high := 190.0
@export var leap_seconds := 0.6
@export_group("포효")
@export var roar_seconds := 1.3
@export var servants: GhostData
@export var servant_count := 18


func begin(ghost: Ghost, goal: Vector2) -> void:
	var here := ghost.global_position
	var gap := goal - here
	var omens := ghost.pack.omens
	ghost.act_way = gap.normalized()
	ghost.look(gap.x)
	ghost.act_trick = _choose(ghost, gap.length())
	match ghost.act_trick:
		Trick.SLAM:
			ghost.act_spot = here + gap.limit_length(slam_reach)
			omens.circle(ghost, ghost.act_spot, slam_radius, windup)
		Trick.SWEEP:
			ghost.act_spot = here + ghost.act_way * sweep_ahead
			omens.circle(ghost, ghost.act_spot, sweep_radius, windup)
		Trick.CHARGE:
			var mark := dash_mark(ghost, dash_speed, dash_seconds, dash_brake)
			omens.path(ghost, here, ghost.act_way, mark.x, mark.y, windup)
		Trick.FISSURE:
			for way in _fissures(ghost):
				omens.path(ghost, here, way, fissure_size.x, fissure_size.y, windup)
		Trick.LEAP:
			ghost.act_spot = here + gap.limit_length(leap_reach)
			omens.circle(ghost, ghost.act_spot, leap_radius, windup + leap_seconds)


## 같은 짓을 잇달아 하지 않는다.
func _choose(ghost: Ghost, far: float) -> Trick:
	if ghost.vigor() < 0.5 and not ghost.angry:
		ghost.angry = true
		return Trick.ROAR
	var choices := (NEAR if far < near_from else FAR).filter(func(trick: Trick) -> bool: return trick != ghost.act_trick)
	return choices.pick_random()


func act(ghost: Ghost, goal: Vector2, delta: float) -> bool:
	var t := ghost.act_clock
	if ghost.act_trick != Trick.CHARGE and ghost.act_trick != Trick.LEAP:
		ghost.velocity = Vector2.ZERO
	match ghost.act_trick:
		Trick.ROAR:
			return _roar(ghost, t)
		Trick.CHARGE:
			return _charge(ghost, t, delta)
		Trick.LEAP:
			return _leap(ghost, goal, t)
	var pose: StringName = {Trick.SLAM: &"slam", Trick.SWEEP: &"sweep", Trick.FISSURE: &"stomp"}[ghost.act_trick]
	if t < windup:
		ghost.play(pose + "_ready", t / windup * 1.6)
		ghost.act_shake = 2.0 * t / windup
		return false
	ghost.play(pose, (t - windup) / 0.12)
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_shake = 0.0
		match ghost.act_trick:
			Trick.SLAM:
				_land(ghost, goal, slam_radius)
			Trick.SWEEP:
				_swipe(ghost, goal)
			Trick.FISSURE:
				_split(ghost, goal)
	if t > windup + rest * 0.6:
		ghost.play(&"rise", 0.0)
	return t > windup + rest


## 두 주먹이 바닥에 닿았다.
func _land(ghost: Ghost, goal: Vector2, radius: float) -> void:
	var omens := ghost.pack.omens
	var flat := Vector2(radius, radius * Omens.FLOOR) * 2.0
	ghost.squash(Vector2(1.10, 0.88))
	omens.clear(ghost)
	omens.ground.burst(SkillInk.Kind.CRACK, ghost.act_spot, flat * 1.25, 0.0, 0.95)
	omens.air.burst(SkillInk.Kind.DUST, ghost.act_spot + Vector2(0, -24), Vector2(radius * 2.2, radius * 1.1), 0.0, 0.55)
	ghost.pack.player.ink.thud(ghost.act_spot, flat * 0.35)
	ghost.pack.quaked.emit(1.0)
	_hit(ghost, Omens.within(goal, ghost.act_spot, radius))


func _swipe(ghost: Ghost, goal: Vector2) -> void:
	var omens := ghost.pack.omens
	omens.clear(ghost)
	# 할퀸 그림은 왼쪽을 볼 때의 것이라, 오른쪽을 보면 뒤집는다.
	var side := -1.0 if ghost.act_way.x > 0.0 else 1.0
	var turn := Vector2(absf(ghost.act_way.x), -ghost.act_way.y * side).angle()
	omens.air.burst(SkillInk.Kind.CLAW, ghost.act_spot + Vector2(0, -30), Vector2(side, CLAW_TALL) * sweep_radius * 2.3, turn, 0.45)
	ghost.pack.quaked.emit(0.42)
	_hit(ghost, Omens.within(goal, ghost.act_spot, sweep_radius))


## 발을 굴러 땅을 세 갈래로 가른다.
func _split(ghost: Ghost, goal: Vector2) -> void:
	var omens := ghost.pack.omens
	var here := ghost.global_position
	var caught := false
	ghost.squash(Vector2(1.08, 0.90))
	omens.clear(ghost)
	omens.air.burst(SkillInk.Kind.DUST, here + Vector2(0, -16), Vector2(220, 110), 0.0, 0.5)
	for way in _fissures(ghost):
		omens.ground.burst(SkillInk.Kind.FISSURE, here + way * fissure_size.x * 0.5, Vector2(fissure_size.x, fissure_size.y * 1.9), way.angle(), 0.9)
		var gap := (goal - here).rotated(-way.angle())
		caught = caught or (gap.x > 0.0 and gap.x < fissure_size.x and absf(gap.y) < fissure_size.y * 0.5)
	ghost.pack.quaked.emit(0.9)
	_hit(ghost, caught)


func _fissures(ghost: Ghost) -> Array[Vector2]:
	return [ghost.act_way.rotated(-fissure_spread), ghost.act_way, ghost.act_way.rotated(fissure_spread)]


func _hit(ghost: Ghost, caught: bool) -> void:
	if caught:
		ghost.pack.player.touched(ghost.act_spot if ghost.act_trick != Trick.FISSURE else ghost.global_position)


func _roar(ghost: Ghost, t: float) -> bool:
	var ready := roar_seconds * 0.35
	ghost.act_shake = 1.5 if t < ready else 4.0
	if t < ready:
		ghost.play(&"roar_ready", 0.0)
		return false
	ghost.play(&"roar", (t - ready) / (roar_seconds - ready))      # 팔을 들고 외치다가 앞으로 숙이며 외친다
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.squash(Vector2(1.14, 1.10))
		for i in 3:
			# 바닥에 깔아서 소리 지르는 얼굴을 가리지 않는다.
			ghost.pack.omens.ground.burst(SkillInk.Kind.ROAR, ghost.global_position + Vector2(0, -10), Vector2(620, 620 * Omens.FLOOR) * (0.8 + 0.3 * i), 0.0, 0.7, 0.16 * i)
		ghost.pack.quaked.emit(0.6)
		ghost.pack.call_many(servants, servant_count, 4)
	return t > roar_seconds


func _charge(ghost: Ghost, t: float, delta: float) -> bool:
	if t < windup:
		ghost.velocity = Vector2.ZERO
		ghost.play(&"crouch", 0.0)
		ghost.act_lean = 0.08 * t / windup
		ghost.act_shake = 3.0 * t / windup
	elif t < windup + dash_seconds:
		ghost.play(&"run", fposmod((t - windup) * 5.5, 1.0))
		ghost.act_shake = 0.0
		ghost.act_lean = -0.06
		ghost.velocity = ghost.act_way * dash_speed
		if t > windup + ghost.act_step * 0.12:      # 달리는 동안 먼지가 줄지어 인다
			ghost.pack.omens.ground.burst(SkillInk.Kind.DUST, ghost.global_position + Vector2(0, -12), Vector2(190, 95), 0.0, 0.5)
			if ghost.act_step % 2 == 0:
				ghost.pack.quaked.emit(0.4)
			ghost.act_step += 1
	else:
		ghost.play(&"skid", 0.0)
		ghost.act_lean = 0.0
		ghost.velocity = ghost.velocity.lerp(Vector2.ZERO, 1.0 - exp(-dash_brake * delta))
	return t > windup + dash_seconds + rest


## 웅크렸다가 높이 뛰어올라, 붉은 동그라미 위로 떨어진다.
func _leap(ghost: Ghost, goal: Vector2, t: float) -> bool:
	var up := (t - windup) / leap_seconds
	if up < 0.0:
		ghost.velocity = Vector2.ZERO
		ghost.play(&"crouch", 0.0)
		ghost.act_shake = 2.5 * t / windup
	elif up < 1.0:
		if ghost.act_step == 0:
			ghost.act_step = 1
			ghost.act_shake = 0.0
			ghost.velocity = (ghost.act_spot - ghost.global_position) / leap_seconds
			ghost.pack.omens.ground.burst(SkillInk.Kind.DUST, ghost.global_position + Vector2(0, -16), Vector2(240, 120), 0.0, 0.5)
			ghost.pack.quaked.emit(0.4)
		ghost.play(&"leap", up)
		ghost.act_lift = leap_high * 4.0 * up * (1.0 - up)
	else:
		ghost.velocity = Vector2.ZERO
		ghost.act_lift = 0.0
		ghost.play(&"slam", 1.0 if up < 1.0 + rest * 0.8 else 0.0)
		if ghost.act_step == 1:
			ghost.act_step = 2
			_land(ghost, goal, leap_radius)
	return t > windup + leap_seconds + rest
