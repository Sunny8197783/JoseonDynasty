class_name NinjaBody
extends Node2D
## 주인공의 겉모습. 자세 그림을 바꿔 끼우고, 달릴 때는 다리를 직접 움직인다.
## 그림은 모두 왼쪽을 보고, 발이 닿는 곳이 원점이다. 그래서 크기는 어떤 자세에서도 같다.

## 달리다가 발이 땅에 닿은 순간. ahead는 몸보다 앞선 거리(픽셀)다.
signal stepped(near: bool, ahead: float)

const FOOT_IN_PICTURE := Vector2(192, 336)
const PICTURES := {
	&"idle": preload("res://player/idle.png"), &"run": preload("res://player/run.png"), 
	&"ready": preload("res://player/ready.png"),
	&"strike": preload("res://player/strike.png"), &"strike_run": preload("res://player/strike_run.png"),
	&"throw": preload("res://player/throw.png"), &"throw_run": preload("res://player/throw_run.png"),
	&"hurt": preload("res://player/hurt.png"), &"down": preload("res://player/down.png"),
}
## 띠가 묶인 곳(발 기준)
const KNOTS := {
	&"idle": Vector2(16, -126), &"run": Vector2(19, -92), &"ready": Vector2(19, -92), &"strike": Vector2(30, -113), &"strike_run": Vector2(29, -111), &"throw": Vector2(20, -130),
	&"throw_run": Vector2(20, -108), &"hurt": Vector2(24, -122), &"down": Vector2(12, -30),
}
## 검집 입구를 쥔 곳(발 기준)과 검집이 향하는 각도(0 = 등 뒤). 달릴 때와 벼를 때는 그림 속에서 두 손으로 쥐고 있다.
const GRIPS := {
	&"idle": [Vector2(30, -91), 0.62], &"throw": [Vector2(85, -128), 0.3], &"throw_run": [Vector2(80, -123), 0.1],
	&"strike": [Vector2(4, -108), -0.30], &"strike_run": [Vector2(4, -106), -0.30],
	&"hurt": [Vector2(76, -138), 0.5], &"down": [Vector2(-140, -7), -3.14],
}
const SHEATHED := preload("res://player/sheathed.png")
const SCABBARD := preload("res://player/scabbard.png")
const SCABBARD_MOUTH := Vector2(38.0, 12.8)
const SWORD_SWING := 38.0
## 다리를 직접 그리는 자세와, 그림 속 허리에서 다리가 붙는 곳까지 내릴 높이
const LEG_POSES := {&"run": -6.0, &"throw_run": 20.0, &"strike_run": 9.0}
const HIP := Vector2(2, -84)
const BONE := 48.0
const ANKLE := 13.0
const STRIDE := 54.0
const LIFT := 40.0
const STANCE := 0.4
const FAR_LEG := Color(0.62, 0.62, 0.66)

var pose := &"idle"
## 검객이 아니면 그 직업의 그림과 손에 쥔 물건
var _job: Job
## 화면에서 초당 몇 픽셀로 움직이는가
var speed := 0.0

var _cycle := 0.0
var _time := 0.0
var _facing := 1.0      # 1 = 왼쪽(그림 그대로), -1 = 오른쪽
var _turn := 1.0
var _spring := Vector2.ONE
var _spring_speed := Vector2.ZERO
var _tilt := 0.0

@onready var _lean: Node2D = $Lean
@onready var _picture: Sprite2D = $Lean/Picture
@onready var _sword: Sprite2D = $Lean/Sword
@onready var _legs: Array[Array] = [
	[$Lean/FarThigh, $Lean/FarShin, $Lean/FarFoot], [$Lean/NearThigh, $Lean/NearShin, $Lean/NearFoot],
]


func _ready() -> void:
	_picture.offset = -FOOT_IN_PICTURE
	_sword.offset = -SCABBARD_MOUTH
	_sword.rotation = GRIPS[pose][1]


## at_once면 돌아서는 모습 없이 바로 뒤집는다.
func face(right: bool, at_once := false) -> void:
	_facing = -1.0 if right else 1.0
	if at_once:
		_turn = _facing


func faces_right() -> bool:
	return _facing < 0.0


func take(new_pose: StringName) -> void:
	if new_pose == pose:
		return
	if new_pose == &"run" and not LEG_POSES.has(pose):
		_cycle = 0.05
	pose = new_pose
	_picture.texture = _picture_of(pose)


## 직업의 옷으로 갈아입는다.
func wear(job: Job) -> void:
	_job = job
	_picture.texture = _picture_of(pose)
	for i in 2:
		for part: Sprite2D in _legs[i]:
			part.modulate = job.legs * (FAR_LEG if i == 0 else Color.WHITE)
	_sword.scale = Vector2.ONE * (job.held_scale if job.held else 1.0)
	_sword.offset = -(job.held_at if job.held else SCABBARD_MOUTH)


func _picture_of(which: StringName) -> Texture2D:
	return _job.pictures.get(which, PICTURES[which]) if _job else PICTURES[which]


## 몸을 순간적으로 늘리거나 눌러 힘을 준다. 용수철처럼 저절로 돌아온다.
func squash(stretch: Vector2, tilt := 0.0) -> void:
	_spring = stretch
	_spring_speed = Vector2.ZERO
	_tilt = tilt


func knot() -> Vector2:
	return _lean.to_global(KNOTS[pose] + Vector2(0.0, _picture.position.y))


