class_name InkPools
extends Node2D
## 먹물. 귀신들 발밑에 먹이 고여, 밟고 있는 귀신을 거듭 태운다. 벼락은 이 웅덩이 위의 귀신부터 찾는다.

const KEPT := 9
const REACH := 340.0
## 두 웅덩이가 이보다 가까이 고이지 않는다.
const APART := 165.0

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
## (자리, 거리)를 넣으면 그 안의 귀신들 자리를 뒤섞어 돌려주는 함수
var seek_any := Callable()
var pools: Array[InkPool] = []

var _until := 0.8
var _next := 0


func _init() -> void:
	for i in KEPT:
		var pool := InkPool.new()
		add_child(pool)
		pools.append(pool)


func tend(at: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	_until -= delta
	if _until > 0.0:
		return
	var picked: Array[Vector2] = []
	for mark: Vector2 in seek_any.call(at, REACH):
		if picked.size() == step.count:
			break
		if picked.all(func(other: Vector2) -> bool: return other.distance_to(mark) > APART) and not holds(mark):
			picked.append(mark)
	if picked.is_empty():
		return
	_until = step.every
	for mark in picked:
		var pool := pools[_next]
		_next = (_next + 1) % KEPT
		pool.damage = damage * step.force
		pool.gather(mark, step.size)


## 그 자리가 고인 먹물 안인가
func holds(at: Vector2) -> bool:
	return pools.any(func(pool: InkPool) -> bool: return pool.holds(at))


## 먹물을 밟고 있는 귀신들의 자리
func soaked(at: Vector2, reach: float) -> Array[Vector2]:
	if not step:
		return []
	var found: Array[Vector2] = seek_any.call(at, reach)
	return found.filter(holds)
