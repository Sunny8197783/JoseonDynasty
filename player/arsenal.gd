class_name Arsenal
extends Node2D
## 주인공이 쓰는 공격들(검기와 부적)과 그 세기. 강화를 고르면 여기 수치가 오른다.

const WAVES_KEPT := 22
const TALISMANS_KEPT := 10
## 검기 여러 줄기가 벌어지는 각도
const FAN := 0.38
const HAND := 50.0
const CHEST := Vector2(0, -36)

@export var ink: InkMarks
@export var slash_every := 1.0
@export var damage := 9.0
## 부적이 저절로 날아가는 간격과 노리는 거리
@export var talisman_every := 1.5
@export var talisman_reach := 430.0

## 지금 귀신을 벨 수 있는 것들
var strikes: Array[Strike] = []
## (자리, 개수, 거리)를 넣으면 가까운 귀신들의 자리를 돌려주는 함수
var seek_many := Callable()

var _wave_count := 1
var _wave_size := 1.0
var _behind := false
var _talisman_count := 0
var _until_talisman := 0.0
var _waves: Array[SwordWave] = []
var _talismans: Array[Talisman] = []
var _next_wave := 0
var _next_talisman := 0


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


## 벤다. push는 달리던 속도만큼 검기가 더 빨리 나가게 한다.
func slash(aim: Vector2, push: float) -> void:
	for i in _wave_count:
		_send(aim.rotated((i - (_wave_count - 1) * 0.5) * FAN), push)
	if _behind:
		_send(-aim, 0.0)


func throw(from: Vector2, toward: Vector2) -> void:
	var talisman := _talismans[_next_talisman]
	_next_talisman = (_next_talisman + 1) % TALISMANS_KEPT
	talisman.damage = damage
	talisman.fly(from, toward)


## 저절로 나는 부적. 가까운 귀신들에게 한 장씩 나눠 던진다.
func tend(delta: float) -> void:
	_until_talisman -= delta
	if _talisman_count == 0 or _until_talisman > 0.0 or not seek_many.is_valid():
		return
	var marks: Array[Vector2] = seek_many.call(global_position, _talisman_count, talisman_reach)
	if marks.is_empty():
		return
	_until_talisman = talisman_every
	for i in _talisman_count:
		var way := global_position.direction_to(marks[i % marks.size()])
		@warning_ignore("integer_division")
		var extra := i / marks.size()      # 귀신보다 부적이 많으면 나란히 던진다
		var aside := way.orthogonal() * 12.0 * extra * (1.0 if i % 2 else -1.0)
		throw(global_position + CHEST + way * 30.0 + aside, way)


## 주인공의 무기에 드는 강화면 익힌다.
func learn(upgrade: Upgrade) -> void:
	match upgrade.kind:
		Upgrade.Kind.MORE_WAVES:
			_wave_count += int(upgrade.amount)
		Upgrade.Kind.BIG_WAVE:
			_wave_size *= upgrade.amount
			damage += upgrade.damage
		Upgrade.Kind.FAST_BLADE:
			slash_every *= upgrade.amount
		Upgrade.Kind.BEHIND:
			_behind = true
		Upgrade.Kind.TALISMANS:
			_talisman_count += int(upgrade.amount)
			_until_talisman = 0.0


func _send(aim: Vector2, push: float) -> void:
	var wave := _waves[_next_wave]
	_next_wave = (_next_wave + 1) % WAVES_KEPT
	wave.damage = damage
	wave.fly(global_position + CHEST + aim * HAND, aim, push, _wave_size)
