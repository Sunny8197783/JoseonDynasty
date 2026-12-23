class_name LastNight
extends Node
## 밤의 끝을 이끈다. 떼가 흩어지고, 밀린 카드를 보고, 먹이 덮이고, 두억시니의 싸움터에서 단둘이 세 고비를 싸운다. 쓰러뜨리면 날이 밝는다.

const LAIR := preload("res://map/lair.tres")
## 넋불이 모두 끌려오기를 기다리는 시간
const GATHER := 1.5
## 싸움터에 들어설 때 적어도 이만큼은 목숨을 채워 준다.
const LIVES := 3
## 싸움터에서 주인공과 두억시니가 서는 자리(발이 닿는 곳의 위쪽 가운데에서)
const HERO_AT := Vector2(0, 360)
const BOSS_AT := Vector2(0, 130)
## 먹이 걷힐 때 봉우리와 달을 올려다보는 높이
const LOOK_UP := 540.0
## 어두운 싸움터에서 글씨 밑에 까는 종이의 빛깔
const DIM := Color(0.60, 0.575, 0.58, 0.9)
## 무릎을 꿇고 이만큼 지나 카드를 펼친다.
const GIFT_AFTER := 0.9
## 이제 쓸모없는 카드
const USELESS: Array[Stats.Kind] = [Stats.Kind.PULL, Stats.Kind.WISDOM, Stats.Kind.SHOVE]
## 마지막 고비에 발이 닿는 곳이 이만큼까지, 이 시간에 걸쳐 좁아진다.
const NARROW := Vector2(1300, 760)
const NARROW_SECONDS := 6.0
## 이만큼 싸우면 먼동이 트고, 두억시니의 목숨이 1초에 이만큼씩 스러진다.
const DAWN_AFTER := 90.0
const WITHER := 0.01
const DAWN_SECONDS := 60.0
const SKY := Color(0.90, 0.87, 0.88)
const DAWN_SKY := Color(1.0, 0.97, 0.94)

@export var night: Night
@export var ghosts: GhostPack
@export var player: Player
@export var run: Run
@export var music: NightMusic

var _boss: Ghost
var _habit: BossHabit
## 먹이 걷히고 싸움이 시작됐는가, 이겼는가
var _fighting := false
var _won := false
## 두억시니가 온 뒤로 흐른 시간
var _since := 0.0
var _gloom: Gloom
var _crossing := Crossing.new()


func _ready() -> void:
	add_child(_crossing)
	night.last_came.connect(_on_last_came)
	ghosts.boss_fell.connect(_on_boss_fell)


## 두억시니의 남은 목숨(0~1). 아직 만나지 못했으면 1
func left_part() -> float:
	if _won:
		return 0.0
	return _boss.vigor() if _boss else 1.0


## 두억시니를 쓰러뜨렸는가. 무너지는 동안에 나가도 이긴 밤이다.
func won() -> bool:
	return _won


## 다른 귀신을 모두 물리고 넋불을 거둔 다음, 밀린 카드와 비급을 먼저 보인다.
func _on_last_came() -> void:
	ghosts.closed = true
	ghosts.banish()
	for boss: Ghost in ghosts.watch.bosses.duplicate():      # 아직 쓰러뜨리지 못한 가운데 보스
		ghosts.watch.forget(boss)
		boss.leave(0.0)
		ghosts.boss_left.emit(boss.data)
	ghosts.omens.wipe()
	run.pauses.savoring = true      # 넋불이 다 올 때까지 카드를 쌓아 둔다
	run.souls.call_all()
	await _wait(GATHER)
	if player.fallen():
		return
	run.awakenings.hurry()
	run.pauses.settled.connect(_cross, CONNECT_ONE_SHOT)
	run.pauses.hurry()


## 먹이 밀려와 덮이고, 어둠 속에서 두억시니가 다가온다.
func _cross() -> void:
	run.growth.choices = run.growth.choices.filter(func(card: Upgrade) -> bool: return not (card.kind == Upgrade.Kind.STAT and card.stat in USELESS))
	for i in LIVES:
		if player.health.left < LIVES:
			player.health.mend()
	player.shelter(2.5)
	music.cut()
	await _crossing.close()
	if player.fallen():
		return
	_enter_lair()
	await _crossing.approach(night.plan.last)
	_meet()
	await _crossing.open()


