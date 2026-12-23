class_name Joy
extends Node
## 신명. 맞지 않고 이어 쓰러뜨리면 차오르고, 맞으면 3분의 1을 잃고, 한참 못 쓰러뜨리면 가라앉는다. 장단(NightMusic)이 이것을 따라 빨라진다.

## 다 찰 때까지 쓰러뜨리는 수
const KILLS := 66.0
const REST := 2.5
const COOL := 0.05
## 가장 빠른 장단에 들었다가 이 밑으로 떨어지면 다시 느려진다.
const FALL := 0.70

@export var player: Player
@export var ghosts: GhostPack

## 0~1
var level := 0.0
## 가장 빠른 장단인가
var rushing := false

var _since := 0.0
var _crowned := false


func _ready() -> void:
	ghosts.downed.connect(_on_downed)
	player.hurt.connect(func(_push: Vector2) -> void: _fill(level * 2.0 / 3.0))


func _physics_process(delta: float) -> void:
	_since += delta
	if _since > REST:
		_fill(level - COOL * delta)


## 신명을 깨달았다. 이제 새벽까지 가라앉지 않는다.
func crown() -> void:
	_crowned = true
	_fill(1.0)


func _on_downed(_ghost: Ghost, _strike: Strike) -> void:
	_since = 0.0
	_fill(level + 1.0 / KILLS)


func _fill(to: float) -> void:
	level = 1.0 if _crowned else clampf(to, 0.0, 1.0)
	if level >= 1.0:
		rushing = true
	elif level < FALL:
		rushing = false
