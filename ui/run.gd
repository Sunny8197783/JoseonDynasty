class_name Run
extends CanvasLayer
## 한 판의 처음과 끝, 그리고 싸우는 동안의 화면 표시. 멈추고 고르는 것은 Pauses가, 끝난 뒤의 화면은 Results가 맡는다.

## 판이 끝났다(쓰러졌거나 새벽을 봤다).
signal ended
## 먹이 다 덮였다. 이제 다시 불러오면 된다. home이면 메인 화면으로, 아니면 한 판 더
signal left(home: bool)

## 보스가 쓰러지는 모습을 다 본 뒤에 카드를 펼친다.
const SAVOR := 1.6
## 조작 안내가 떠 있는 시간
const HINT_SECONDS := 7.0
## 싸움터에서 알리는 말이 뜨는 높이(화면에 대한 비율)
const LAIR_WORDS := 0.47

## 조작 안내는 게임을 켜고 첫 판에만 보인다.
static var _hint_seen := false

@export var player: Player
@export var ghosts: GhostPack
@export var camera: FollowCamera
@export var growth: Growth
@export var souls: Souls
@export var night: Night
@export var awakenings: Awakenings

var _begun := false
var _over := false
var _shown_second := -1
var _shown_felled := -1

@onready var pauses: Pauses = $Pauses
@onready var results: Results = $Results
@onready var _veil: InkVeil = $Veil
@onready var _hud: Control = $Hud
@onready var _portrait: TextureRect = $Hud/Portrait
@onready var _life: LifeBar = $Hud/Life
@onready var _time: Label = $Hud/Time
@onready var _felled: Label = $Hud/Felled
@onready var _line: GrowthBar = $Hud/Growth
@onready var _level: Label = $Hud/Level
@onready var _hint: Label = $Hint
@onready var _warning: Warning = $Hud/Warning
@onready var _boss_bar: BossBar = $Hud/Boss


func _ready() -> void:
	_life.fill(player.health.most, player.health.left)
	player.health.lost.connect(_on_lost)
	player.health.mended.connect(_on_mended)
	player.health.grew.connect(_life.fill)
	player.health.emptied.connect(_on_emptied)
	growth.gained.connect(func(filled: float) -> void: _line.fill(growth.level, filled))
	growth.leveled.connect(_on_leveled)
	($Hud/Relics as RelicMarks).growth = growth
	($Hud/Relics as RelicMarks).awakenings = awakenings
	pauses.player = player
	pauses.ghosts = ghosts
	pauses.growth = growth
	pauses.awakenings = awakenings
	results.night = night
	results.ghosts = ghosts
	results.growth = growth
	results.awakenings = awakenings
	results.camera = camera
	results.chosen.connect(leave)
	night.warned.connect(_warning.tell)
	night.dawned.connect(_on_dawned)
	ghosts.boss_came.connect(_boss_bar.watch)
	ghosts.boss_came.connect(_hint.hide.unbind(1))      # 보스의 막대와 겹치지 않게
	ghosts.boss_fell.connect(_on_boss_fell)
	_hud.modulate.a = 0.0
	_hint.hide()


## 판을 시작한다. 이미 화면이 열려 있으면 그대로 이어서 시작한다.
func begin() -> void:
	_begun = true
	_portrait.texture = player.job.face
	pauses.cards.job = player.job.id
	pauses.scrolls.job = player.job.id
	_life.fill(player.health.most, player.health.left)      # 시작하기 직전에 목숨이 늘었을 수 있다
	_hint.visible = not _hint_seen
	_hint_seen = true
	for shown: CanvasItem in [_hud, _hint]:      # 먹이 걷힌 뒤에 나타난다
		shown.modulate.a = 0.0
		_fade(shown, 1.0, 0.4, 0.7)
	get_tree().create_timer(HINT_SECONDS, false).timeout.connect(_fade.bind(_hint, 0.0, 0.8))
	if not _veil.opened:
		uncover()