## 덮여 있는 동안 싸움터를 깔고 주인공을 옮긴다.
func _enter_lair() -> void:
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	ghosts.omens.wipe()
	ghosts.tears.dry_up()
	ghosts.arena.change(LAIR)
	player.global_position = _spot(HERO_AT)
	for child in player.get_children():
		if child is Ribbon:
			(child as Ribbon).reset(player.global_position + Vector2(0, -30))
	run.camera.look_up(LOOK_UP, 0.1, 60.0)
	_gloom = Gloom.new()
	add_child(_gloom)
	night.color = SKY
	run.show_marks(false, 0.1)
	run.dim_paper(DIM)
	_boss = ghosts.call_at(night.plan.last, _spot(BOSS_AT))
	_habit = _boss.data.habit
	_boss.least = _habit.phases[0].until
	_boss.harmless = true
	_boss.look(-1.0)
	_boss.wait_still(INF)
	_rehearse()


func _spot(from_top: Vector2) -> Vector2:
	var hall := ghosts.arena.ground()
	return Vector2(hall.get_center().x, hall.position.y) + from_top


## 새 이펙트를 덮인 채로 한 번씩 그려, 처음 쓸 때 끊기지 않게 한다.
func _rehearse() -> void:
	for kind: SkillInk.Kind in SkillInk.Kind.values():
		ghosts.omens.ground.burst(kind, player.global_position, Vector2(60, 40), 0.0, 0.3)
	for trick in _habit.tricks:
		if trick is TrickRocks:
			(trick as TrickRocks).rocks(ghosts).drop(player.global_position, 40.0, 0.3)
	_crossing.show_once(_boss.data)


## 먹이 걷히고, 두억시니가 포효하며 싸움이 시작된다.
func _meet() -> void:
	player.set_physics_process(true)
	player.shelter(1.5)
	run.camera.look_up(LOOK_UP, 0.9, 1.7)
	run.show_marks(true, 0.5, 1.9)
	music.rage()
	_since = 0.0
	_habit.roared.connect(_on_roared)
	_fighting = true
	await _wait(0.55)
	_boss.wait_still(0.0)
	_habit.start(_boss, _habit.roar, player.global_position)
	night.warned.emit("쓰러뜨리면 날이 밝는다")


func _physics_process(delta: float) -> void:
	if not _fighting or _won or player.fallen():
		return
	_since += delta
	if _habit.broken(_boss):
		_kneel()
	if _since > DAWN_AFTER:
		_break_dawn(delta)


## 한 고비를 넘겼다. 두억시니가 무릎을 꿇은 사이 카드 한 장과 목숨 한 획을 얻는다.
func _kneel() -> void:
	_habit.start(_boss, _habit.kneel, player.global_position)
	for trick in _habit.tricks:
		if trick is TrickRocks:
			(trick as TrickRocks).rocks(ghosts).clear()
	await _wait(GIFT_AFTER)
	if not player.fallen() and not _won:
		player.health.mend()
		run.pauses.add_card()


## 포효하면 새 고비다. 마지막 고비에는 둘레의 어둠이 좁혀 온다.
func _on_roared(_ghost: Ghost) -> void:
	if _habit.phase_of(_boss) == _habit.phases.size() - 1:
		ghosts.arena.tighten(NARROW, NARROW_SECONDS)


## 먼동이 튼다. 하늘이 밝아지며 두억시니가 조금씩 스러지므로, 아무리 약해도 언젠가는 끝난다.
func _break_dawn(delta: float) -> void:
	var part := _dawning()
	if _since - delta <= DAWN_AFTER:
		night.warned.emit("먼동이 튼다")
	night.color = SKY.lerp(DAWN_SKY, part)
	_lighten(part * 0.8)
	if _boss.wither(WITHER * delta):
		var last := _boss
		ghosts.felled += 1
		ghosts.watch.fell(last)
		last.leave(0.0)


## 먼동이 얼마나 텄는가(0~1)
func _dawning() -> float:
	return clampf((_since - DAWN_AFTER) / DAWN_SECONDS, 0.0, 1.0)


func _lighten(part: float) -> void:
	_gloom.lift(part)
	(ghosts.arena.scenery as Lair).lift(part)


## 두억시니가 무너져 내리는 것을 다 본 뒤 날이 밝는다.
func _on_boss_fell(kind: GhostData, at: Vector2) -> void:
	if kind.rank != GhostData.Rank.LAST or player.fallen():      # 쓰러진 뒤에 남은 공격이 잡아도 진 밤이다
		return
	_won = true
	player.arsenal.rest()
	player.shelter(9.0)
	run.pauses.over = true      # 무너지는 모습을 카드가 가리지 않는다
	run.souls.fade_away()
	music.cut()
	_boss.hide()
	var fall := Downfall.new()
	fall.pack = ghosts
	fall.facing = _boss.body.facing
	fall.position = at
	ghosts.add_child(fall)
	var lift := create_tween()
	lift.tween_method(_lighten, _dawning() * 0.8, 1.0, Downfall.SECONDS * 0.6).set_delay(Downfall.SECONDS * 0.4)
	await fall.ended
	night.finish()


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
