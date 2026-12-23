class_name DemoSaves
extends DemoTabs
## 저장 파일이 망가졌거나 예전 것이거나 모두 연 사람일 때를 보는 시험. demo_menu.gd가 차례에 맞춰 부른다.


func _write_file(words: String) -> void:
	var file := FileAccess.open(Save.path, FileAccess.WRITE)
	file.store_string(words)
	file.close()
	Save.forget()


## 망가진 파일에서도 켜지고, 모르는 칸은 지우지 않는다.
func _broken_files() -> void:
	Save.raise(&"relic", &"bell")
	Save.part("someday")["new"] = 1
	Save.write()
	Save.forget()
	_check("열어 둔 것과 모르는 칸이 남음", Save.level_of(&"relic", &"bell") == 1 and Save.part("someday").get("new") == 1.0)
	for broken: String in ["{ 망가짐", "[1, 2]", '{"nights": 3, "settings": {"volume": "크게", "shake": null}, "owned": [], "version": "?", "purse": 7, "felled": "x"}', '{"version": 2, "purse": {"coins": -50}, "felled": {"subi": -3}}', ""]:
		_write_file(broken)
		Settings.take_up()
		_check("망가진 파일의 엽전은 0", Purse.have() == 0 and GhostTally.felled_of(&"subi") == 0)
		for page in _pager.pages:
			page.refresh()
		Save.begin_night(&"first")
		Save.add_dawn(&"first")
		Save.raise(&"stat", &"speed")
		_check("망가진 파일에서도 켜짐", Save.count() == 1 and Save.dawns(&"first") == 1 and Settings.volume == 10 and Save.level_of(&"stat", &"speed") == 1)
	Save.part("nights")["first"]["felled"] = 7
	Save.keep_time(&"first", 9.0)
	_check("기록에 더한 칸도 남음", Save.part("nights")["first"]["felled"] == 7 and Save.best(&"first") == 9.0 and Save.count() == 1)


## 5분 밤 시절의 저장 파일(version 1)에서 온 사람
func _old_file() -> void:
	_write_file('{"version": 1, "nights": {"first": {"count": 7, "best": 300.0, "dawns": 2}}, "owned": {"boss": {"first": 1}, "awakening": {"dance": 1}}, "choice": {"job": "shaman"}}')
	_check("예전 사람은 엽전 420과 쓰던 것을 그대로 가짐", Purse.have() == 420 and Save.level_of(&"relic", &"heaven") == 1 and Save.level_of(&"relic", &"tiger") == 1 and _main.jobs.chosen().id == &"shaman")
	_check("5분 시절 기록은 스테이지 장에 쓰지 않음", Save.best(&"first") == 0.0 and Save.dawns(&"first") == 0 and _pager.pages[STAGE]._best() == "")
	_check("예전 사람은 첫 밤 선물을 받지 않음", Save.count() == 7)
	Save.write()
	Save.forget()
	_check("두 번 옮겨지지 않음", Purse.have() == 420)
	await _show_again()
	await _shot("o1_old_stage")
	await _go(WEAPON)
	await _shot("o2_old_weapon")
	await _go(JOB)
	await _shot("o3_old_job")


## 모두 열고 다 익힌 사람
func _all_open() -> void:
	Save.part("purse")["coins"] = 12345
	for training: Training in _pager.pages[TRAINING].book.trainings:
		while training.price() > 0:
			Save.raise(&"stat", training.id)
	for path: WeaponPath in _pager.pages[CODEX].paths:
		for way in path.ways:
			Save.raise(&"awakening", way.id)
	for cell: GhostCell in _pager.pages[CODEX]._sets[0]:
		Save.raise(&"met", cell.ghost.id)
		Save.part("felled")[str(cell.ghost.id)] = randi_range(3, 4200)
	for id: StringName in [&"heaven", &"tiger"]:
		if Save.level_of(&"relic", id) == 0:
			Save.raise(&"relic", id)
	if Save.level_of(&"job", &"shaman") == 0:
		Save.raise(&"job", &"shaman")
	Save.part("nights")["first"] = {"count": 40, "best": 541.0, "dawns": 3}
	await _show_again()
	_check("다 산 사람에게는 노란 점이 없음", not _pager._tabs[TRAINING].ready_to_buy and not _pager._tabs[WEAPON].ready_to_buy and not _pager._tabs[JOB].ready_to_buy)
	var before := Purse.have()
	for index: int in [TRAINING, WEAPON, JOB, CODEX]:
		await _go(index)
		for i in 2:
			_tap(KEY_SPACE)
			await _wait(0.4)
		await _shot("a%d_all" % index)
	_check("다 산 뒤에는 눌러도 엽전이 줄지 않음", Purse.have() == before)
	_tap(KEY_RIGHT)
	await _wait(0.3)
	_tap(KEY_DOWN)
	await _wait(0.3)
	await _shot("a5_all_ways")
	await _go(STAGE)
	await _shot("a6_all_stage")


## 저장 파일을 갈아 끼운 뒤 보이는 것을 모두 고친다.
func _show_again() -> void:
	for page in _pager.pages:
		page.refresh()
	_pager.purse.show_now()
	await _go(TRAINING)
	await _go(STAGE)
