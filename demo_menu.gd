extends DemoTour
## 메인 화면, 두루마리, 설정, 멈춤, 결과를 진짜 키와 마우스로 눌러 보는 자동 시험. "-- menu"로 켠다. "tabs"를 더하면 창 크기마다 모든 화면을 찍는다.
## 화면은 art_source/_menu_*.png로 남긴다. 저장은 시험용 파일에 한다.

## 다시 불러온 뒤에도 이어서 할 차례
static var _turn := 0
static var _second: Stage
static var _keep: StageBook

@onready var _intro: Intro = $"../Intro"
@onready var _pause: Pause = $"../Pause"


func _enter_tree() -> void:
	if _asked("menu") and _turn == 0:      # 뼈대가 저장 파일을 읽은 뒤라서 다시 읽게 한다
		for file: String in [Save.path, Save.path + ".broken"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
		Save.forget()
		Settings.take_up()
		($"../Player" as Player).job = (get_parent() as Main).jobs.chosen()      # 앞서 시험한 파일에서 고른 옷이 남지 않게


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
		if _turn == 1:
			await _tour()
		else:
			await _tour_end()
		return
	match _turn:
		1: await _first_time()
		2: await _spend_and_pause()
		3: await _fall()
		4: await _files()
		5: await _other_stage()
		6: await _after_dawn()


## 첫 장면(먹 한 방울)이 나오는 동안에는 메뉴가 눌리지 않고, 끝나면 저절로 사라진다. 창 크기 시험에서는 키로 건너뛰어 본다.
func _first_scene() -> void:
	await get_tree().process_frame      # 뼈대가 첫 장면을 틀 때까지
	_check("첫 장면이 나온다", is_instance_valid(_intro) and _intro.playing())
	if _asked("tabs"):
		await _wait(0.5)
		_tap(KEY_SPACE)
		await _wait(0.6)
		_check("첫 장면을 키로 건너뜀", not is_instance_valid(_intro) and not _menu.paging())
		return
	var times: Array[float] = [0.4, 1.0, 1.2, 1.36, 1.55, 1.9, 2.3, 2.7, 3.1, 3.6]
	for i in times.size():
		while is_instance_valid(_intro) and _intro._time < times[i]:
			await get_tree().process_frame
		await _shot("0_intro%d" % i)
	while is_instance_valid(_intro):
		await get_tree().process_frame
	_check("첫 장면이 끝나면 제목", _menu.visible and not _menu.panel.open() and not _menu.paging())


## 저장 파일이 없는 사람. 제목에서 시작해 두루마리를 펴고 싸우러 간다.
func _first_time() -> void:
	_check("제목에 세 줄", _menu.panel.count() == 3 and _menu.visible)
	_check("시작 전에는 밤이 흐르지 않음", is_zero_approx(_run.night.seconds) and _run.ghosts.count() == 0)
	_check("시작 전에는 멈출 수 없음", not _run.live())
	_check("처음에는 검객", _player.job.id == &"swordsman")
	await _shot("1_title")
	await _settings()
	_tap(KEY_UP)      # 설정 줄에 있던 붓을 시작하기로
	_tap(KEY_SPACE)
	await _wait(0.16)
	await _shot("p0_unrolling")
	await _wait(0.6)
	_check("시작하기를 누르면 스테이지 장이 펼쳐짐", _menu.paging() and _pager.at == STAGE and not _menu.cutting() and not _run.live())
	_check("처음에는 엽전도, 탭의 엽전 표시도 없음", Purse.have() == 0 and _pager._tabs.all(func(tab: PageTab) -> bool: return not tab.ready_to_buy))
	await _shot("p3_stage_first")
	_tap(KEY_E)
	await _wait(0.5)
	_tap(KEY_ESCAPE)
	await _wait(1.0)
	_check("Esc로 제목으로", not _menu.paging() and _menu.panel.awake)
	_tap(KEY_SPACE)
	await _wait(0.8)
	_check("다른 장을 보다 나갔다 와도 스테이지 장부터", _menu.paging() and _pager.at == STAGE)
	_click(_pager.get_node(^"Settings"))
	await _wait(0.4)
	_check("두루마리 위에 설정", _menu.settings.open() and not _pager.awake)
	await _shot("p7_settings")
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	_check("설정을 닫으면 두루마리로", not _menu.settings.open() and _pager.awake and _menu.paging())
	_tap(KEY_SPACE)
	for i in 6:
		await _wait(0.12)
		await _shot("3_cut%d" % i)
	await _wait(1.2)
	_check("밤이 시작됨", _run.live() and _run.night.seconds > 0.2 and not is_instance_valid(_menu))
	_check("카메라가 제자리", _run.camera.zoom == Vector2.ONE * FollowCamera.FIGHT and _run.camera.position == FollowCamera.HOME)
	await _shot("4_begun")
	while _run.ghosts.felled < 2:
		await _wait(0.2)
	_tap(KEY_ESCAPE)
	await _wait(0.4)
	_main._settle()
	_main._settle()
	_tap(KEY_UP)
	_tap(KEY_SPACE)


func _settings() -> void:
	_tap(KEY_ESCAPE)
	await _wait(0.5)
	_check("Esc로 설정이 열림", _menu.panel.open())
	for key: Key in [KEY_LEFT, KEY_LEFT, KEY_DOWN, KEY_LEFT, KEY_DOWN, KEY_SPACE]:
		_tap(key)
	await _wait(0.4)
	_check("소리와 음악 크기, 흔들림이 바뀜", Settings.volume == 8 and Settings.music == 9 and not Settings.shake and AudioServer.get_bus_volume_db(1) < -0.5)
	await _shot("2_settings")
	Save.forget()
	Settings.take_up()
	_check("파일에서 다시 읽어도 그대로", Settings.volume == 8 and Settings.music == 9 and not Settings.shake)
	_tap(KEY_SPACE)
	_tap(KEY_ESCAPE)
	await _wait(0.4)
	_check("Esc로 설정이 닫힘", not _menu.panel.open() and Settings.shake)


## 첫 밤 선물로 사 보고, 산 것이 밤에 먹히는지 보고, 멈췄다가 떠난다.
func _spend_and_pause() -> void:
	_check("멈춤에서 떠나면 제목을 건너뛰고 스테이지 장", _menu.paging() and _pager.at == STAGE and _pager.awake and Save.count() == 1)
	_check("첫 밤 선물까지 100냥, 여러 번 셈해도 한 번만", Purse.have() == 100)
	_check("받은 엽전을 알려 줌", _pager.purse._news == 100)
	_check("다시 켜지 않으면 첫 장면은 또 나오지 않음", not is_instance_valid(_intro))
	_check("쓰러뜨린 귀신이 도감에 적힘", not Save.part("felled").is_empty() and Save.part("owned").get("met", {}).size() > 0)
	await _shot("p3_stage_news")
	await _turn_pages()
	await _buy_with_nothing()
	await _train()
	await _open_weapon()
	await _change_job()
	await _see_codex()
	_click(_page().cells[0])
	await _wait(0.3)
	_check("마우스로 싸우러 감", _menu.cutting())
	_tap(KEY_D)      # 베는 동안 아무 키나 누르면 건너뛴다
	await _wait(0.1)
	_check("베기를 건너뜀", _run.live() and _run.camera.zoom == Vector2.ONE * FollowCamera.FIGHT)
	_check("수련한 것이 주인공에게 감", _player.health.most == 6 and _player.arsenal.stats.of(Stats.Kind.POWER) > 1.02 and _player.job.id == &"shaman")
	await _wait(2.0)
	_run.growth.gain(2.0)
	await _wait(0.8)
	_check("새로 연 무구가 첫 레벨업에 나옴", _run.choosing() and _run.pauses.cards._offer.any(func(card: Upgrade) -> bool: return card.id == &"tiger") and not Save.part("choice").has("new_relic"))
	_tap(KEY_ESCAPE)
	await _wait(0.2)
	_check("카드를 고르는 동안에는 Esc가 듣지 않음", not _pause.visible and _run.choosing())
	while _run.choosing() or get_tree().paused:
		_tap(KEY_D)
		_tap(KEY_SPACE)
		await _wait(0.3)
	await _pausing()


func _pausing() -> void:
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	var before := _run.night.seconds
	_check("멈추고, 익힌 것이 족자에 보임", _pause.visible and get_tree().paused and _pause.get_node(^"Place/Build").visible)
	await _shot("5_pause")
	_tap(KEY_DOWN)
	_tap(KEY_SPACE)
	await _wait(0.5)
	_tap(KEY_ESCAPE)
	await _wait(0.2)
	_check("설정에서 멈춤으로", _pause.visible and get_tree().paused)
	_tap(KEY_ESCAPE)
	await _wait(0.5)
	_check("멈춘 동안 시간이 흐르지 않고, 다시 흐름", not get_tree().paused and _run.night.seconds > before and _run.night.seconds < before + 0.8)
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	var rows: Array = _pause._panel.get_node(^"List").rows
	_click(rows[1])
	await _wait(0.4)
	_click(rows[0])
	await _wait(0.4)
	_check("설정을 편 채 마우스로 계속함", not get_tree().paused and not _pause._panel.open())
	_run.leave(true)


## 쓰러진 뒤의 결과 화면. 엽전 쓰러 가기를 고른다.
func _fall() -> void:
	_check("떠나도 스테이지 장", _menu.paging() and _pager.at == STAGE and not get_tree().paused and Engine.time_scale == 1.0)
	_check("무당으로 서 있음", _player.job.id == &"shaman" and Save.count() == 2)
	var had := Purse.have()
	_tap(KEY_SPACE)
	await _wait(1.6)
	_check("스페이스로 시작함", _run.live())
	if not _run.live():      # 더 기다려도 끝나지 않는다
		get_tree().quit(1)
		return
	var last := Node.new()      # 두억시니에게 진 것처럼
	last.set_script(load("res://demo_left.gd"))
	_run.results.last = last
	_run.night.lasting = true
	var path := _run.awakenings.path_of(&"heaven")
	_run.awakenings.wake(path, path.ways[0])
	while not _player.fallen():
		await _wait(1.5)
		_player.touched(_player.position + Vector2(20, 0))
	while not _run.get_node(^"Ending").visible:
		await _wait(0.05)
	_tap(KEY_SPACE)
	await _wait(0.2)
	_check("결과가 나온 직후에는 키를 받지 않음", not _run.waiting() and _run.get_node(^"Ending").visible)
	while not _run.waiting():
		await _wait(0.1)
	await _wait(1.0)
	await _shot("8_fallen")
	_check("쓰러진 판이 기록되고 엽전은 한 번", Save.count() == 3 and Save.best(&"first") > 5.0 and Purse.have() == had + ($"../Pay" as Pay).coins)
	_main._settle()
	_check("다시 셈해도 그대로", Purse.have() == had + ($"../Pay" as Pay).coins)
	last.free()
	_run.results.last = null
	_tap(KEY_DOWN)
	await _wait(0.2)
	_tap(KEY_SPACE)


func _files() -> void:
	_check("엽전 쓰러 가기는 수련 장", _menu.paging() and _pager.at == TRAINING)
	await _old_file()
	await _all_open()
	_broken_files()
	_second = _main.stages.stages[0].duplicate()      # 나중에 스테이지가 늘었을 때
	_second.id = &"second"
	_second.size = Vector2(1500, 950)
	_second.open_from_start = false
	Save.raise(&"met", &"gumiho")      # 구미호는 만났고 저승사자는 아직이다
	_main.stages.stages.append(_second)
	_keep = _main.stages
	_main.stages.choose(_second)
	_check("잠긴 스테이지는 골라도 첫째로", _main.stages.chosen().id == &"first")
	Save.raise(&"stage", &"second")
	_pager.asked.emit(&"reload")


func _other_stage() -> void:
	_check("고른 스테이지로 다시 차려짐", _menu.paging() and _pager.at == STAGE and _run.night.player.arena.size == _second.size and _player.position == _second.size * 0.5)
	_check("해 보지 않은 스테이지는 기록을 비워 둠", _page()._best() == "")
	_check("도중의 두 보스가 길과 도감에 보임", _page()._road._bosses.size() == 3 and _pager.pages[CODEX]._tabs[0].whole == 7)
	await _shot("p3_stage_mids")
	await _go(CODEX)
	await _shot("p5_ghosts_mids")
	await _go(STAGE)
	_tap(KEY_SPACE)
	await _wait(0.1)
	_player.health.most = 7      # 시작하기 직전에 목숨이 늘어난 것처럼
	_player.health.left = 7
	await _wait(1.4)
	_check("시작 전에 늘린 목숨이 보임", _run.get_node(^"Hud/Life")._most == 7)
	_check("작은 맵에서도 귀신이 곁에서 솟지 않음", range(30).all(func(_i: int) -> bool: return _run.ghosts._gate.one(_player.position).distance_to(_player.position) >= 300.0))
	Pause._away = true      # 다른 창으로 간 것처럼
	_pause.mind_focus = true
	await _wait(0.2)
	_check("다른 창으로 가면 멈춤", _pause.visible and Save.count(&"second") == 1 and Save.best(&"second") > 0.0 and Save.best(&"first") == 9.0)
	_pause.mind_focus = false
	Pause._away = false
	_tap(KEY_ESCAPE)
	await _wait(0.4)
	var guest: GhostData = _second.mid_bosses()[0]      # 베지 않았는데 스러진 보스도 한 번만 센다
	var before := GhostTally.felled_of(guest.id)
	var boss := _run.ghosts.call_at(guest, _player.position + Vector2(300, 0))
	_run.ghosts.watch.fell(boss)
	boss.leave(0.0)
	_run.night.finish()
	_check("스러진 보스도 도감에 한 번 적힘", GhostTally.felled_of(guest.id) == before + 1)
	while not _run.waiting():
		await _wait(0.1)
	await _wait(1.2)
	await _shot("8_dawn")
	_click((_run.get_node(^"Dawn/Board") as ResultBoard).list.rows[2])


func _after_dawn() -> void:
	_check("새벽 뒤 메인 화면은 스테이지 장", _menu.paging() and _pager.at == STAGE and Save.dawns(&"second") == 1)
	await _shot("p3_stage_dawn")
	print("시험 끝: 실패 %d" % _failed)
	get_tree().quit()
