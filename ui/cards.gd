class_name Cards
extends Control
## 레벨이 오르면 펼쳐지는 족자들. 마우스로 누르거나, 좌우로 고르고 스페이스를 누른다.

signal chosen(upgrade: Upgrade)

const GAP := 30.0
const STAGGER := 0.07
## 달리며 누르던 키로 잘못 고르지 않게 처음 잠깐은 받지 않는다.
const DEAF_SECONDS := 0.5

var _offer: Array[Upgrade] = []
var _at := -1
var _deaf := 0.0
var _taken := false

@onready var _cards: Array[Card] = [$One, $Two, $Three]
@onready var _open_sound: AudioStreamPlayer = $OpenSound
@onready var _take_sound: AudioStreamPlayer = $TakeSound


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	for i in _cards.size():
		_cards[i].pointed.connect(_point.bind(i))
		_cards[i].pressed.connect(_press.bind(i))


func open(offer: Array[Upgrade], taken: Dictionary[Upgrade, int]) -> void:
	_offer = offer
	_taken = false
	_deaf = DEAF_SECONDS
	_at = -1
	var step := _cards[0].size.x + GAP
	var left := (size.x - step * offer.size() + GAP) * 0.5
	for i in _cards.size():
		_cards[i].hide()
		if i < offer.size():
			_cards[i].unroll(offer[i], taken.get(offer[i], 0), Vector2(left + step * i, (size.y - _cards[i].size.y) * 0.5 + 24.0), i * STAGGER)
	modulate.a = 0.0
	show()
	create_tween().set_ignore_time_scale().tween_property(self, "modulate:a", 1.0, 0.12)
	_open_sound.play()


## 지금 고를 수 있는가
func waiting() -> bool:
	return visible and not _taken and _deaf <= 0.0


func _process(delta: float) -> void:
	if not visible or _deaf <= 0.0:
		return
	_deaf -= delta / Engine.time_scale
	if _deaf <= 0.0:      # 펼쳐지는 동안 마우스가 이미 올라와 있었으면 그 카드를 짚는다
		for i in _offer.size():
			if _cards[i].get_global_rect().has_point(get_global_mouse_position()):
				_point(i)


func _unhandled_key_input(event: InputEvent) -> void:
	if not waiting() or event.is_echo() or not event.is_pressed():
		return
	if event.is_action(&"left"):
		_point(posmod(_at - 1, _offer.size()) if _at >= 0 else 0)
	elif event.is_action(&"right"):
		_point((_at + 1) % _offer.size())
	elif event.is_action(&"choose"):
		if _at < 0:
			_point(0)      # 아직 고르지 않았으면 먼저 짚어만 준다
		else:
			_press(_at)
	else:
		return
	get_viewport().set_input_as_handled()


func _point(i: int) -> void:
	if not waiting() or i == _at:
		return
	_at = i
	for k in _offer.size():
		_cards[k].stand_out(k == i)


func _press(i: int) -> void:
	if not waiting():
		return
	_taken = true
	_take_sound.play()
	for k in _offer.size():
		if k != i:
			_cards[k].roll_up()
	await _cards[i].take()
	hide()
	chosen.emit(_offer[i])
