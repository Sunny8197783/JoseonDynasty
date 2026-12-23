class_name BossWatch
extends RefCounted
## 지금 나와 있는 보스들을 지켜본다. 오래 버티면 떠나게 하고, 쓰러지면 넋불을 쏟는다.

## 보스가 쓰러지며 남기는 넋불의 수
const SOULS := 12
## 카메라가 보스 쪽으로 기우는 가장 먼 거리(픽셀). 가운데 보스는 조금만
const LEAN := {GhostData.Rank.MID: 55.0, GhostData.Rank.LAST: 120.0}

var bosses: Array[Ghost] = []

var _pack: GhostPack
var _since: Dictionary[Ghost, float] = {}


func _init(pack: GhostPack) -> void:
	_pack = pack


func here() -> bool:
	return not bosses.is_empty()


## 가장 큰 보스의 자리. 없으면 INF
func spot() -> Vector2:
	return bosses[-1].global_position if here() else Vector2.INF


## 주인공에게서 가장 큰 보스의 몸 한가운데까지. 카메라가 그쪽으로 기운다. 없으면 0
func pull() -> Vector2:
	if not here() or _pack.player.fallen():
		return Vector2.ZERO
	var data := bosses[-1].data
	return spot() - Vector2(0.0, data.foot.y * data.picture_scale * 0.5) - _pack.player.global_position


func lean() -> float:
	return LEAN.get(bosses[-1].data.rank, 0.0) if here() else 0.0


func came(boss: Ghost) -> void:
	bosses.append(boss)
	bosses.sort_custom(func(a: Ghost, b: Ghost) -> bool: return a.data.rank < b.data.rank)
	_since[boss] = 0.0
	_pack.boss_came.emit(boss)


func tick(delta: float) -> void:
	for boss: Ghost in bosses.duplicate():
		_since[boss] += delta
		if boss.data.stay > 0.0 and _since[boss] > boss.data.stay and boss.state == Ghost.State.DRIFT:
			forget(boss)
			boss.leave(0.0)
			_pack.boss_left.emit(boss.data)


func forget(boss: Ghost) -> void:
	bosses.erase(boss)
	_since.erase(boss)


## 쓰러졌다. 둘레의 귀신이 밀려나고 넋불이 쏟아진다.
func fell(boss: Ghost) -> void:
	forget(boss)
	for i in SOULS:
		var out := Vector2.from_angle(TAU * i / SOULS)
		_pack.fell.emit(boss.global_position + out * Vector2(70.0, 45.0) * randf_range(0.5, 1.2), boss.data.experience / SOULS)
		_pack.player.ink.spray(boss.chest(), out, 1.2)
	_pack.burst()
	_pack.boss_fell.emit(boss.data, boss.global_position)