## 덮인 먹을 걷는다.
func uncover() -> void:
	_veil.put.call_deferred(get_viewport().get_visible_rect().size * 0.5)
	_veil.open()


## 싸우는 동안의 표시를 감추거나 다시 보인다(두억시니가 나타나는 장면).
func show_marks(yes: bool, seconds: float, after := 0.0) -> void:
	_fade(_hud, float(yes), seconds, after)


## 어두운 싸움터에 맞춰, 글씨 밑에 깐 종이를 잿빛으로 가라앉힌다. 싸움터에는 시계가 없으니 그 종이는 걷는다.
## 알리는 말은 두억시니가 선 위쪽을 비켜 아래에 뜬다.
func dim_paper(tint: Color) -> void:
	for spot: CanvasItem in [$Hud/PaperLeft, $Hud/PaperCount]:
		spot.modulate = tint
	$Hud/PaperTime.hide()
	var tall := _warning.size.y
	_warning.anchor_top = LAIR_WORDS
	_warning.anchor_bottom = LAIR_WORDS
	_warning.offset_top = 0.0
	_warning.offset_bottom = tall


## 판이 시작됐는가
func begun() -> bool:
	return _begun


## 한창 싸우는 중인가. 이때만 멈출 수 있다.
func live() -> bool:
	return _begun and not _over and not get_tree().paused


## 먹으로 덮고 이 판을 떠난다.
func leave(home: bool) -> void:
	await _veil.shut(night.over or not _over)
	left.emit(home)


func _process(_delta: float) -> void:
	if _over:
		_veil.put(_player_on_screen())
	var time_left := ceili(night.left())
	if time_left != _shown_second:
		_shown_second = time_left
		_time.text = "" if night.lasting else "새벽까지  " + Results.clock(time_left)
	if ghosts.felled != _shown_felled:
		_shown_felled = ghosts.felled
		_felled.text = str(_shown_felled)


## 레벨이 올랐다. 싸움을 멈추고 카드를 펼친다.
func _on_leveled(level: int) -> void:
	_level.text = "레벨 %d" % level
	_hint.hide()      # 카드 아래의 안내와 겹치지 않게
	pauses.add_card()


## 도중에 만난 보스는 카드 한 장과 목숨 한 획을 남긴다. 마지막 보스는 밤을 끝낸다.
func _on_boss_fell(kind: GhostData, _at: Vector2) -> void:
	if kind.rank == GhostData.Rank.LAST:
		return
	pauses.savoring = true
	player.health.mend()
	await get_tree().create_timer(SAVOR, false).timeout
	pauses.savoring = false
	pauses.add_card()


## 카드를 고를 차례인가
func choosing() -> bool:
	return pauses.choosing()


## 다시 시작할 수 있는가
func waiting() -> bool:
	return results.waiting()


func _on_lost(life_left: int) -> void:
	_life.lose(life_left)
	var shake := create_tween()      # 얼굴이 움찔한다
	for turn: float in [-0.16, 0.12, -0.06, 0.0]:
		shake.tween_property(_portrait, "rotation", turn, 0.06)
	if life_left > 0:
		_veil.put(get_viewport().get_visible_rect().size * 0.5)
		_veil.wince(life_left == 1)


func _on_mended(life_left: int) -> void:
	_life.mend(life_left)
	_veil.calm()


func _on_emptied() -> void:
	_finish()
	_fade(_hint, 0.0, 0.3)
	results.fall()


## 새벽이 왔다.
func _on_dawned() -> void:
	_finish()
	souls.fade_away()
	results.win()


func _finish() -> void:
	_over = true
	pauses.over = true
	ended.emit()
	_fade(_hud, 0.0, 0.5, 0.0 if night.over else Results.VEIL_AFTER)


func _player_on_screen() -> Vector2:
	return player.get_global_transform_with_canvas() * Vector2(0, -18)


func _fade(what: CanvasItem, to: float, how_long: float, after := 0.0) -> void:
	create_tween().set_ignore_time_scale().tween_property(what, "modulate:a", to, how_long).set_delay(after)
