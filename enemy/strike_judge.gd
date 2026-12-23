class_name StrikeJudge
extends RefCounted
## 주인공의 공격이 귀신에게 닿았는지 보고, 닿았으면 벤다. 무슨 일이 있었는지는 GhostPack의 신호로 알린다.

## 한 장면에 먹이 튀는 귀신 수. 온 화면을 한꺼번에 쳐도 느려지거나 새까매지지 않게 한다.
const SPLASHES := 8
## 보스가 맞으면 먹이 튀는 자리: 가슴에서 위로(크기 1에서), 옆구리 쪽으로(몸 반지름의 몫)
const HIGHER := 15.0
const FLANK := 0.95

var _pack: GhostPack
var _live: Array[Strike] = []
var _splashes := 0


func _init(pack: GhostPack) -> void:
	_pack = pack


## 지금 때리는 중인 공격만 추린다. 쉬고 있는 공격까지 귀신마다 살피면 느리다.
func gather() -> void:
	_splashes = 0
	_live.clear()
	if _pack.player.fallen():      # 쓰러진 뒤에 남은 공격은 아무것도 베지 않는다
		return
	for strike in _pack.player.arsenal.strikes:
		if strike.live():
			_live.append(strike)


func check(ghost: Ghost) -> void:
	var stats := _pack.player.arsenal.stats
	for strike in _live:
		if not strike.touches(ghost.chest(), ghost.data.radius):
			continue
		var sharp := stats.crit()
		if not ghost.suffer(strike, Stats.CRIT_FORCE if sharp else 1.0, stats.of(Stats.Kind.SHOVE)):
			continue
		_pack.hit.emit(ghost, strike)
		if ghost.dead():
			_pack.fell_one(ghost, strike)
		var way := strike.way_at(ghost.chest())
		_splashes += 1
		if _splashes <= SPLASHES and (ghost.dead() or strike.staggers):
			_splash(ghost, way, (1.4 if ghost.dead() else 0.6) * (1.7 if sharp else 1.0))      # 급소를 맞히면 먹이 크게 튄다
		if not strike.quiet:
			_pack.struck.emit(way, ghost.dead())


## 맞은 자리에서 먹이 튄다. 몸이 큰 보스는 윗몸 옆구리에서 옆으로 튄다. 먹이 두 다리 사이로 쏟아지는 것처럼 보이지 않게.
func _splash(ghost: Ghost, way: Vector2, much: float) -> void:
	var at := ghost.chest()
	if ghost.data.boss:
		var side := signf(way.x) if absf(way.x) > 0.25 else (1.0 if randf() < 0.5 else -1.0)
		at += Vector2(side * ghost.data.radius * FLANK, -HIGHER * ghost.size())
		way = Vector2(side, clampf(way.y, -0.6, 0.0)).normalized()
	_pack.player.ink.spray(at, way, much)
