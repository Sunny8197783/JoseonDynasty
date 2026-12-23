extends Art
## 먹물, 먹길: 주인공이 달리면 큰 붓이 뒤에서 끌려오듯 먹길이 죽 이어져 남는다. 밟은 귀신은 발이 빠져 느려지고 거듭 아프다. 멈춰 서면 더 깔리지 않는다.

const PART := 3.15
## 보스는 몸이 무거워 깊이 빠진다. 길을 벗어나도 이만큼은 먹이 발에 들러붙어 있다.
const BOSS_PART := 3.0
const STUCK := 2.0
## 길이 남는 시간과, 다시 아플 때까지의 시간
const SECONDS := 3.8
const TICK := 0.5
const SLOW := 0.6
## 붓은 이 길이의 줄에 매여 끌려온다. 그래서 갑자기 꺾어 달려도 길은 둥글게 휜다.
const ROPE := 46.0
const HALF := 50.0
## 비스듬히 내려다본 바닥이라 옆으로 달린 길은 위아래로 눌린다.
const FLOOR := 0.68
## 이만큼 끌려올 때마다 한 점씩 잇는다.
const APART := 9.0
## 붓의 너비는 앞뒤 이만큼의 점을 함께 보고 잡아, 꺾인 데서도 둥글게 돈다.
const SMOOTH := 3
## 붓이 이보다 크게 되돌면(안쪽 곱) 떼었다가 새로 긋는다.
const LIFT := -0.72
## 이만큼(초) 멈췄다 달려도 새로 긋는다.
const PAUSE := 1.1
const THICK := 0.94
## 붓길 그림 한 장이 놓이는 길이. 붓이 닿기 시작해 다 눌리기까지의 길이와, 떼기 전에 가늘어지는 길이
const LONG := 640.0
const PRESS := 52.0
const TIP := 70.0
## 주인공이 제 길을 되밟으면 발밑의 먹은 이만큼만 남는다.
const UNDER := 0.42
## 붉은 자국이 떠 있어도 길은 이보다 옅어지지 않는다. 바닥에 깔려 붉은 자국이 그 위에 그려진다.
const LEAST := 0.80
## 이 갈래에서는 둥근 웅덩이가 앞에 나서지 않게 이만큼 옅고 작게 고이고, 길보다 아래에 깔린다.
const POOL_PALE := 0.42
const POOL_SIZE := 0.72


## 길을 밟은 귀신들을 반 초마다 한 번 태운다. 귀신마다 길 전체를 살피지 않게 바닥을 칸으로 나눠 둔다.
class Road:
	extends Strike
	const CELL := 26.0
	const CHEST := Vector2(0, -36)
	var wet: Dictionary[Vector2i, bool] = {}
	var burning := false

	func live() -> bool:
		return burning

	func way_at(_at: Vector2) -> Vector2:
		return Vector2.UP

	func touches(at: Vector2, _radius: float) -> bool:
		return treads(at - CHEST)

	func treads(at: Vector2) -> bool:
		return wet.has(Vector2i((at / CELL).floor()))

	func soak(at: Vector2, half: float) -> void:
		var low := Vector2i(((at - Vector2(half, half * FLOOR)) / CELL).floor())
		var high := Vector2i(((at + Vector2(half, half * FLOOR)) / CELL).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				wet[Vector2i(x, y)] = true


## 길을 밟고 선 보스만 태운다. 보스는 몸이 커서 발 둘레를 따로 살핀다.
class Mire:
	extends Strike
	const FEET: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 0.6), Vector2(0, -0.6), Vector2(0.5, 0.3), Vector2(-0.5, 0.3)]
	var sunk := PackedVector2Array()

	func live() -> bool:
		return not sunk.is_empty()

	func way_at(_at: Vector2) -> Vector2:
		return Vector2.UP

	func touches(at: Vector2, _radius: float) -> bool:
		for chest in sunk:
			if chest.distance_to(at) < 30.0:
				return true
		return false


var _spots := PackedVector2Array()
var _born := PackedFloat32Array()
## 처음부터 그은 길이. 붓결이 길을 따라 이어지게 한다.
var _runs := PackedFloat32Array()
## 그 점이 놓인 획이 시작된 길이. 되돌아 달리면 새 획이 된다.
var _starts := PackedFloat32Array()
var _brush := Vector2.INF
var _clock := 0.0
var _until_tick := TICK
## 먹이 발에 들러붙은 보스들과 남은 시간
var _stuck: Dictionary[Ghost, float] = {}
var _road := Road.new()
var _mire := Mire.new()
var _band := InkBand.new()


