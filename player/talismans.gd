class_name Talismans
extends Node2D
## 날아가는 부적들. 저절로 가까운 귀신에게 한 장씩 나눠 던지고, 손으로도 던진다.

const KEPT := 10
const CHEST := Vector2(0, -36)
## 저절로 노리는 거리
const REACH := 430.0

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep:
	set(to):
		if not step:
			_until = 0.0
		step = to
## (자리, 개수, 거리)를 넣으면 가까운 귀신들의 자리를 돌려주는 함수
var seek_many := Callable()
var pack: Array[Talisman] = []
## 귀신이 많으면 이만큼까지 더 던져 저마다 하나씩 붙인다(타오르는 부적).
var spare := 0

var _until := 0.0
var _next := 0


## 장면에 놓인 한 장을 본떠 나머지를 만든다.
func start(first: Talisman) -> void:
	for i in KEPT:
		var talisman := first
		if i > 0:
			talisman = first.duplicate()
			add_child(talisman)
		pack.append(talisman)


## swing은 한꺼번에 던진 것끼리 같은 번호
func throw(from: Vector2, toward: Vector2, damage: float, size: float, swing: int) -> void:
	var talisman := pack[_next]
	_next = (_next + 1) % KEPT
	talisman.damage = damage
	talisman.swing = swing
	talisman.fly(from, toward, size)


## 가까운 귀신들에게 한 장씩 나눠 던진다.
func tend(at: Vector2, damage: float, delta: float) -> void:
	_until -= delta
	if _until > 0.0 or not step or not seek_many.is_valid():
		return
	var marks: Array[Vector2] = seek_many.call(at, step.count + spare, REACH)
	if marks.is_empty():
		return
	_until = step.every
	var swing := Strike.next_swing()
	for i in maxi(step.count, marks.size()):
		var way := at.direction_to(marks[i % marks.size()])
		@warning_ignore("integer_division")
		var extra := i / marks.size()      # 귀신보다 부적이 많으면 나란히 던진다
		var aside := way.orthogonal() * 12.0 * extra * (1.0 if i % 2 else -1.0)
		throw(at + CHEST + way * 30.0 + aside, way, damage * step.force, step.size, swing)
