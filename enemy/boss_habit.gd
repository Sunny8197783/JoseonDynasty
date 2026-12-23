class_name BossHabit
extends GhostHabit
## 두억시니가 싸우는 법. 고비(BossPhase)마다 할 수 있는 짓(BossTrick)이 다르고, 체력이 고비 끝에 닿으면 무릎을 꿇었다가 포효하며 다음 고비로 넘어간다.

## 포효했다(고비가 시작됐다).
signal roared(ghost: Ghost)

## 체력이 고비 끝에 닿았다고 보는 틈
const CLOSE := 0.0005

## 이보다 가까우면 가까울 때의 짓을 한다.
@export var near_from := 300.0
@export var phases: Array[BossPhase] = []
@export var roar: BossTrick
@export var kneel: BossTrick
## 위에 나온 짓을 모두 적은 목록. Ghost.act_trick에는 여기서의 차례(1부터)를 적는다.
@export var tricks: Array[BossTrick] = []


## 지금 몇째 고비인가(0부터). 고비 끝에 막 닿았으면 다음 고비다.
func phase_of(ghost: Ghost) -> int:
	for i in phases.size():
		if ghost.vigor() > phases[i].until + CLOSE:
			return i
	return phases.size() - 1


## 고비 끝까지 깎였는데 아직 무릎을 꿇지 않았는가. 떠 있는 동안에는 내려올 때까지 기다린다.
func broken(ghost: Ghost) -> bool:
	return ghost.least > 0.0 and ghost.vigor() <= ghost.least + CLOSE and ghost.act_lift <= 0.0 and not doing(ghost, kneel)


func doing(ghost: Ghost, trick: BossTrick) -> bool:
	return ghost.state == Ghost.State.ACT and ghost.act_trick == tricks.find(trick) + 1


## 하던 짓을 그만두고 바로 이 짓을 한다.
func start(ghost: Ghost, trick: BossTrick, goal: Vector2) -> void:
	ghost.turn_to(tricks.find(trick) + 1)
	ghost.harmless = true      # 붉은 자국 안에서만 맞는다. 스치는 몸은 아프지 않다.
	every = phases[phase_of(ghost)].every
	ghost.act_way = ghost.global_position.direction_to(goal)
	ghost.look(goal.x - ghost.global_position.x)
	trick.begin(ghost, goal)
	if trick == roar:
		ghost.least = phases[phase_of(ghost)].until
		roared.emit(ghost)


func begin(ghost: Ghost, goal: Vector2) -> void:
	start(ghost, _choose(ghost, ghost.global_position.distance_to(goal)), goal)


## 같은 짓을 잇달아 하지 않는다. 포효한 다음에는 그 고비의 첫 짓을 한다.
func _choose(ghost: Ghost, far: float) -> BossTrick:
	var phase := phases[phase_of(ghost)]
	var last := tricks[ghost.act_trick - 1] if ghost.act_trick > 0 else null
	if last == roar and phase.opening:
		return phase.opening
	var choices := (phase.near if far < near_from else phase.far).filter(func(trick: BossTrick) -> bool: return trick != last)
	return choices.pick_random()


func act(ghost: Ghost, goal: Vector2, delta: float) -> bool:
	var trick := tricks[ghost.act_trick - 1]
	if not trick.act(ghost, goal, delta):
		return false
	if trick == kneel:
		start(ghost, roar, goal)
		return false
	return true
