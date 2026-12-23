class_name SajaHabit
extends GhostHabit
## 저승사자가 하는 짓. 두루마리를 펼쳐 이름을 세 번 부르면 발밑에서 먹 손이 솟고, 먹 속으로 사라졌다가 다른 자리에서 솟고, 오랏줄을 던진다.
## 모두 붉은 자국으로 먼저 알린다.

enum Trick { NONE, CALL, MELT, ROPE }

## 숨을 고르는 시간
@export var rest := 0.5
## 이만큼(초) 다가가도 주인공이 멀면 먹 속으로 스며 곁에서 솟는다.
@export var patience := 2.5
@export_group("이름 부르기")
@export var call_count := 3
@export var call_gap := 1.0
@export var call_warn := 1.0
@export var call_radius := 80.0
@export_group("먹 속으로 사라지기")
@export var melt_seconds := 0.45
@export var melt_warn := 0.9
@export var melt_radius := 85.0
## 솟는 자리는 주인공에게서 이만큼(가장 가까이, 가장 멀리) 떨어진다.
@export var melt_away := Vector2(180, 250)
## 솟은 뒤 닿아도 아프지 않은 시간
@export var melt_mercy := 0.5
@export_group("오랏줄")
@export var rope_road := Vector2(520, 60)
@export var rope_reach := 470.0

## 던지는 그림에서 줄을 쥔 손(그림 픽셀)
const HAND := Vector2(73, 176)
## 멈춰 서서 하는 짓은 화면 끝에서 이만큼 안쪽에서만 한다(왼쪽과 오른쪽, 위, 아래. 아래에는 체력 막대가 있다).
const INSIDE := Vector3(190, 70, 125)
## 이름을 부르는 동안 주인공이 달아나면, 화면 안에 남도록 이 빠르기까지 스르르 따라온다.
const GLIDE := 320.0
## 따라오더라도 주인공에게 이보다 가까이 가지는 않는다.
const APART := 170.0


func arrive(ghost: Ghost) -> void:
	ghost.kit = SajaKit.new(ghost)
	ghost.pack.omens.add_child(ghost.kit)


## 온몸이 화면에 들어온 뒤에 한다. 오래 놓쳤을 때만 멀리서도 한다.
func fits(ghost: Ghost, goal: Vector2) -> bool:
	return _near(ghost, goal) or ghost.since > patience


func _near(ghost: Ghost, goal: Vector2) -> bool:
	return super.fits(ghost, goal) and _room(ghost).has_point(ghost.global_position)


## 온몸이 화면 안쪽에 들어오는 자리
func _room(ghost: Ghost) -> Rect2:
	return ghost.pack.camera.seen().grow_individual(-INSIDE.x, -INSIDE.y - ghost.data.foot.y * ghost.data.picture_scale, -INSIDE.x, -INSIDE.z)


func begin(ghost: Ghost, goal: Vector2) -> void:
	var gap := goal - ghost.global_position
	ghost.act_way = gap.normalized()
	ghost.look(gap.x)
	ghost.act_trick = _choose(ghost, gap.length()) if _near(ghost, goal) else Trick.MELT
	match ghost.act_trick:
		Trick.CALL:
			ghost.play(&"call", 0.0)
			ghost.look(-1.0)      # 두루마리의 글씨가 뒤집히지 않게
			_kit(ghost).opened = true
			ghost.harmless = true      # 읽으며 옮겨 가는 몸에 스쳐도 아프지 않다. 붉은 자국만 피하면 된다
			_call(ghost, goal)
		Trick.MELT:
			ghost.play(&"raise", 0.0)
			_kit(ghost).ink.spill(ghost.global_position, 170.0, melt_seconds + 0.3)
		Trick.ROPE:
			ghost.play(&"throw", 0.0)
			ghost.pack.omens.hazards.path(ghost, ghost.global_position, ghost.act_way, rope_road.x, rope_road.y, windup, 0.0, _throw.bind(ghost))


## 같은 짓을 잇달아 하지 않는다. 오랏줄은 닿을 거리에서만
func _choose(ghost: Ghost, far: float) -> Trick:
	if not _kit(ghost).opened:      # 나타나면 먼저 두루마리부터 펼친다
		return Trick.CALL
	var choices: Array[Trick] = [Trick.CALL, Trick.MELT]
	if far < rope_reach:
		choices.append(Trick.ROPE)
	choices.assign(choices.filter(func(trick: Trick) -> bool: return trick != ghost.act_trick))
	return choices.pick_random()


