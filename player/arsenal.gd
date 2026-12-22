class_name Arsenal
extends Node2D
## 주인공이 쓰는 공격들과 그 세기. 강화를 고르면 여기 수치가 오른다.
## 검기, 부적, 방울, 부채는 주인공에게서 나가고, 신칼은 둘레를 돌고, 천벌은 하늘에서, 장승은 땅에, 호랑이는 화면 밖에서 온다.

## 무거운 것이 떨어져 바닥이 울렸다. strength는 0~1
signal pounded(strength: float)


const WAVES_KEPT := 22
const TALISMANS_KEPT := 10
## 옆 검기가 벌어지는 각도
const FAN := 0.38
const HAND := 50.0
const CHEST := Vector2(0, -36)
## 무당이 방울을 한 번 흔들 때 떨어지는 벼락의 수와 세기
const RITE_BOLTS := 3
const RITE_FORCE := 1.15
## 그 가운데 가까운 귀신부터 치는 벼락. 나머지는 멀리 흩어져 떨어진다.
const RITE_NEAR := 3
## 손으로 부적을 던지고 다시 던질 때까지(초). 연달아 눌러 기본 공격보다 훨씬 세지는 것을 막는다.
const HAND_EVERY := 0.9

@export var ink: InkMarks
## 기본 공격의 간격(초)과 피해. 무기마다 단계의 세기를 이 피해에 곱한다.
@export var pace := 1.0
@export var damage := 9.0
## 부적이 저절로 노리는 거리
@export var talisman_reach := 430.0

## 지금 귀신을 벨 수 있는 것들
var strikes: Array[Strike] = []
## (자리, 개수, 거리)를 넣으면 가까운 귀신들의 자리를 돌려주는 함수
var seek_many := Callable()
## (자리, 거리)를 넣으면 그 안의 귀신들 자리를 뒤섞어 돌려주는 함수
var seek_any := Callable():
	set(way):
		seek_any = way
		for weapon: Node2D in [_heaven, _totems, _tigers]:
			weapon.seek_any = way
## 보스의 자리를 돌려주는 함수. 없으면 INF
var seek_boss := Callable():
	set(way):
		seek_boss = way
		_totems.seek_boss = way

## 지금까지 익힌 단계. 익히지 않은 것은 없다.
var _steps: Dictionary[Upgrade.Kind, GrowthStep] = {}
var _plain := GrowthStep.new()
var _side := 1.0
var _until_talisman := 0.0
var _until_hand := 0.0
var _waves: Array[SwordWave] = []
var _talismans: Array[Talisman] = []
var _next_wave := 0
var _next_talisman := 0
var _bell := Bell.new()
var _fan := Fan.new()
var _heaven := Heaven.new()
var _knives := Knives.new()
var _totems := Totems.new()
var _tigers := Tigers.new()
var _rite := AudioStreamPlayer.new()


func _ready() -> void:
	for i in WAVES_KEPT:
		var wave := SwordWave.new()
		wave.ink = ink
		add_child(wave)
		_waves.append(wave)
		strikes.append(wave)
	var first: Talisman = $Talisman
	for i in TALISMANS_KEPT:
		var talisman: Talisman = first
		if i > 0:
			talisman = first.duplicate()
			add_child(talisman)
		_talismans.append(talisman)
		strikes.append(talisman)
	add_child(_bell)
	add_child(_fan)
	strikes.append(_bell.ring)
	strikes.append(_fan.gust)
	for weapon: Node2D in [_heaven, _knives, _totems, _tigers]:
		add_child(weapon)
	_totems.use(ink)
	_tigers.use(ink)
	_totems.pounded.connect(pounded.emit)
	for more: Array in [_heaven.bolts, _knives.blades, _totems.posts, _tigers.pack]:
		strikes.append_array(more)
	_rite.stream = preload("res://player/sound/rite.wav")
	_rite.volume_db = -13.0
	add_child(_rite)


func _physics_process(delta: float) -> void:
	_until_hand -= delta
	_bell.drift(global_position, delta)
	_fan.drift(global_position, delta)


## 기본 공격을 다시 할 때까지의 간격(초)
func slash_every() -> float:
	return pace * _of(Upgrade.Kind.FAST_BLADE).every * (_of(Upgrade.Kind.HEAVEN).every if _heaven.by_hand else 1.0)


## 벤다. 가운데 검기는 늘 겨눈 귀신에게 가고, 옆 검기는 좌우로 번갈아 벌어진다.
## push는 달리던 속도만큼 검기가 더 빨리 나가게 한다.
func slash(aim: Vector2, push: float) -> void:
	_send(aim, push, 1.0)
	_side = -_side
	if _steps.has(Upgrade.Kind.MORE_WAVES):
		var beside := _steps[Upgrade.Kind.MORE_WAVES]
		for i in beside.count:
			@warning_ignore("integer_division")
			_send(aim.rotated(FAN * _side * (i / 2 + 1) * (-1.0 if i % 2 else 1.0)), push, beside.force)
	if _steps.has(Upgrade.Kind.BEHIND):
		_send(-aim, 0.0, _steps[Upgrade.Kind.BEHIND].force)


