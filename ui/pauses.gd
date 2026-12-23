class_name Pauses
extends Node
## 싸움을 멈추고 보일 것들의 차례를 정한다. 레벨이 오르면 카드를, 무기가 무르익었으면 그 대신 비급 두 장을 펼치고, 깨달으면 이름을 새긴다.

## 밀린 것을 모두 보고 싸움으로 돌아간다.
signal settled

## 한 번에 펼치는 카드 수와, 고르고 돌아온 뒤 맞지 않는 시간
const OFFER := 3
const SHELTER := 0.9

@export var cards: Cards
@export var scrolls: Scrolls
@export var cut_in: CutIn
## 카드 제목과 겹치지 않게 감출 것들
@export var behind: Array[CanvasItem] = []
## 싸우는 동안의 표시 모두. 비급은 카드보다 커서 목숨과 무기 칸까지 닿으므로, 펼친 동안 통째로 감춘다.
@export var marks: CanvasItem

var player: Player
var ghosts: GhostPack
var growth: Growth
var awakenings: Awakenings
## 켜 두면 싸움을 멈추지 않고 쌓아 둔다(보스가 쓰러지는 모습을 보는 동안).
var savoring := false
## 판이 끝나면 더 펼치지 않는다.
var over := false

var _levels := 0
## 아직 이름을 새기지 않은 깨달음
var _woken: Awakening
var _known := false
## 지금 펼친 비급의 무기
var _path: WeaponPath
## 레벨업을 기다리지 않고 무르익은 비급을 모두 펼치는 중인가
var _hurrying := false


func _ready() -> void:
	cards.chosen.connect(_on_chosen)
	cards.shuffled.connect(func() -> void: cards.open(growth.offer(OFFER), growth.taken))
	scrolls.chosen.connect(_on_way_chosen)
	cut_in.finished.connect(_go_on)


## 레벨이 올랐거나 보스가 카드를 남겼다.
func add_card() -> void:
	if over:
		return
	_levels += 1
	next()


## 마지막 보스를 만나기 전에 밀린 카드와 비급을 모두 보인다. 보일 것이 없으면 바로 settled
func hurry() -> void:
	_hurrying = true
	savoring = false
	next()
	if not get_tree().paused:
		_hurrying = false
		settled.emit()


## 보일 것이 밀려 있으면 싸움을 멈추고 하나를 보인다. 깨달음이 카드보다 먼저다.
func next() -> void:
	if over or savoring or get_tree().paused:
		return
	var ripe := awakenings.ripe()
	if _woken:
		cut_in.play(_woken.title, _woken.line.replace("\n", " "), _known)
		_woken = null
	elif not ripe.is_empty() and (_levels > 0 or _hurrying):
		_path = ripe[0]
		_stop()
		marks.hide()
		scrolls.show_ways(_path)
	elif _levels > 0:
		var offer := growth.offer(OFFER)
		if offer.is_empty():      # 다 익혔다
			_levels = 0
			return
		_stop()
		cards.open(offer, growth.taken)


func _stop() -> void:
	Halt.hold(get_tree(), &"cards")
	for what in behind:
		what.hide()


func _on_chosen(upgrade: Upgrade) -> void:
	Halt.release(get_tree(), &"cards")
	growth.learn(upgrade)
	_levels -= 1
	_go_on()


## 비급 한 장을 골랐다. 레벨업 한 번의 몫을 쓴다.
func _on_way_chosen(scroll: Upgrade) -> void:
	Halt.release(get_tree(), &"cards")
	marks.show()
	_levels = maxi(_levels - 1, 0)
	_woken = _path.way(scroll.id)
	_known = Save.level_of(&"awakening", scroll.id) > 0
	if not _known:      # 연출이 나오기 전에 밤이 끝나도 도감에 남는다
		Save.raise(&"awakening", scroll.id)
	awakenings.wake(_path, _woken)
	_go_on()


## 하나를 다 봤다. 밀린 것이 없으면 싸움으로 돌아간다.
func _go_on() -> void:
	next()
	if get_tree().paused:
		return
	for what in behind:
		what.show()
	player.shelter(SHELTER)
	ghosts.burst()
	_hurrying = false
	settled.emit()


## 카드나 비급을 고를 차례인가
func choosing() -> bool:
	return cards.waiting() or scrolls.waiting()
