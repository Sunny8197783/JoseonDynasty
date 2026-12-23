class_name FoxHabit
extends GhostHabit
## 구미호가 하는 짓. 여우구슬 다섯을 부챗살로 뱉고, 아홉 꼬리로 둘레를 휩쓸고, 꼬리를 하나씩 내리꽂는다. 모두 붉은 자국으로 먼저 알린다.

enum Trick { NONE, BEADS, WHIRL, STABS }

## 숨을 고르는 시간
@export var rest := 0.5
@export_group("여우구슬")
@export var bead_count := 5
## 구슬 사이의 각도(라디안), 길의 길이와 폭
@export var bead_spread := 0.384
@export var bead_road := Vector2(640, 40)
@export var bead_speed := 235.0
@export_group("꼬리 후려치기")
@export var whirl_warn := 1.1
@export var whirl_radius := 190.0
@export var whirl_reach := 270.0
@export_group("아홉 꼬리 내리꽂기")
@export var stab_warn := 0.9
@export var stab_gap := 0.15
@export var stab_spread := 0.235
@export var stab_road := Vector2(470, 30)

## 웅크린 그림에서 입이 있는 점과 꼬리가 나는 점(그림 픽셀)
const MOUTH := Vector2(134, 304)
const RUMP := Vector2(411, 260)
## 붉은 줄이 시작되는 곳. 여우의 몸에서 조금 떨어진다.
const STAB_FROM := 26.0


func arrive(ghost: Ghost) -> void:
	ghost.kit = FoxKit.new(ghost)
	ghost.pack.omens.add_child(ghost.kit)


## 온몸이 화면에 들어온 뒤에만 한다.
func fits(ghost: Ghost, goal: Vector2) -> bool:
	return super(ghost, goal) and shown(ghost)


func begin(ghost: Ghost, goal: Vector2) -> void:
	var here := ghost.global_position
	var gap := goal - here
	var omens := ghost.pack.omens
	ghost.act_way = gap.normalized()
	ghost.look(gap.x)
	ghost.act_trick = _choose(ghost, gap.length())
	match ghost.act_trick:
		Trick.BEADS:
			ghost.play(&"crouch", 0.0)
			ghost.act_spot = _under_mouth(ghost)
			ghost.act_way = ghost.act_spot.direction_to(goal)
			for way in _roads(ghost):
				omens.path(ghost, ghost.act_spot, way, bead_road.x, bead_road.y, windup)
		Trick.WHIRL:
			ghost.play(&"crouch", 0.0)
			omens.hazards.circle(ghost, here, whirl_radius, whirl_warn, 0.0, _whirl.bind(ghost))
		Trick.STABS:
			ghost.play(&"howl", 0.0)
			var side := 1.0 if randf() < 0.5 else -1.0      # 어느 쪽 끝에서 시작할지
			for i in FoxTails.COUNT:
				var way := ghost.act_way.rotated((i - (FoxTails.COUNT - 1) * 0.5) * stab_spread * side)
				omens.hazards.path(ghost, here + way * STAB_FROM, way, stab_road.x, stab_road.y, stab_warn, i * stab_gap, _stab.bind(ghost, way, i))


## 같은 짓을 잇달아 하지 않는다. 꼬리 후려치기는 닿을 만큼 가까울 때만
func _choose(ghost: Ghost, far: float) -> Trick:
	var choices: Array[Trick] = [Trick.BEADS, Trick.STABS]
	if far < whirl_reach:
		choices.append(Trick.WHIRL)
		choices.append(Trick.WHIRL)
	choices.assign(choices.filter(func(trick: Trick) -> bool: return trick != ghost.act_trick))
	return choices.pick_random()


func act(ghost: Ghost, _goal: Vector2, _delta: float) -> bool:
	var t := ghost.act_clock
	ghost.velocity = Vector2.ZERO
	match ghost.act_trick:
		Trick.BEADS:
			return _spit(ghost, t)
		Trick.WHIRL:
			return _sweep(ghost, t)
	return _pierce(ghost, t)