## 익힌 단계의 세기. 아직 익히지 않았으면 모두 1
func _of(kind: Upgrade.Kind) -> GrowthStep:
	return _steps.get(kind, _plain)


## 무당의 기본 공격. 방울을 흔들면 귀신들 머리 위로 벼락이 떨어진다.
func call_heaven() -> void:
	_rite.pitch_scale = randf_range(0.95, 1.06)
	_rite.play()
	var near: Array[Vector2] = seek_many.call(global_position, RITE_NEAR, Heaven.REACH)
	var big := _of(Upgrade.Kind.BIG_WAVE)
	var more := _heaven.step.count if _heaven.step else 0
	_heaven.call_down(global_position, RITE_BOLTS + more, damage * RITE_FORCE * big.force * _of(Upgrade.Kind.HEAVEN).force, big.size, near)


## 어떤 직업인가. 무당은 천벌을 손으로 부른다.
func suit(job: Job) -> void:
	_heaven.by_hand = job.weapon == Job.Weapon.HEAVEN


func can_throw() -> bool:
	return _until_hand <= 0.0


## 손으로 한 장 던진다.
func throw_by_hand(from: Vector2, toward: Vector2) -> void:
	_until_hand = HAND_EVERY
	throw(from, toward)


func throw(from: Vector2, toward: Vector2, force := 1.0) -> void:
	var talisman := _talismans[_next_talisman]
	_next_talisman = (_next_talisman + 1) % TALISMANS_KEPT
	talisman.damage = damage * force
	talisman.fly(from, toward)


## 저절로 움직이는 무기들을 돌본다.
func tend(delta: float) -> void:
	_tend_talismans(delta)
	spin(delta)
	if seek_any.is_valid():
		_heaven.tend(global_position, damage, delta)
		_totems.tend(global_position, damage, delta)
		_tigers.tend(global_position, damage, delta)
	if not (_bell.step or _fan.step) or not seek_many.is_valid():
		return
	var near: Array[Vector2] = seek_many.call(global_position, 1, maxf(_bell.reach(), _fan.reach()))
	var target := global_position if near.is_empty() else near[0]      # 귀신이 없어도 다음 때는 다가온다
	_bell.tend(global_position, target, damage, delta)
	_fan.tend(global_position, target, damage, delta)


## 맞아서 휘청이는 동안에도 둘레를 도는 칼은 멈추지 않는다.
func spin(delta: float) -> void:
	_knives.turn(global_position, damage, delta)


## 쓰러졌다. 둘레를 돌던 칼도 사라진다.
func rest() -> void:
	_knives.drop()


## 가까운 귀신들에게 부적을 한 장씩 나눠 던진다.
func _tend_talismans(delta: float) -> void:
	_until_talisman -= delta
	if _until_talisman > 0.0 or not _steps.has(Upgrade.Kind.TALISMANS) or not seek_many.is_valid():
		return
	var step := _steps[Upgrade.Kind.TALISMANS]
	var marks: Array[Vector2] = seek_many.call(global_position, step.count, talisman_reach)
	if marks.is_empty():
		return
	_until_talisman = step.every
	for i in step.count:
		var way := global_position.direction_to(marks[i % marks.size()])
		@warning_ignore("integer_division")
		var extra := i / marks.size()      # 귀신보다 부적이 많으면 나란히 던진다
		var aside := way.orthogonal() * 12.0 * extra * (1.0 if i % 2 else -1.0)
		throw(global_position + CHEST + way * 30.0 + aside, way, step.force)


## 한 단계를 익힌다. 무기는 그 단계의 세기를 통째로 물려받는다.
func learn(kind: Upgrade.Kind, step: GrowthStep) -> void:
	_steps[kind] = step
	match kind:
		Upgrade.Kind.TALISMANS:
			_until_talisman = 0.0
		Upgrade.Kind.BELL:
			_bell.learn(global_position, step)
		Upgrade.Kind.FAN:
			_fan.learn(global_position, step)
		Upgrade.Kind.HEAVEN:
			_heaven.step = step
		Upgrade.Kind.KNIVES:
			_knives.learn(step)
		Upgrade.Kind.TOTEM:
			_totems.step = step
		Upgrade.Kind.TIGER:
			_tigers.step = step


func _send(aim: Vector2, push: float, force: float) -> void:
	var big := _of(Upgrade.Kind.BIG_WAVE)
	var wave := _waves[_next_wave]
	_next_wave = (_next_wave + 1) % WAVES_KEPT
	wave.damage = damage * force * big.force
	wave.fly(global_position + CHEST + aim * HAND, aim, push, big.size)
