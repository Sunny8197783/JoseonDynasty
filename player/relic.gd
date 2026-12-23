class_name Relic
extends Sprite2D
## 주인공 곁에 떠 있는 무기(방울, 부채). 익히기 전에는 보이지 않고, 때가 되면 스스로 움직인다.

## 따라오는 빠르기와, 떠서 오르내리는 폭
const FOLLOW := 7.0
const BOB := 4.0

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
## 주인공에게서 떠 있는 자리와 놓인 각도
var home := Vector2.ZERO
var rest_turn := 0.0

var _until := 0.6
var _busy := false
## 휘두르느라 주인공 앞에 붙어 있어 제자리로 따라가지 않는다.
var _held := false
var _clock := 0.0
## 움직이는 동안 그려지는 앞뒤 자리
var _front := 2


func _init() -> void:
	top_level = true
	z_index = 2
	hide()


func learn(at: Vector2, to: GrowthStep) -> void:
	var first := step == null
	step = to
	if first:
		global_position = at + home
		show()
		var full := scale
		scale = Vector2.ZERO
		create_tween().tween_property(self, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 때가 되었고 칠 귀신이 있으면 움직인다. target은 가장 가까운 귀신의 자리(없으면 at 그대로)
func tend(at: Vector2, target: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	_until -= delta
	if _until > 0.0 or _busy or target == at or at.distance_to(target) > reach():
		return
	_until = step.every
	strike(at, target, damage * step.force)


## 이 안에 귀신이 있어야 움직인다.
func reach() -> float:
	return 200.0


func strike(_at: Vector2, _target: Vector2, _damage: float) -> void:
	pass


func drift(at: Vector2, delta: float) -> void:
	_clock += delta
	z_index = _front if _busy else -1      # 쉬는 동안에는 주인공의 삿갓을 가리지 않게 뒤에 떠 있다
	if not step or _held:
		return
	var goal := at + home + Vector2(0, BOB * sin(_clock * 2.4))
	global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	if not _busy:
		rotation = lerp_angle(rotation, rest_turn + 0.06 * sin(_clock * 1.7), 1.0 - exp(-10.0 * delta))
