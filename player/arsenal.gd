class_name Arsenal
extends Node2D
## 주인공이 쓰는 공격들과 그 세기. 강화를 고르면 여기 수치가 오른다.
## 검기, 부적, 방울, 부채는 주인공에게서 나가고, 신칼은 둘레를 돌고, 천벌은 하늘에서, 장승은 땅에, 호랑이는 화면 밖에서 온다.

## 무거운 것이 떨어져 바닥이 울렸다. strength는 0~1
signal pounded(strength: float)
## 벼락이 at에 떨어졌다. 한꺼번에 부른 벼락은 cast가 같다.
signal thundered(at: Vector2, cast: int)
## 검을 휘둘렀다. wave는 겨눈 귀신에게 가는 첫 줄기
signal waved(wave: SwordWave)

const WAVES_KEPT := 22
## 옆 검기가 벌어지는 각도
const FAN := 0.38
const HAND := 50.0
const CHEST := Vector2(0, -36)
## 검기의 세기
const BLADE_FORCE := 1.4
## 무당이 방울을 한 번 흔들 때 떨어지는 벼락의 수와 세기
const RITE_BOLTS := 3
const RITE_FORCE := 1.35
## 그 가운데 가까운 귀신부터 치는 벼락. 나머지는 멀리 흩어져 떨어진다.
const RITE_NEAR := 3
## 손으로 부적을 던지고 다시 던질 때까지(초). 연달아 눌러 기본 공격보다 훨씬 세지는 것을 막는다.
const HAND_EVERY := 0.9
## 무기의 이름과 그 무기를 익히는 카드의 갈래. 검은 처음 쥔 것이라 여기에 없다.
const KINDS: Dictionary[StringName, Upgrade.Kind] = {
	&"talismans": Upgrade.Kind.TALISMANS, &"bell": Upgrade.Kind.BELL, &"fan": Upgrade.Kind.FAN, &"heaven": Upgrade.Kind.HEAVEN,
	&"knives": Upgrade.Kind.KNIVES, &"totem": Upgrade.Kind.TOTEM, &"tiger": Upgrade.Kind.TIGER, &"pool": Upgrade.Kind.POOL,
}

@export var ink: InkMarks
## 기본 공격의 간격(초)과 피해. 무기마다 단계의 세기를 이 피해에 곱한다.
@export var pace := 1.0
@export var damage := 9.0

## 주인공의 부가 능력치. 오르면 익힌 무구들이 바로 세진다.
var stats := Stats.new()
## 지금까지 몇 번 휘둘렀는가
var swing := 0
## 지금 귀신을 벨 수 있는 것들
var strikes: Array[Strike] = []
## (자리, 개수, 거리)를 넣으면 가까운 귀신들의 자리를 돌려주는 함수
var seek_many := Callable():
	set(way):
		seek_many = way
		talismans.seek_many = way
## (자리, 거리)를 넣으면 그 안의 귀신들 자리를 뒤섞어 돌려주는 함수
var seek_any := Callable():
	set(way):
		seek_any = way
		for weapon: Node2D in [heaven, totems, tigers, pools]:
			weapon.seek_any = way
## 보스의 자리를 돌려주는 함수. 없으면 INF
var seek_boss := Callable():
	set(way):
		seek_boss = way
		totems.seek_boss = way

var talismans := Talismans.new()
var bell := Bell.new()
var fan := Fan.new()
var heaven := Heaven.new()
var knives := Knives.new()
var totems := Totems.new()
var tigers := Tigers.new()
var pools := InkPools.new()
## 싸움이 끝나 무기를 거두었는가
var resting := false

## 지금까지 익힌 단계. 익히지 않은 것은 없다.
var _steps: Dictionary[Upgrade.Kind, GrowthStep] = {}
var _plain := GrowthStep.new()
var _side := 1.0
var _until_hand := 0.0
var _waves: Array[SwordWave] = []
var _next_wave := 0
var _rite := AudioStreamPlayer.new()


