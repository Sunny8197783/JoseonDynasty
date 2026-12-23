class_name Stats
extends RefCounted
## 주인공의 부가 능력치. 카드로 오르고, 무구와 넋불과 발이 저마다 여기서 읽는다. 수치는 강화 카드(growth/*.tres)에 있다.

signal changed(kind: Kind)

## 공격력, 공격 빠르기, 공격 크기, 급소, 달리기, 넋불 끌어오기, 경험, 목숨, 맞은 뒤 안전한 시간, 밀어내는 힘
enum Kind { POWER, PACE, SIZE, CRIT, FEET, PULL, WISDOM, VIGOR, GUARD, SHOVE }

## 급소를 맞히면 이만큼 아프다.
const CRIT_FORCE := 2.0

## 아직 익히지 않은 능력치의 값. 급소와 목숨은 더하는 값이라 0에서, 나머지는 곱하는 값이라 1에서 시작한다.
const PLAIN := {Kind.CRIT: 0.0, Kind.VIGOR: 0.0}

## 이 밤에 카드로 오른 값과, 밤이 열리기 전에 수련으로 오른 만큼
var _values: Dictionary[Kind, float] = {}
var _trained: Dictionary[Kind, float] = {}


## 수련한 만큼에 카드로 오른 값을 곱한다(0에서 시작하는 것은 더한다).
func of(kind: Kind) -> float:
	var value: float = _values.get(kind, plain(kind))
	var more: float = _trained.get(kind, 0.0)
	return value + more if plain(kind) == 0.0 else value * (1.0 + more)


static func plain(kind: Kind) -> float:
	return PLAIN.get(kind, 1.0)


func put(kind: Kind, value: float) -> void:
	_values[kind] = value
	changed.emit(kind)


## 수련으로 이만큼 오른 채 시작한다.
func train(kind: Kind, much: float) -> void:
	_trained[kind] = much
	changed.emit(kind)


## 이번 한 방이 급소인가
func crit() -> bool:
	return randf() < of(Kind.CRIT)


## 표에 적힌 단계에 공격력, 빠르기, 크기를 곱한 것. 표 자체는 바꾸지 않는다.
func onto(step: GrowthStep) -> GrowthStep:
	var tuned: GrowthStep = step.duplicate()
	tuned.force *= of(Kind.POWER)
	tuned.every /= of(Kind.PACE)
	tuned.size *= of(Kind.SIZE)
	return tuned
