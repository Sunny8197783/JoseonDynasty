class_name Main
extends Node2D
## 게임의 뼈대. 고른 스테이지를 차리고, 메인 화면을 보일지 바로 판을 시작할지 정하고, 판이 끝나면 기록한다.

## 다시 불러올 때 메인 화면을 건너뛰는가(한 판 더)
static var _again := false
## 게임을 켜고 첫 장면(먹 한 방울)을 이미 봤는가
static var _greeted := false

@export var stages: StageBook
@export var jobs: JobBook
@export var trainings: TrainingBook

var _stage: Stage
## 이번 밤의 새벽을 이미 적었는가
var _dawned := false

@onready var _player: Player = $Player
@onready var _night: Night = $Night
@onready var _ghosts: GhostPack = $Ghosts
@onready var _pay: Pay = $Pay
@onready var _tally: GhostTally = $Tally
@onready var _run: Run = $Run
@onready var _pause: Pause = $Pause
@onready var _menu: MainMenu = $Menu
@onready var _intro: Intro = $Intro


## 아이들이 준비되기 전에 스테이지를 끼운다.
func _enter_tree() -> void:
	Controls.register()
	if _testing():
		Save.path = "user://test_%s.json" % "_".join(OS.get_cmdline_user_args()).validate_filename()      # 진짜 기록을 건드리지 않고, 시험끼리도 섞이지 않게
	Settings.take_up()
	_stage = stages.chosen()
	($Arena as Arena).size = _stage.size
	($Player as Player).position = _stage.size * 0.5
	($Player as Player).job = jobs.chosen()
	($Ghosts as GhostPack).kind = _stage.ghost
	($Night as Night).plan = _stage.plan


func _ready() -> void:
	_run.ended.connect(_record)
	_run.ended.connect(_settle)
	_pause.opened.connect(_record)
	_run.left.connect(_reload)
	_pause.left.connect(_settle)
	_pause.left.connect(func() -> void: MainMenu.news = _pay.coins)      # 결과 화면을 거치지 않으니 메뉴에서 알린다
	_pause.left.connect(_run.leave.bind(true))
	_run.results.pay = _pay
	_run.results.last = $LastNight
	_pause.mind_focus = not _testing()
	_menu.opened.connect(_begin)
	_menu.quit_asked.connect(get_tree().quit)
	_menu.reload_asked.connect(_run.leave.bind(true))
	_menu.job_asked.connect(_player.suit)
	_ghosts.boss_came.connect(_meet_boss)
	if _greeted or _skips_menu():
		_intro.queue_free()
	else:
		_greeted = true
		_intro.play()
	if _skips_menu():
		_menu.queue_free()
		_begin()
	else:
		_hold(true)
		_menu.open(_stage)
		_run.uncover()


## 한 판 더 할 때와 판만 보는 자동 시험에서는 바로 시작한다.
func _skips_menu() -> bool:
	if _again:
		return true
	return _testing() and not OS.get_cmdline_user_args().has("menu")


func _testing() -> bool:
	return not OS.get_cmdline_user_args().is_empty()


## 판을 시작하는 길은 이 하나뿐이다. 메뉴에서 산 것은 _run.begin()보다 먼저 여기서 주인공에게 준다.
func _begin() -> void:
	Save.begin_night(_stage.id)
	trainings.give(_player)
	_hold(false)
	_run.begin()
	($Music as NightMusic).begin()


## 메인 화면이 떠 있는 동안 밤과 귀신과 주인공을 세워 둔다.
func _hold(yes: bool) -> void:
	for waiting: Node in [_night, _ghosts, $Awakenings, $LastNight]:
		waiting.process_mode = PROCESS_MODE_DISABLED if yes else PROCESS_MODE_INHERIT
	_player.set_physics_process(not yes)


## 보스를 한 번 만나면 다음부터 귀신 정보에 이름이 드러난다.
func _meet_boss(boss: Ghost) -> void:
	if Save.level_of(&"met", boss.data.id) == 0:
		Save.raise(&"met", boss.data.id)


## 멈출 때, 끝났을 때, 창을 닫을 때마다 여기까지 버틴 시간을 적는다.
func _record() -> void:
	Save.keep_time(_stage.id, _night.seconds)
	if not _dawned and (_night.over or ($LastNight as LastNight).won()):      # 여러 번 불려도 새벽은 하룻밤에 한 번만 센다
		_dawned = true
		Save.add_dawn(_stage.id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _run.begun():
		_record()
		_settle()


## 밤이 어떻게 끝나든 엽전 삯을 한 번 받고, 쓰러뜨린 귀신을 도감에 적는다.
func _settle() -> void:
	_pay.settle(not Save.part("purse").has("coins"))      # 아직 한 번도 삯을 받지 않았으면 첫 밤이다
	_tally.keep()


## 판을 새로 차린다. 메인 화면으로 갈 때는 제목을 건너뛰고 두루마리를 편다. 어느 장인지 정한 것이 없으면 스테이지 장
func _reload(home: bool) -> void:
	_again = not home
	if home and not MainMenu.landing:
		MainMenu.landing = &"stage"
	Halt.clear(get_tree())
	get_tree().reload_current_scene()