## 웅크려 입에 구슬을 물었다가, 붉은 길을 따라 다섯을 한꺼번에 뱉는다.
func _spit(ghost: Ghost, t: float) -> bool:
	var kit := ghost.kit as FoxKit
	kit.tails.flare = clampf(1.0 - (t - windup) / 0.3, 0.0, minf(t / windup, 1.0))
	if t < windup:
		ghost.act_shake = 1.6 * t / windup
		kit.beads.brew(_mouth(ghost), t / windup)
	elif ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_shake = 0.0
		ghost.act_lean = -0.10
		ghost.squash(Vector2(1.12, 0.90))
		kit.beads.wide = bead_road.y
		kit.beads.fire(ghost.act_spot, _roads(ghost), bead_road.x, bead_speed, ghost.global_position.y - _mouth(ghost).y)
	return t > windup + rest


## 꼬리를 꼿꼿이 세우고 떨다가 휙 돈다.
func _sweep(ghost: Ghost, t: float) -> bool:
	var kit := ghost.kit as FoxKit
	kit.tails.flare = minf(t / 0.5, 1.0) if t < whirl_warn else 0.0
	ghost.act_shake = 2.4 * t / whirl_warn if t < whirl_warn else 0.0
	var spin := clampf((t - whirl_warn) / FoxLash.WHIRL_SECONDS, 0.0, 1.0)
	ghost.act_lift = 26.0 * sin(spin * PI)
	return t > whirl_warn + FoxLash.WHIRL_SECONDS + rest


func _whirl(at: Vector2, ghost: Ghost) -> void:
	var kit := ghost.kit as FoxKit
	for i in FoxTails.COUNT:
		kit.send(i)
	kit.lash.whirl(at, _spot(ghost, RUMP), ghost.act_way.rotated(-0.6), whirl_radius)
	ghost.squash(Vector2(1.16, 0.90))
	ghost.pack.quaked.emit(0.42)


## 울부짖는 동안 붉은 줄이 차례로 그어지고, 그은 차례대로 꼬리가 내리꽂힌다.
func _pierce(ghost: Ghost, t: float) -> bool:
	var kit := ghost.kit as FoxKit
	kit.tails.flare = 0.7 if t < stab_warn else 0.35
	ghost.play(&"howl" if t < stab_warn else &"crouch", 0.0)
	var done := stab_warn + stab_gap * (FoxTails.COUNT - 1) + FoxLash.STAB_SECONDS
	if t > done:
		kit.tails.flare = 0.0
	return t > done + rest * 0.6


func _stab(_middle: Vector2, ghost: Ghost, way: Vector2, i: int) -> void:
	var kit := ghost.kit as FoxKit
	var from := ghost.global_position
	kit.send(i)
	kit.lash.stab(from, _spot(ghost, RUMP), way, stab_road.x + STAB_FROM)
	ghost.squash(Vector2(1.05, 0.95))
	ghost.pack.player.ink.spray(from + way * (stab_road.x + STAB_FROM - 20.0), way, 0.7)
	if i % 3 == 0:
		ghost.pack.quaked.emit(0.32)


func _roads(ghost: Ghost) -> Array[Vector2]:
	var ways: Array[Vector2] = []
	for i in bead_count:
		ways.append(ghost.act_way.rotated((i - (bead_count - 1) * 0.5) * bead_spread))
	return ways


func _mouth(ghost: Ghost) -> Vector2:
	return ghost.global_position + _spot(ghost, MOUTH)


## 그림 속의 점이 발에서 얼마나 떨어져 있는가
func _spot(ghost: Ghost, point: Vector2) -> Vector2:
	var out := (point - ghost.data.foot) * ghost.data.picture_scale
	return Vector2(out.x * ghost.body.facing, out.y)


func _under_mouth(ghost: Ghost) -> Vector2:
	return Vector2(_mouth(ghost).x, ghost.global_position.y)