func _ready() -> void:
	stats.changed.connect(_on_stats_changed)
	for i in WAVES_KEPT:
		var wave := SwordWave.new()
		wave.ink = ink
		add_child(wave)
		_waves.append(wave)
	for weapon: Node2D in [talismans, bell, fan, heaven, knives, totems, tigers, pools]:
		add_child(weapon)
	talismans.start($Talisman)
	heaven.seek_first = pools.soaked
	heaven.landed.connect(thundered.emit)
	totems.use(ink)
	tigers.use(ink)
	totems.pounded.connect(pounded.emit)
	_own(&"sword", _waves)
	_own(&"talismans", talismans.pack)
	_own(&"bell", [bell.ring])
	_own(&"fan", [fan.gust])
	_own(&"heaven", heaven.bolts)
	_own(&"knives", knives.blades)
	_own(&"totem", totems.posts)
	_own(&"tiger", tigers.pack)
	_own(&"pool", pools.pools)
	_rite.stream = preload("res://player/sound/rite.wav")
	_rite.volume_db = -13.0
	add_child(_rite)


## 이 공격들을 그 무기의 것으로 싸움에 넣는다.
func _own(weapon: StringName, all: Array) -> void:
	for strike: Strike in all:
		add_strike(strike, weapon)


func add_strike(strike: Strike, weapon: StringName) -> void:
	strike.weapon = weapon
	strikes.append(strike)


func _physics_process(delta: float) -> void:
	_until_hand -= delta
	bell.drift(global_position, delta)
	fan.drift(global_position, delta)


## 익힌 단계의 세기. 아직 익히지 않았으면 모두 1
func _of(kind: Upgrade.Kind) -> GrowthStep:
	return _steps.get(kind, _plain)


## 이 무기의 지금 세기에 능력치까지 더한 것. 기본 공격(검, 무당의 벼락)도 같은 꼴로 돌려준다. 들지 않은 무기는 모두 1
func step_of(weapon: StringName) -> GrowthStep:
	var by_hand := weapon == &"heaven" and heaven.by_hand
	if weapon != &"sword" and not by_hand:
		return stats.onto(_of(KINDS[weapon]))
	var big := _of(Upgrade.Kind.BIG_WAVE)
	var step := GrowthStep.new()
	step.force = stats.of(Stats.Kind.POWER) * big.force
	step.size = stats.of(Stats.Kind.SIZE) * big.size
	step.every = slash_every()
	step.count = 1 + (_steps[Upgrade.Kind.MORE_WAVES].count if _steps.has(Upgrade.Kind.MORE_WAVES) else 0)
	if not by_hand:
		step.force *= BLADE_FORCE
	else:
		step.force *= RITE_FORCE * _of(Upgrade.Kind.HEAVEN).force
		step.count = RITE_BOLTS + (_steps[Upgrade.Kind.HEAVEN].count if _steps.has(Upgrade.Kind.HEAVEN) else 0)
	return step


## 이 무기의 지금 한 방
func might(weapon: StringName) -> float:
	return damage * step_of(weapon).force


## 기본 공격을 다시 할 때까지의 간격(초)
func slash_every() -> float:
	return pace / stats.of(Stats.Kind.PACE) * _of(Upgrade.Kind.FAST_BLADE).every * (_of(Upgrade.Kind.HEAVEN).every if heaven.by_hand else 1.0)


## 벤다. 가운데 검기는 늘 겨눈 귀신에게 가고, 옆 검기는 좌우로 번갈아 벌어진다.
## push는 달리던 속도만큼 검기가 더 빨리 나가게 한다.
func slash(aim: Vector2, push: float) -> void:
	waved.emit(_send(aim, push, 1.0))
	_side = -_side
	if _steps.has(Upgrade.Kind.MORE_WAVES):
		var beside := _steps[Upgrade.Kind.MORE_WAVES]
		for i in beside.count:
			@warning_ignore("integer_division")
			_send(aim.rotated(FAN * _side * (i / 2 + 1) * (-1.0 if i % 2 else 1.0)), push, beside.force)
	if _steps.has(Upgrade.Kind.BEHIND):
		_send(-aim, 0.0, _steps[Upgrade.Kind.BEHIND].force)


