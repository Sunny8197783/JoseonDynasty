class_name MainMenu
extends CanvasLayer
## 메인 화면. 싸움터 위에 그대로 얹혀 있고, 시작하면 화면을 베어 두 조각으로 가른 뒤 카메라가 물러나 그 자리에서 밤이 시작된다.

## 다 베었다. 이제 판을 시작해도 된다.
signal opened
signal quit_asked
## 스테이지를 바꿨다. 싸움터를 다시 차려야 한다.
signal reload_asked
## 직업을 바꿨다. 서 있는 주인공이 갈아입는다.
signal job_asked

## 베기를 이루는 때(초): 획이 다 그어질 때, 갈라지기 시작할 때, 끝날 때
const DRAWN := 0.09
const PART_AT := 0.16
const DONE := 0.95
## 갈라진 두 조각이 벌어지는 거리(픽셀)
const APART := 230.0
const SLOPE := -0.17
## 줄이 이보다 많으면 제목을 한 줄로 줄여 자리를 내준다.
const ROOMY := 4
const BREATH := 1.1
## 장면을 꾸민 화면 크기. 귀신들은 여기서 잰 만큼 오른쪽 아래 끝에 붙어 다닌다.
const DRAWN_FOR := Vector2(1280, 720)

@export var player: Player
@export var body: NinjaBody
@export var flash: IaiFlash
@export var camera: FollowCamera
## 스테이지 족자를 누르면 펼칠 탭
@export var start: MenuEntry

var _cut: Tween
var _time := 0.0
var _look: ShaderMaterial

@onready var panel: MenuPanel = $Page/Board/Panel
@onready var _page: CanvasGroup = $Page
@onready var _title: Label = $Page/Board/Title
@onready var _sign: StageSign = $Page/Board/Sign
@onready var _corner: MenuRow = $Page/Board/Settings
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
	panel.acted.connect(_on_acted)
	panel.covered.connect(_on_covered)
	_sign.pressed.connect(func() -> void: panel.pick(start))
	_corner.pressed.connect(func() -> void: panel.pick(panel.on_escape))


func open(stage: Stage) -> void:
	show()
	set_process(true)
	panel.awake = true
	var first := Save.count() == 0
	_corner.visible = first
	_sign.write(stage)
	body.take(&"ready")
	body.face(true, true)
	get_viewport().size_changed.connect(_fit)
	_fit()


## 베는 중인가
func cutting() -> bool:
	return _cut != null


func _fit() -> void:
	if _cut:
		return
	var view := get_viewport().get_visible_rect().size
	($Page/Board as Control).size = view      # 묶음 안에서는 화면 끝을 스스로 알지 못한다
	var tight := panel.count() > ROOMY
	_title.text = "수묵 무당" if tight else "수묵\n무당"
	_title.add_theme_font_size_override(&"font_size", 150 if tight else 200)
	panel.get_node(^"List").offset_top = -500.0 if tight else -300.0
	($Page/Board/Ghosts as Node2D).position = view - DRAWN_FOR
	_shadow.position = _shadow_home + view - DRAWN_FOR
	_look.set_shader_parameter(&"size", view)
	_line.from = Vector2(-60.0, view.y * 0.5 - SLOPE * view.x * 0.5)
	_line.to = Vector2(view.x + 60.0, view.y * 0.5 + SLOPE * view.x * 0.5)
	_look.set_shader_parameter(&"at", _line.from)
	_look.set_shader_parameter(&"along", _line.from.direction_to(_line.to))
	camera.look_close(Vector2(0.32 if tight else 0.285, 0.955) * view)


func _process(delta: float) -> void:
	_time += delta
	for i in _ghosts.size():      # 물 위에 뜬 듯 천천히 오르내린다
		_ghosts[i].offset.y = sin(_time * BREATH + i * 2.1) * 12.0


func _on_covered(yes: bool) -> void:
	for faded: CanvasItem in [$Page/Board/Ghosts, _shadow, _sign, _corner]:
		create_tween().tween_property(faded, "modulate:a", 0.0 if yes else 1.0, 0.15)
	for button: Control in [_sign, _corner]:      # 안 보이는 동안에는 눌리지도 않는다
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE if yes else Control.MOUSE_FILTER_STOP


func _on_acted(action: StringName) -> void:
	match action:
		&"start":
			_slash()
		&"quit":
			quit_asked.emit()
		&"job":
			job_asked.emit()
			body.squash(Vector2(0.86, 1.16))
		&"reload":
			panel.awake = false
			reload_asked.emit()


## 주인공이 검을 뽑고, 흰 선이 화면을 가르고, 갈라진 조각이 미끄러져 사라진다. 펼쳐 둔 귀신 정보도 함께 베인다.
func _slash() -> void:
	panel.awake = false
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
