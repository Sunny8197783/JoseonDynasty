class_name Art
extends Node2D
## 깨달은 뒤에 싸우는 것의 공통 부분. 귀신을 베는 것은 모두 Strike로 만들어 주인공의 공격 목록에 넣는다.
## 세기는 그 무기의 지금 한 방에 곱하므로, 카드로 무기를 키우면 깨달음도 함께 세진다.

## 붉은 자국이 떠 있는 동안 넓은 이펙트를 이만큼 옅게 그린다.
const YIELD := 0.45

## 어느 무기의 깨달음인가
var weapon: StringName
var player: Player
var ghosts: GhostPack
var night: Night
## 깨달음을 키우는 카드로 커진다.
var force := 1.0


func _init() -> void:
	y_sort_enabled = true


## 막 깨달았다. 여기서 그림과 공격을 만들고 신호를 잇는다.
func wake() -> void:
	pass


func deepen(to: float) -> void:
	force = to


## 이 무기의 지금 한 방의 part배
func hit(part: float) -> float:
	return player.arsenal.might(weapon) * force * part


## 이 무기의 지금 세기, 간격, 크기, 수(능력치까지 더한 것)
func step() -> GrowthStep:
	return player.arsenal.step_of(weapon)


## 넓은 공격 카드를 곱한 크기
func wide() -> float:
	return player.arsenal.stats.of(Stats.Kind.SIZE)


## 빠른 손 카드를 곱한 빠르기
func pace() -> float:
	return player.arsenal.stats.of(Stats.Kind.PACE)


func add_strike(strike: Strike) -> void:
	add_child(strike)
	player.arsenal.add_strike(strike, weapon)


## 싸울 수 있는가. 쓰러졌거나 이겼거나, 두억시니의 싸움터로 넘어가는 동안이면 멈춘다.
func fighting() -> bool:
	return not player.arsenal.resting and not night.over and player.is_physics_processing()


## 넓은 이펙트의 짙기 배수. 붉은 자국이 떠 있으면 비켜 준다.
func yields() -> float:
	return 1.0 if ghosts.omens.live.is_empty() else YIELD