func act(ghost: Ghost, goal: Vector2, delta: float) -> bool:
	var t := ghost.act_clock
	ghost.velocity = _follow(ghost, goal, delta) if ghost.act_trick == Trick.CALL else Vector2.ZERO
	match ghost.act_trick:
		Trick.CALL:
			return _read(ghost, goal, t)
		Trick.MELT:
			return _melt(ghost, goal, t)
	ghost.act_lean = lerpf(0.10, 0.02, minf(t / windup, 1.0)) if t < windup else -0.08
	ghost.act_shake = 1.2 * t / windup if t < windup else 0.0
	return t > windup + SajaRope.SECONDS + rest * 0.4


## 화면 안쪽을 벗어났으면 그리로 스르르 옮겨 가는 빠르기
func _follow(ghost: Ghost, goal: Vector2, delta: float) -> Vector2:
	var room := _room(ghost)
	var to := ghost.global_position.clamp(room.position, room.end)
	var want := (to - ghost.global_position) * 4.0
	if ghost.global_position.distance_to(goal) < APART:
		want = Vector2.ZERO
	return ghost.velocity.lerp(want.limit_length(GLIDE), 1.0 - exp(-8.0 * delta))


## 이름을 하나 부른다. 지금 주인공이 선 자리에서 손이 솟는다.
func _call(ghost: Ghost, goal: Vector2) -> void:
	ghost.act_step += 1
	ghost.squash(Vector2(1.04, 0.97))
	ghost.pack.omens.hazards.circle(ghost, goal, call_radius, call_warn, 0.0, _grab.bind(ghost))


func _read(ghost: Ghost, goal: Vector2, t: float) -> bool:
	ghost.act_lean = 0.03 * sin(t * 3.0)
	if ghost.act_step < call_count and t >= ghost.act_step * call_gap:
		_call(ghost, goal)
	if t <= (call_count - 1) * call_gap + call_warn + rest:
		return false
	ghost.harmless = false
	return true


func _grab(at: Vector2, ghost: Ghost) -> void:
	_kit(ghost).ink.grab(at)
	ghost.pack.player.ink.spray(at + Vector2(0, -20), Vector2.UP, 0.8)
	ghost.pack.quaked.emit(0.32)


## 먹으로 풀려 사라지고, 붉은 동그라미가 뜬 자리에서 솟는다.
func _melt(ghost: Ghost, goal: Vector2, t: float) -> bool:
	var up := t - melt_seconds - melt_warn
	if t < melt_seconds:
		ghost.act_fade = minf(t / melt_seconds, 0.99)
	elif up < 0.0:
		ghost.act_fade = 1.0
		if ghost.act_step == 0:
			ghost.act_step = 1
			ghost.act_spot = _elsewhere(ghost, goal)
			ghost.pack.omens.hazards.circle(ghost, ghost.act_spot, melt_radius, melt_warn, 0.0, _rise.bind(ghost))
	elif ghost.act_step == 2:
		ghost.act_fade = 1.0 - ease(minf(up / 0.22, 1.0), 0.6) if up < 0.22 else 0.0
		ghost.act_fade = minf(ghost.act_fade, 0.99)
		if up > melt_mercy:
			ghost.act_step = 3
			ghost.harmless = false
	return ghost.act_step == 3 and up > melt_mercy + 0.1


func _rise(at: Vector2, ghost: Ghost) -> void:
	ghost.act_step = 2
	ghost.harmless = true
	ghost.global_position = at
	ghost.look(ghost.pack.player.global_position.x - at.x)
	ghost.squash(Vector2(0.82, 1.22))
	_kit(ghost).ink.spill(at, 190.0, 0.5)
	for i in 5:
		ghost.pack.player.ink.spray(at + Vector2(0, -24), Vector2.UP.rotated((i - 2) * 0.5), 0.7)
	ghost.pack.quaked.emit(0.42)


## 솟아날 자리. 주인공에게서 떨어져 있고, 맵 안이고, 화면 안이다.
func _elsewhere(ghost: Ghost, goal: Vector2) -> Vector2:
	var ground := ghost.pack.arena.ground()
	var room := ground.intersection(_room(ghost))
	var best := ghost.global_position
	for i in 32:
		var at := goal + Vector2.from_angle(randf() * TAU) * randf_range(melt_away.x, melt_away.y)
		if room.has_point(at) and at.distance_to(ghost.global_position) > 120.0:
			return at
		if ground.has_point(at):
			best = at
	return best


func _throw(_middle: Vector2, ghost: Ghost) -> void:
	ghost.squash(Vector2(1.10, 0.94))
	var out := (HAND - ghost.data.foot) * ghost.data.picture_scale
	var hand := ghost.global_position + Vector2(out.x * ghost.body.facing, out.y - GhostBody.HOVER)
	_kit(ghost).rope.throw(hand, ghost.global_position, ghost.act_way, rope_road.x)
	ghost.pack.quaked.emit(0.32)


func _kit(ghost: Ghost) -> SajaKit:
	return ghost.kit as SajaKit
