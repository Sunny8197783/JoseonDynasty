class_name MainMenu
extends CanvasLayer
## 메인 화면. 싸움터 위에 그대로 얹혀 있다. 제목에서 시작하기를 누르면 다섯 장짜리 두루마리(Pager)가 펼쳐지고,
## 거기서 싸우러 가면 화면을 베어 두 조각으로 가른 뒤 카메라가 물러나 그 자리에서 밤이 시작된다.

## 다 베었다. 이제 판을 시작해도 된다.
signal opened
signal quit_asked
## 스테이지를 바꿨다. 싸움터를 다시 차려야 한다.
signal reload_asked
## 서 있는 주인공에게 이 직업의 옷을 입힌다.
signal job_asked(job: Job)

## 베기를 이루는 때(초): 획이 다 그어질 때, 갈라지기 시작할 때, 끝날 때
const DRAWN := 0.09
const PART_AT := 0.16
const DONE := 0.95
## 갈라진 두 조각이 벌어지는 거리(픽셀)
const APART := 230.0
const SLOPE := -0.17
const BREATH := 1.1
## 장면을 꾸민 화면 크기. 귀신들은 여기서 잰 만큼 오른쪽 아래 끝에 붙어 다닌다.
const DRAWN_FOR := Vector2(1280, 720)
## 제목에서 주인공의 발이 놓이는 곳(화면의 몫)과, 두루마리 곁으로 옮겨 서는 시간
const HERO := Vector2(0.285, 0.955)
const WALK_SECONDS := 0.42

## 다음에 메인 화면이 열릴 때 제목을 건너뛰고 바로 펼칠 장. 비우면 제목부터
static var landing := &""
## 멈춤에서 떠나며 받은 엽전. 두루마리 위에 잠깐 알린다.
static var news := 0

@export var player: Player
@export var body: NinjaBody
@export var flash: IaiFlash
@export var camera: FollowCamera

var _cut: Tween
var _time := 0.0
var _look: ShaderMaterial
## 제목(0)에서 두루마리(1)로 넘어간 정도
var _walk := 0.0
var _step: Tween

@onready var panel: MenuPanel = $Page/Board/Panel
@onready var pager: Pager = $Page/Board/Pager
@onready var settings: MenuPanel = $Page/Board/Settings
@onready var _page: CanvasGroup = $Page
@onready var _title: Label = $Page/Board/Title
@onready var _hero: HeroName = $Page/Board/Hero
@onready var _mist: ColorRect = $Page/Board/Mist
## 묶음 안에서는 옅은 먹이 몇 단계로 뭉개진다. 그래서 보스의 그림자는 묶음 밖에 따로 둔다.
@onready var _shadow: Sprite2D = $Shadow
@onready var _shadow_home := _shadow.position
@onready var _ghosts: Array[Node] = $Page/Board/Ghosts.get_children()
@onready var _line: CutLine = $Line


func _ready() -> void:
	hide()
	set_process(false)
	_ghosts.append(_shadow)
	_look = _page.material
	panel.awake = false
	settings.awake = false
	settings.hide()
	(settings.get_node(^"Place") as Control).offset_left = 14.0      # 두루마리 위에서는 한가운데에 건다
	_mist.hide()
	panel.acted.connect(_on_acted)
	panel.covered.connect(func(yes: bool) -> void: _fade_ghosts(0.0 if yes else 1.0))
	settings.covered.connect(_on_settings)
	pager.asked.connect(_on_acted)
	pager.tried.connect(_try_on)
	pager.back.connect(_to_title)
	pager.hide()
	(pager.get_node(^"Back") as MenuRow).pressed.connect(_to_title)
	(pager.get_node(^"Settings") as MenuRow).pressed.connect(settings_open)


func open(_stage: Stage) -> void:
	show()
	set_process(true)
	_hero.job = player.job
	body.take(&"ready")
	body.face(true, true)
	get_viewport().size_changed.connect(_fit)
	_fit()
	if landing:
		_walk = 1.0
		for gone: CanvasItem in [panel, _title, $Page/Board/Ghosts, _shadow]:
			gone.hide()
		pager.unroll(landing, true)
		pager.purse.show_now(news)
		pager.awake = true
	else:
		panel.awake = true
		pager.warm_up()
	landing = &""
	news = 0
	_fit()


## 베는 중인가
func cutting() -> bool:
	return _cut != null


## 두루마리가 펼쳐져 있는가
func paging() -> bool:
	return pager.visible and pager.modulate.a > 0.0


## 두루마리 위에 설정을 편다.
func settings_open() -> void:
	pager.awake = false
	settings.show()
	settings.awake = true
	settings.pick(panel.on_escape)


func _on_settings(yes: bool) -> void:
	_mist.visible = yes
	if not yes:
		settings.awake = false
		settings.hide()
		pager.awake = true


