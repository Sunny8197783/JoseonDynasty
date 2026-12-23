class_name Hazards
extends Node
## 시간차로 터지는 붉은 자국들(연달아 찍기, 바위비, 이름 부르기). 저마다 제때 나타나 제때 터지고, 제 자국 안에 있을 때만 맞는다.

class Hazard:
	var owner: Ghost
	var omen: Omens.Omen
	## 자국이 나타날 때까지 남은 시간
	var after := 0.0
	var live := false
	## 터질 때 부르는 것(이펙트와 소리). 자국의 가운데를 넘긴다.
	var burst := Callable()

var _waiting: Array[Hazard] = []
var _omens: Omens


func _init(omens: Omens) -> void:
	_omens = omens


## after초 뒤에 붉은 동그라미가 나타나고, warn초 동안 차오른 다음 터진다. burst(at)는 터지는 순간 불린다.
func circle(owner_ghost: Ghost, at: Vector2, radius: float, warn: float, after := 0.0, burst := Callable()) -> void:
	_wait(owner_ghost, _omens.shape(at, Vector2.ZERO, Vector2(radius, radius * Omens.FLOOR), warn), after, burst)


## 긴 붉은 길. burst에는 길의 가운데를 넘긴다.
func path(owner_ghost: Ghost, from: Vector2, way: Vector2, length: float, width: float, warn: float, after := 0.0, burst := Callable()) -> void:
	_wait(owner_ghost, _omens.shape(from, way, Vector2(length, width), warn), after, burst)


## 이 귀신이 깔아 둔 것을 모두 거둔다(쓰러지거나 고비가 바뀔 때).
func cancel(owner_ghost: Ghost) -> void:
	for i in range(_waiting.size() - 1, -1, -1):
		if _waiting[i].owner == owner_ghost:
			_omens.drop(_waiting[i].omen)
			_waiting.remove_at(i)


func busy(owner_ghost: Ghost) -> bool:
	return _waiting.any(func(hazard: Hazard) -> bool: return hazard.owner == owner_ghost)


func _wait(owner_ghost: Ghost, omen: Omens.Omen, after: float, burst: Callable) -> void:
	var hazard := Hazard.new()
	hazard.owner = owner_ghost
	hazard.omen = omen
	hazard.after = after
	hazard.burst = burst
	_waiting.append(hazard)


func _physics_process(delta: float) -> void:
	for hazard: Hazard in _waiting.duplicate():
		if hazard.live:
			if hazard.omen.age >= hazard.omen.seconds:
				_burst(hazard)
			continue
		hazard.after -= delta
		if hazard.after <= 0.0:
			hazard.live = true
			_omens.put(hazard.omen)


func _burst(hazard: Hazard) -> void:
	_waiting.erase(hazard)
	_omens.drop(hazard.omen)
	var middle := hazard.omen.at + hazard.omen.way * hazard.omen.size.x * 0.5
	if hazard.burst.is_valid():
		hazard.burst.call(middle)
	var player := hazard.owner.pack.player
	if hazard.omen.holds(player.global_position):
		player.touched(middle if hazard.omen.way == Vector2.ZERO else player.global_position - hazard.omen.way)