func wake() -> void:
	_band.texture = preload("res://awaken/road.png")
	_band.material = ScreenCut.DRY
	_band.z_index = -2
	add_child(_band)
	for pool in player.arsenal.pools.pools:
		pool.pale = POOL_PALE
		pool.small = POOL_SIZE
		pool.z_index = -3
	for strike: Strike in [_road, _mire]:
		strike.force = 0.0
		strike.staggers = false
		strike.quiet = true
		add_strike(strike)
	ghosts.hit.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_clock += delta
	if fighting():
		_pull(player.global_position)
	var old := 0
	while old < _born.size() and _clock - _born[old] > SECONDS + 0.3:
		old += 1
	if old > 0:
		_spots = _spots.slice(old)
		_born = _born.slice(old)
		_runs = _runs.slice(old)
		_starts = _starts.slice(old)
	_road.burning = false
	_mire.sunk.clear()
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick += TICK
		_burn()
	_lay()


## 줄이 팽팽해진 만큼만 붓이 끌려온다.
func _pull(at: Vector2) -> void:
	if _brush == Vector2.INF:
		_brush = at
	var gap := at - _brush
	if gap.length() <= ROPE:
		return
	_brush = at - gap.normalized() * ROPE
	if _spots.is_empty():
		_put(0.0, 0.0)
		return
	var moved := _brush - _spots[-1]
	if moved.length() < APART:
		return
	var run := _runs[-1] + moved.length()
	var turned := _spots.size() > 1 and moved.normalized().dot((_spots[-1] - _spots[-2]).normalized()) < LIFT
	_put(run, run if turned or _clock - _born[-1] > PAUSE else _starts[-1])


func _put(run: float, start: float) -> void:
	_spots.append(_brush)
	_born.append(_clock)
	_runs.append(run)
	_starts.append(start)


## 그 점에서 길이 얼마나 젖어 있는가(0~1). 오래된 끝부터 마른다.
func _wet(i: int) -> float:
	return 1.0 - smoothstep(SECONDS - 0.9, SECONDS + 0.2, _clock - _born[i])


func _burn() -> void:
	_road.wet.clear()
	for i in _spots.size():
		if _wet(i) > 0.3:
			_road.soak(_spots[i], HALF * wide() * 0.8)
	if not fighting():
		return
	_road.burning = not _road.wet.is_empty()
	_road.damage = hit(PART)
	_mire.damage = hit(BOSS_PART)
	for boss in ghosts.watch.bosses:
		if Mire.FEET.any(func(way: Vector2) -> bool: return _road.treads(boss.global_position + way * boss.data.radius)):
			_stuck[boss] = STUCK
		if _stuck.get(boss, 0.0) > 0.0:
			_stuck[boss] -= TICK
			_mire.sunk.append(boss.chest())
			player.ink.thud(boss.global_position, Vector2(boss.data.radius, boss.data.radius * 0.4))
	for strike: Strike in [_road, _mire]:
		strike.volley += 1
		strike.swing = Strike.next_swing()


func _on_hit(ghost: Ghost, strike: Strike) -> void:
	if strike in [_road, _mire]:
		ghost.grip.slow(SLOW, TICK + 0.2)


## i에서 같은 획을 따라 by만큼 떨어진 점. 획의 끝을 넘지 않는다.
func _near(i: int, by: int) -> int:
	var at := clampi(i + by, 0, _spots.size() - 1)
	while _starts[at] != _starts[i]:
		at -= signi(by)
	return at


func _lay() -> void:
	var many := _spots.size()
	var line := PackedVector2Array()
	var sides := PackedVector2Array()
	var along := PackedFloat32Array()
	var tints := PackedColorArray()
	var there := maxf(yields(), LEAST)
	var ends := _runs.duplicate()      # 그 획이 끝난 길이
	for i in range(many - 2, -1, -1):
		if _starts[i] == _starts[i + 1]:
			ends[i] = ends[i + 1]
	for i in many:
		var first := i == 0 or _starts[i] != _starts[i - 1]
		var before := _spots[i] if first else _spots[i - 1]
		var after := _spots[i + 1] if i + 1 < many and _starts[i + 1] == _starts[i] else _spots[i]
		var press := pow(clampf((_runs[i] - _starts[i]) / PRESS, 0.0, 1.0), 0.75)      # 붓끝부터 대고 누르며 시작해
		press *= pow(clampf((ends[i] - _runs[i]) / TIP, 0.0, 1.0), 0.6)      # 획의 끝은 뾰족하다
		press *= 0.96 + 0.07 * sin(_runs[i] * 0.017)
		var side := _spots[_near(i, -SMOOTH)].direction_to(_spots[_near(i, SMOOTH)]).orthogonal() * HALF * wide() * press
		line.append((before + _spots[i] * 2.0 + after) * 0.25)
		sides.append(Vector2(side.x, side.y * FLOOR))
		along.append(_runs[i] / LONG)
		tints.append(Color(1, 1, 1, 0.0 if first else THICK * _wet(i) * there * lerpf(UNDER, 1.0, smoothstep(30.0, 62.0, _spots[i].distance_to(player.global_position)))))
	_band.lay(line, sides, along, tints)