func _fit() -> void:
	if _cut:
		return
	var view := get_viewport().get_visible_rect().size
	($Page/Board as Control).size = view      # 묶음 안에서는 화면 끝을 스스로 알지 못한다
	($Page/Board/Ghosts as Node2D).position = view - DRAWN_FOR
	_shadow.position = _shadow_home + view - DRAWN_FOR
	_look.set_shader_parameter(&"size", view)
	_line.from = Vector2(-60.0, view.y * 0.5 - SLOPE * view.x * 0.5)
	_line.to = Vector2(view.x + 60.0, view.y * 0.5 + SLOPE * view.x * 0.5)
	_look.set_shader_parameter(&"at", _line.from)
	_look.set_shader_parameter(&"along", _line.from.direction_to(_line.to))
	_hero.position = pager.hero_spot() + Vector2(-176.0, -506.0)
	_stand(_walk)


## 주인공이 제목 곁과 두루마리 곁 사이에 선다.
func _stand(walk: float) -> void:
	_walk = walk
	camera.look_close((HERO * get_viewport().get_visible_rect().size).lerp(pager.hero_spot(), walk))


func _process(delta: float) -> void:
	_time += delta
	_hero.modulate.a = pager.beside() if paging() else 0.0
	if not _cut:      # 종이가 다 덮는 장에서는 발밑 그림자가 종이 밖으로 비치지 않게 주인공을 감춘다
		player.modulate.a = lerpf(1.0, pager.beside(), _walk) if paging() else 1.0
	for i in _ghosts.size():      # 물 위에 뜬 듯 천천히 오르내린다
		_ghosts[i].offset.y = sin(_time * BREATH + i * 2.1) * 12.0


func _fade_ghosts(to: float) -> void:
	for faded: CanvasItem in [$Page/Board/Ghosts, _shadow]:
		create_tween().tween_property(faded, "modulate:a", to, 0.15)


func _on_acted(action: StringName) -> void:
	match action:
		&"pages":
			_to_pages()
		&"start":
			_slash()
		&"quit":
			quit_asked.emit()
		&"reload":
			panel.awake = false
			pager.awake = false
			reload_asked.emit()


## 제목이 걷히고 두루마리가 가운데에서 양쪽으로 펼쳐진다.
func _to_pages() -> void:
	panel.awake = false
	_move_over(1.0)
	pager.unroll(Pager.FIRST, false)
	pager.purse.show_now()
	_step.finished.connect(func() -> void: pager.awake = true)


func _to_title() -> void:
	if _step and _step.is_running():
		return
	pager.awake = false
	await pager.roll_up()
	pager.hide()
	_move_over(0.0)
	_step.finished.connect(func() -> void: panel.awake = true)


## 제목과 귀신들을 옅게 하고(1) 되돌리며(0), 주인공을 그쪽으로 옮긴다.
func _move_over(to: float) -> void:
	if _step:
		_step.kill()
	_step = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_step.tween_method(_stand, _walk, to, WALK_SECONDS)
	for gone: CanvasItem in [panel, _title, $Page/Board/Ghosts, _shadow]:
		gone.show()
		_step.tween_property(gone, "modulate:a", 1.0 - to, WALK_SECONDS * 0.6)
		if to > 0.0:
			_step.tween_callback(gone.hide).set_delay(WALK_SECONDS * 0.6)


func _try_on(job: Job) -> void:
	if job == _hero.job:
		return
	_hero.job = job
	job_asked.emit(job)
	body.squash(Vector2(0.86, 1.16))


## 주인공이 검을 뽑고, 흰 선이 화면을 가르고, 갈라진 조각이 미끄러져 사라진다. 펼쳐 둔 두루마리도 함께 베인다.
func _slash() -> void:
	panel.awake = false
	pager.awake = false
	_line.scatter()
	_line.show()
	body.take(&"strike")
	body.squash(Vector2(1.14, 0.94), -0.10)
	if player.job.weapon == Job.Weapon.SWORD:
		flash.cut()
	$Swing.play()
	_cut = create_tween().set_parallel()
	_line.thick = 1.0
	_cut.tween_property(_line, "reach", 1.0, DRAWN)
	_cut.tween_callback(_part).set_delay(PART_AT)
	_cut.tween_property(_line, "thick", 0.0, 0.34).set_delay(PART_AT)
	_cut.tween_property(_line, "burst", 1.0, DONE - PART_AT).set_delay(PART_AT)
	_cut.tween_method(_spread, 0.0, 1.0, DONE - PART_AT).set_delay(PART_AT)
	_cut.finished.connect(_finish)
	camera.pull_back(DONE - PART_AT, PART_AT)


func _part() -> void:
	$Slash.play()
	body.take(&"ready")


func _spread(part: float) -> void:
	_look.set_shader_parameter(&"gap", APART * part * part + 14.0 * minf(part * 12.0, 1.0))
	_look.set_shader_parameter(&"fade", 1.0 - smoothstep(0.35, 0.9, part))


func _finish() -> void:
	player.modulate.a = 1.0
	if player.job.weapon == Job.Weapon.SWORD:
		flash.click()
	opened.emit()
	queue_free()


## 베는 동안 아무 키나 누르면 바로 끝낸다.
func _input(event: InputEvent) -> void:
	if not _cut or not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	camera.arrive()
	_cut.custom_step(DONE * 2.0)
