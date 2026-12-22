extends DemoHands
## 메인 화면, 설정, 멈춤을 진짜 키와 마우스로 눌러 보는 자동 시험. "-- menu"로 켠다. "tabs"를 더하면 탭이 여덟 개일 때를 찍는다.
## 화면은 art_source/_menu_*.png로 남긴다. 저장은 시험용 파일에 한다.

## 다시 불러온 뒤에도 이어서 할 차례
static var _turn := 0
static var _second: Stage
static var _keep: StageBook

@onready var _main: Main = get_parent()
@onready var _menu: MainMenu = $"../Menu"
@onready var _intro: Intro = $"../Intro"
@onready var _pause: Pause = $"../Pause"
@onready var _run: Run = $"../Run"
@onready var _player: Player = $"../Player"


func _enter_tree() -> void:
	if _asked("menu") and _turn == 0:      # 뼈대가 저장 파일을 읽은 뒤라서 다시 읽게 한다
		for file: String in [Save.path, Save.path + ".broken"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
		Save.forget()
		Settings.take_up()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if not _asked("menu"):
		return
	_turn += 1
	seed(_turn)
	if _turn == 1:
		await _first_scene()
	await _wait(1.2)
	if _asked("tabs"):
		await _many_tabs()
	else:
		match _turn:
			1: await _first_time()
			2: await _pause_and_leave()
			3: await _come_back()
			4: await _after_fall()
			5: await _other_stage()


## 첫 장면(먹 한 방울)이 나오는 동안에는 메뉴가 눌리지 않고, 끝나면 저절로 사라진다. 창 크기 시험에서는 키로 건너뛰어 본다.
func _first_scene() -> void:
	await get_tree().process_frame      # 뼈대가 첫 장면을 틀 때까지
	_check("첫 장면이 나온다", is_instance_valid(_intro) and _intro.playing())
	if _asked("tabs"):
		await _wait(0.5)
		_tap(KEY_SPACE)
		await _wait(0.6)
		_check("첫 장면을 키로 건너뜀", not is_instance_valid(_intro) and not _menu.panel.open())
		return
	var times: Array[float] = [0.4, 1.0, 1.2, 1.36, 1.55, 1.9, 2.3, 2.7, 3.1, 3.6]
	for i in times.size():
		while is_instance_valid(_intro) and _intro._time < times[i]:
			await get_tree().process_frame
		await _shot("0_intro%d" % i)
	while is_instance_valid(_intro):
		await get_tree().process_frame
	_check("첫 장면이 끝나면 메인 화면", _menu.visible and not _menu.panel.open())


## 메인 화면에서 스테이지를 누르고, 귀신 정보에서 진짜로 시작한다.
func _start(shot := "") -> void:
	_tap(KEY_SPACE)
	await _wait(0.5)
	_check("시작하기를 누르면 귀신 정보가 먼저 펼쳐짐", _menu.panel.open() and not _menu.cutting() and not _run.live())
	if shot:
		await _shot(shot)
	_tap(KEY_SPACE)


func _first_time() -> void:
	_check("처음에는 시작하기만", _menu.panel.count() == 1 and _menu.visible)
	_check("시작 전에는 밤이 흐르지 않음", is_zero_approx(_run.night.seconds) and _run.ghosts.count() == 0)
	_check("시작 전에는 멈출 수 없음", not _run.live())
	await _shot("1_first")
	_tap(KEY_ESCAPE)
	await _wait(0.5)
	_check("Esc로 설정이 열림", _menu.panel.open())
	_tap(KEY_LEFT)
	_tap(KEY_LEFT)
	_tap(KEY_DOWN)
	_tap(KEY_SPACE)
	await _wait(0.4)
	_check("소리 크기와 흔들림이 바뀜", Settings.volume == 8 and not Settings.shake)
	await _shot("2_settings")
	Save.forget()
	Settings.take_up()
	_check("파일에서 다시 읽어도 그대로", Settings.volume == 8 and not Settings.shake)
	_tap(KEY_SPACE)
	_tap(KEY_ESCAPE)
	await _wait(0.4)
	_check("Esc로 설정이 닫힘", not _menu.panel.open() and Settings.shake)
	_check("스테이지 족자에 번호가 보임", ($"../Menu/Page/Board/Sign/Number" as Label).text == "1-1")
	await _start("3_ghosts")
	for i in 6:
		await _wait(0.12)
		await _shot("3_cut%d" % i)
	await _wait(1.2)
	_check("밤이 시작됨", _run.live() and _run.night.seconds > 0.2 and not is_instance_valid(_menu))
	_check("카메라가 제자리", _run.camera.zoom == Vector2.ONE and _run.camera.position == FollowCamera.HOME)
	await _shot("4_begun")
	await _wait(2.0)
	_run.leave(true)


func _pause_and_leave() -> void:
	_check("도중에 떠나도 한 판으로 세고 메뉴가 늘어남", _menu.panel.count() == 4 and Save.count() == 1)
	_check("다시 켜지 않으면 첫 장면은 또 나오지 않음", not is_instance_valid(_intro))
	Save.raise(&"boss", &"first")      # 보스를 한 번 만난 뒤에는 이름이 드러난다
	await _start("4_ghosts_met")
	await _wait(0.3)
	_tap(KEY_D)      # 베는 동안 아무 키나 누르면 건너뛴다
	await _wait(0.1)
	_check("베기를 건너뜀", _run.live() and _run.camera.zoom == Vector2.ONE)
	_player.arsenal.throw_by_hand(_player.position, Vector2.RIGHT)
	_check("손으로 던진 부적은 잠깐 쉬어야 또 던짐", not _player.arsenal.can_throw())
	await _wait(3.0)
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	var before := _run.night.seconds
	_check("멈춤", _pause.visible and get_tree().paused)
	await _shot("5_pause")
	_tap(KEY_DOWN)
	_tap(KEY_SPACE)
	await _wait(0.5)
	await _shot("6_pause_settings")
	_tap(KEY_ESCAPE)
	await _wait(0.2)
	_check("설정에서 멈춤으로", _pause.visible and get_tree().paused)
	_tap(KEY_ESCAPE)
	await _wait(0.5)
	_check("멈춘 동안 시간이 흐르지 않고, 다시 흐름", not get_tree().paused and _run.night.seconds > before and _run.night.seconds < before + 0.8)
	_run.growth.gain(1000.0)
	await _wait(0.8)
	_check("카드가 펼쳐짐", _run.choosing())
	_tap(KEY_ESCAPE)
	await _wait(0.2)
	_check("카드를 고르는 동안에는 Esc가 듣지 않음", not _pause.visible and _run.choosing())
	while _run.choosing() or get_tree().paused:
		_tap(KEY_D)
		_tap(KEY_SPACE)
		await _wait(0.3)
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	_check("카드 뒤에 다시 멈춤", _pause.visible)
	_tap(KEY_UP)
	_tap(KEY_SPACE)


func _come_back() -> void:
	_check("메인 화면으로 돌아옴", _menu.visible and not get_tree().paused and Engine.time_scale == 1.0)
	_check("한 판 뒤에는 설정과 직업도 보임", _menu.panel.count() == 4 and Save.count() == 2 and Save.best(&"first") > 2.0)
	await _shot("7_later")
	await _change_job()
	_click(_menu.panel.get_node(^"List").rows[2])
	await _wait(0.5)
	_check("마우스로 설정이 열림", _menu.panel.open())
	_menu.panel.close()
	await _wait(0.3)
	_click(_menu.get_node(^"Page/Board/Sign"))
	await _wait(0.5)
	_check("족자를 눌러도 귀신 정보가 펼쳐짐", _menu.panel.open())
	_click(_menu.panel._screen.get_node(^"Body/List").rows[0])
	await _wait(1.6)
	_check("마우스로 시작함", _run.live())
	if not _run.live():      # 더 기다려도 끝나지 않는다
		get_tree().quit(1)
		return
	for i in 5:
		await _wait(1.5)
		_player.touched(_player.position + Vector2(20, 0))
	while not _run.waiting():
		await _wait(0.1)
	await _wait(0.8)
	await _shot("8_fallen")
	_check("쓰러진 판이 기록됨", Save.count() == 3 and Save.best(&"first") > 5.0)
	_tap(KEY_ESCAPE)


## 직업 탭에서 무당으로 갈아입고, 무당에게는 무당의 카드만 나오는지 본다.
func _change_job() -> void:
	_click(_menu.panel.get_node(^"List").rows[1])
	await _wait(0.5)
	var jobs_tab := _menu.panel._screen
	_click(_menu.get_node(^"Page/Board/Sign"))
	_click(_menu.panel.get_node(^"List").rows[1])
	await _wait(0.1)
	_check("숨은 스테이지 족자는 안 눌리고 같은 탭은 다시 안 펼침", _menu.panel._screen == jobs_tab)
	_check("직업 탭이 열리고 검객으로 시작함", _menu.panel.open() and _player.job.id == &"swordsman")
	await _shot("7_jobs")
	_tap(KEY_DOWN)
	_tap(KEY_SPACE)
	await _wait(0.5)
	Save.forget()
	_check("무당을 고르면 바로 갈아입고 저장됨", _player.job.id == &"shaman" and _main.jobs.chosen().id == &"shaman")
	await _shot("7_shaman")
	var offered := _run.growth.offer(99).map(func(card: Upgrade) -> StringName: return card.id)
	_check("카드의 모든 단계가 앞 단계와 다름", _run.growth.choices.all(DemoPilot.every_step_counts))
	_check("무당에게는 무당의 카드만 나옴", offered.has(&"big_bolt") and not offered.has(&"big_wave") and offered.has(&"more_bolts") and not offered.has(&"heaven"))
	_tap(KEY_SPACE)
	await _wait(0.4)
	_check("한 번 더 누르면 닫힘", not _menu.panel.open())


func _after_fall() -> void:
	_check("결과에서 Esc로 메인 화면", _menu.visible)
	Save.raise(&"relic", &"bell")
	Save.part("someday")["new"] = 1
	Save.write()
	Save.forget()
	_check("열어 둔 것과 모르는 칸이 남음", Save.level_of(&"relic", &"bell") == 1 and Save.part("someday").get("new") == 1.0)
	for broken: String in ["{ 망가짐", "[1, 2]", '{"nights": 3, "settings": {"volume": "크게", "shake": null}, "owned": [], "version": "?"}', ""]:
		var file := FileAccess.open(Save.path, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		Save.forget()
		Settings.take_up()
		Save.begin_night(&"first")
		Save.add_dawn(&"first")
		Save.raise(&"stat", &"speed")
		_check("망가진 파일에서도 켜짐", Save.count() == 1 and Save.dawns(&"first") == 1 and Settings.volume == 10 and Save.level_of(&"stat", &"speed") == 1)
	Save.part("nights")["first"]["felled"] = 7
	Save.keep_time(&"first", 9.0)
	_check("기록에 더한 칸도 남음", Save.part("nights")["first"]["felled"] == 7 and Save.best(&"first") == 9.0 and Save.count() == 1)
	_locks()
	_second = _main.stages.stages[0].duplicate()      # 나중에 스테이지가 늘었을 때
	_second.id = &"second"
	_second.size = Vector2(1500, 950)
	_second.open_from_start = false
	_main.stages.stages.append(_second)
	_keep = _main.stages
	_main.stages.choose(_second)
	_check("잠긴 스테이지는 골라도 첫째로", _main.stages.chosen().id == &"first")
	Save.raise(&"stage", &"second")
	_menu.panel.pick(_menu.panel.on_escape)
	_menu.panel._screen.asked.emit(&"reload")


## 잠긴 무구는 카드로 나오지 않고, 열면 바로 나온다.
func _locks() -> void:
	var bell: Upgrade = _run.growth.choices.filter(func(it: Upgrade) -> bool: return it.id == &"bell")[0]
	bell.open_from_start = false
	var before := _run.growth.offer(99).has(bell)
	Save.raise(&"relic", &"bell")
	_check("잠긴 무구는 카드에 없고 열면 나옴", not before and _run.growth.offer(99).has(bell))
	bell.open_from_start = true


func _other_stage() -> void:
	_check("고른 스테이지로 다시 차려짐", _menu.visible and _run.night.player.arena.size == _second.size and _player.position == _second.size * 0.5)
	_check("해 보지 않은 스테이지는 기록을 비워 둠", _menu._sign.record.text == "")
	await _shot("8_second")
	await _start()
	_player.health.most = 7      # 시작하기 직전에 목숨이 늘어난 것처럼
	_player.health.left = 7
	await _wait(1.4)
	_check("시작 전에 늘린 목숨이 보임", _run.get_node(^"Hud/Life")._most == 7)
	_check("작은 맵에서도 귀신이 곁에서 솟지 않음", range(30).all(func(_i: int) -> bool: return _run.ghosts._outside_view().distance_to(_player.position) >= 300.0))
	Pause._away = true      # 다른 창으로 간 것처럼
	_pause.mind_focus = true
	await _wait(0.2)
	_check("다른 창으로 가면 멈춤", _pause.visible and Save.count(&"second") == 1 and Save.best(&"second") > 0.0 and Save.best(&"first") == 9.0)
	print("시험 끝: 실패 %d" % _failed)
	get_tree().quit()


## 나중에 탭이 여덟 개로 늘었을 때도 들어가는지 본다.
func _many_tabs() -> void:
	Save.begin_night(&"first")
	Save.keep_time(&"first", 221.0)
	var entries := _menu.panel.entries.duplicate()
	for title: String in ["스테이지", "무구", "수호신", "능력치"]:
		var entry := MenuEntry.new()
		entry.title = title
		entry.screen = load("res://menu/menu_screen.tscn")
		entries.insert(entries.size() - 2, entry)
	_menu.panel.entries = entries
	_menu.panel.refresh()
	_menu._fit()
	await _wait(0.4)
	await _shot("9_tabs")
	_menu.panel.pick(entries[2])
	await _wait(0.5)
	await _shot("9_tabs_open")
	_menu.panel.close()
	Settings.set_flash(false)
	_menu.panel.pick(entries[0])
	await _wait(0.5)
	await _shot("9_tabs_ghosts")
	_menu.panel._screen.asked.emit(&"start")
	await _wait(0.34)
	await _shot("9_tabs_soft")
	get_tree().quit()