func _process(delta: float) -> void:
	_time += delta
	var step := minf(delta, 1.0 / 30.0)      # 화면이 크게 끊겨도 용수철이 튀어 나가지 않게
	_spring_speed += ((Vector2.ONE - _spring) * 620.0 - _spring_speed * 30.0) * step
	_spring += _spring_speed * step
	_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-14.0 * delta))
	_turn = move_toward(_turn, _facing, delta * 16.0)

	var walks := LEG_POSES.has(pose)
	for leg: Array in _legs:
		for part: Sprite2D in leg:
			part.visible = walks
	var breath := 0.0
	var bob := 0.0
	var sway := 0.0
	if walks:
		var before := _cycle
		_cycle = fposmod(_cycle + speed * delta * STANCE / (STRIDE * 2.0 * global_scale.y), 1.0)
		# 디딜 때 살짝 가라앉고 두 발이 뜰 때 올라간다. 한 바퀴에 두 번.
		bob = 4.0 * cos((_cycle - 0.2) * TAU * 2.0)
		sway = 0.018 * sin((_cycle - 0.1) * TAU * 2.0)
		_step(0, fposmod(_cycle + 0.5, 1.0), bob)
		_step(1, _cycle, bob)
		if _cycle < before:
			stepped.emit(true, STRIDE * global_scale.y)
		elif before < 0.5 and _cycle >= 0.5:
			stepped.emit(false, STRIDE * global_scale.y)
	elif pose in [&"idle", &"ready"]:
		breath = 0.011 * sin(_time * 2.6)
		sway = 0.008 * sin(_time * 1.3)
	_picture.position.y = bob + float(LEG_POSES.get(pose, 0.0))
	_picture.rotation = sway if walks else 0.0
	_hold_sword(delta)
	# 뒤집히는 순간에도 사람으로 보이게 가장 얇을 때도 폭을 남긴다.
	var side := signf(_turn if not is_zero_approx(_turn) else _facing) * maxf(absf(_turn), 0.62)
	_lean.scale = Vector2(side * _spring.x * (1.0 - breath * 0.5), _spring.y * (1.0 + breath))
	_lean.rotation = _tilt * _facing + (0.0 if walks else sway * _facing)


## 검은 언제나 검집째 손에 있다. 뽑은 순간에는 빈 검집만 허리에 남는다.
func _hold_sword(delta: float) -> void:
	if _job and _job.held:
		_hold_thing(delta)
		return
	_sword.visible = GRIPS.has(pose)
	if not _sword.visible:
		return
	var grip: Array = GRIPS[pose]
	var drawn := pose in [&"strike", &"strike_run"]
	_sword.texture = SCABBARD if drawn else SHEATHED
	_sword.position = _picture.position + (grip[0] as Vector2).rotated(_picture.rotation)
	_sword.rotation = grip[1] if drawn else lerpf(_sword.rotation, grip[1], 1.0 - exp(-SWORD_SWING * delta))
	_sword.z_index = 1 if pose == &"idle" else 0


## 검이 아닌 물건은 자세마다 정해 둔 손에 쥐고, 몸이 튈 때 함께 흔들린다.
func _hold_thing(delta: float) -> void:
	_sword.visible = _job.hands.has(pose)
	if not _sword.visible:
		return
	var hand: Vector3 = _job.hands[pose]
	_sword.texture = _job.held
	_sword.position = _picture.position + Vector2(hand.x, hand.y).rotated(_picture.rotation)
	_sword.rotation = lerpf(_sword.rotation, hand.z + _spring_speed.x * 0.06, 1.0 - exp(-SWORD_SWING * delta))
	_sword.z_index = 1


## 발 하나의 자리를 정하고 무릎을 맞춘다. 앞은 -x.
func _step(index: int, phase: float, bob: float) -> void:
	var toe := 0.0
	var ankle := Vector2(0.0, -ANKLE)
	if phase < STANCE:
		var t := phase / STANCE
		ankle.x = lerpf(-STRIDE, STRIDE, t)
		var heel := smoothstep(0.55, 1.0, t)
		ankle.y -= heel * 9.0
		toe = -heel * 0.75 + (1.0 - smoothstep(0.0, 0.2, t)) * 0.3
	else:
		var t := (phase - STANCE) / (1.0 - STANCE)
		ankle.x = lerpf(STRIDE, -STRIDE, smoothstep(0.0, 1.0, t)) - sin(t * PI) * 6.0
		ankle.y -= LIFT * sin(pow(t, 0.75) * PI) + 9.0 * (1.0 - smoothstep(0.0, 0.3, t))
		toe = lerpf(-1.15, 0.3, smoothstep(0.1, 0.95, t))
	var hip := HIP + Vector2(5.0 if index == 0 else -3.0, bob)
	var reach := ankle - hip
	var length := minf(reach.length(), BONE * 2.0 - 0.5)
	ankle = hip + reach.normalized() * length
	var bend := acos(length * 0.5 / BONE)
	var knee := hip + reach.normalized().rotated(bend) * BONE      # 무릎은 앞(-x)으로 꺾인다
	var leg: Array = _legs[index]
	_place(leg[0], hip, knee)
	_place(leg[1], knee, ankle)
	leg[2].position = ankle
	leg[2].rotation = toe


func _place(part: Sprite2D, from: Vector2, to: Vector2) -> void:
	part.position = from
	part.rotation = (to - from).angle() - PI * 0.5
