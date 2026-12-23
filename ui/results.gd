class_name Results
extends Node
## 판이 끝난 뒤의 화면. 쓰러지면 먹이 덮이고, 이기면 싸움터가 새벽 종이로 덮이고 해가 뜬다. 어느 쪽이든 결과와 받은 엽전을 적고 다음에 무엇을 할지 묻는다.

## 다음에 할 것을 골랐다. home이면 메인 화면, 아니면 한 판 더
signal chosen(home: bool)

## 쓰러지고 나서 먹이 덮이기까지, 글씨가 나오기까지의 시간
const VEIL_AFTER := 0.75
const WORDS_AFTER := 1.5
## 새벽이 온 뒤 종이빛이 번지기까지, 글씨가 나오기까지
const DAWN_AFTER := 0.5
const DAWN_WORDS_AFTER := 2.4
## 싸우며 누르던 키로 잘못 고르지 않게, 글씨가 나온 뒤 잠깐은 받지 않는다.
const DEAF_SECONDS := 0.6
## 줄마다 다음에 펼칠 장. 첫 줄은 메인 화면을 거치지 않는다.
const PAGES: Array[StringName] = [&"", &"training", &"stage"]

@export var veil: InkVeil
@export var ending: Control
@export var dawn: Control
@export var daybreak: Daybreak

var night: Night
var ghosts: GhostPack
var growth: Growth
var awakenings: Awakenings
var camera: FollowCamera
## 이번 밤의 엽전 삯과 마지막 싸움. Main이 끼운다.
var pay: Pay
var last: LastNight

var _can_leave := false


func _ready() -> void:
	for side in [ending, dawn]:
		side.hide()
		_board(side).picked.connect(_choose)


## 쓰러졌다.
func fall() -> void:
	camera.close_in(1.6)
	await get_tree().create_timer(VEIL_AFTER, true, false, true).timeout
	veil.close_around()
	await get_tree().create_timer(WORDS_AFTER - VEIL_AFTER, true, false, true).timeout
	_show(ending)


## 이겼다. 귀신이 스러지고, 새벽빛이 아래에서부터 번지며 산 너머로 해가 떠오른다.
func win() -> void:
	veil.calm()
	camera.close_in(2.2)
	await get_tree().create_timer(DAWN_AFTER, true, false, true).timeout
	daybreak.rise(growth.player.job)
	await get_tree().create_timer(DAWN_WORDS_AFTER - DAWN_AFTER, true, false, true).timeout
	_show(dawn)


## 결과를 다 보였고, 이제 고를 수 있는가
func waiting() -> bool:
	return _can_leave


static func clock(whole: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]


func _board(side: Control) -> ResultBoard:
	return side.get_node(^"Board")


func _unhandled_key_input(event: InputEvent) -> void:
	if _can_leave and event.is_action_pressed(&"escape"):
		get_viewport().set_input_as_handled()
		_choose(PAGES.find(&"stage"))


func _choose(index: int) -> void:
	if not _can_leave:
		return
	_can_leave = false
	var side := dawn if night.over else ending
	_board(side).list.awake = false
	create_tween().set_ignore_time_scale().tween_property(side, "modulate:a", 0.0, 0.2)
	MainMenu.landing = PAGES[index]
	chosen.emit(PAGES[index] != &"")


func _show(side: Control) -> void:
	_board(side).write(_facts(), pay.coins if pay else 0, pay.gift if pay else 0, _word_on_awakenings())
	side.modulate.a = 0.0
	side.show()
	create_tween().set_ignore_time_scale().tween_property(side, "modulate:a", 1.0, 0.45)
	await get_tree().create_timer(DEAF_SECONDS, true, false, true).timeout
	_can_leave = true
	_board(side).list.awake = true


## 이 밤의 기록 [이름, 값, 붉은가]
func _facts() -> Array[Array]:
	var facts: Array[Array] = [
		["버틴 시간", clock(int(night.seconds)), false],
		["쓰러뜨린 귀신", str(ghosts.felled), false],
		["레벨", str(growth.level), false],
	]
	if not last or not last.has_method(&"left_part"):
		return facts
	var left: float = last.call(&"left_part")
	if night.over and left <= 0.0:
		facts.push_front(["두억시니를 쓰러뜨렸다", "", false])
	elif night.lasting and not night.over:      # 두억시니에게 졌다
		facts.append(["두억시니의 남은 목숨", "%d%%" % ceili(left * 100.0), true])
	return facts


## 이 밤에 깨달은 것들. 하나도 없으면 가장 가까웠던 무기를 알려 준다.
func _word_on_awakenings() -> String:
	if not awakenings.chosen.is_empty():
		return "깨달음   " + "   ".join(awakenings.chosen.values().map(func(way: Awakening) -> String: return way.title))
	var near: WeaponPath = null
	for path in awakenings.parts:
		if not near or awakenings.parts[path] > awakenings.parts[near]:
			near = path
	return "%s 깨달음까지  %d%%" % [near.title, int(awakenings.parts[near] * 100.0)] if near else ""