## 무당의 기본 공격. 방울을 흔들면 귀신들 머리 위로 벼락이 떨어진다.
func call_heaven() -> void:
	_rite.pitch_scale = randf_range(0.95, 1.06)
	_rite.play()
	var near: Array[Vector2] = seek_many.call(global_position, RITE_NEAR, Heaven.REACH)
	var step := step_of(&"heaven")
	heaven.call_down(global_position, step.count, damage * step.force, step.size, near)


## 어떤 직업인가. 무당은 천벌을 손으로 부른다.
func suit(job: Job) -> void:
	heaven.by_hand = job.weapon == Job.Weapon.HEAVEN


func can_throw() -> bool:
	return _until_hand <= 0.0


## 손으로 한 장 던진다.
func throw_by_hand(from: Vector2, toward: Vector2) -> void:
	_until_hand = HAND_EVERY / stats.of(Stats.Kind.PACE)
	talismans.throw(from, toward, damage * stats.of(Stats.Kind.POWER), stats.of(Stats.Kind.SIZE), Strike.next_swing())


## 저절로 움직이는 무기들을 돌본다.
func tend(delta: float) -> void:
	if resting:
		return
	talismans.tend(global_position, damage, delta)
	spin(delta)
	if seek_any.is_valid():
		heaven.tend(global_position, damage, delta)
		totems.tend(global_position, damage, delta)
		tigers.tend(global_position, damage, delta)
		pools.tend(global_position, damage, delta)
	if not (bell.step or fan.step) or not seek_many.is_valid():
		return
	var near: Array[Vector2] = seek_many.call(global_position, 1, maxf(bell.reach(), fan.reach()))
	var target := global_position if near.is_empty() else near[0]      # 귀신이 없어도 다음 때는 다가온다
	bell.tend(global_position, target, damage, delta)
	fan.tend(global_position, target, damage, delta)


## 맞아서 휘청이는 동안에도 둘레를 도는 칼은 멈추지 않는다.
func spin(delta: float) -> void:
	knives.turn(global_position, damage, delta * stats.of(Stats.Kind.PACE))


## 쓰러졌거나 이겼다. 더는 베지 않고, 둘레를 돌던 칼도 떠 있던 방울과 부채도 사라진다.
func rest() -> void:
	resting = true
	knives.drop()
	bell.hide()
	fan.hide()


## 한 단계를 익힌다.
func learn(kind: Upgrade.Kind, step: GrowthStep) -> void:
	_steps[kind] = step
	_hand_over(kind)


## 능력치가 올랐다. 이미 익힌 무구에도 바로 보탠다.
func _on_stats_changed(_kind: Stats.Kind) -> void:
	for kind in _steps:
		_hand_over(kind)


## 무구는 그 단계의 세기에 능력치를 더한 것을 통째로 물려받는다.
func _hand_over(kind: Upgrade.Kind) -> void:
	var step := stats.onto(_steps[kind])
	match kind:
		Upgrade.Kind.TALISMANS:
			talismans.step = step
		Upgrade.Kind.BELL:
			bell.learn(global_position, step)
		Upgrade.Kind.FAN:
			fan.learn(global_position, step)
		Upgrade.Kind.HEAVEN:
			heaven.step = step
		Upgrade.Kind.KNIVES:
			knives.learn(step)
		Upgrade.Kind.TOTEM:
			totems.step = step
		Upgrade.Kind.TIGER:
			tigers.step = step
		Upgrade.Kind.POOL:
			pools.step = step


func _send(aim: Vector2, push: float, force: float) -> SwordWave:
	var step := step_of(&"sword")
	var wave := _waves[_next_wave]
	_next_wave = (_next_wave + 1) % WAVES_KEPT
	wave.damage = damage * step.force * force
	wave.swing = swing
	wave.fly(global_position + CHEST + aim * HAND, aim, push, step.size)
	return wave
