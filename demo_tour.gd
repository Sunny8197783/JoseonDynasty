class_name DemoTour
extends DemoSaves
## 창 크기마다 모든 화면을 한 번씩 찍으며 지나가는 시험. demo_menu.gd가 "tabs"일 때 부른다.


## 창 크기마다 모든 화면을 찍는다. 몇 판 해 본 사람의 모습이다.
func _tour() -> void:
	Save.begin_night(&"first")
	Save.keep_time(&"first", 312.0)
	Save.part("purse")["coins"] = 140
	Save.raise(&"stat", &"power")
	Save.raise(&"stat", &"feet")
	for id: StringName in [&"stroke", &"dance", &"blades", &"storm"]:
		Save.raise(&"awakening", id)
	for id: StringName in [&"subi", &"dalgyal", &"mongdal"]:
		Save.raise(&"met", id)
		Save.part("felled")[str(id)] = 128
	await _shot("t0_title")
	_tap(KEY_SPACE)
	await _wait(0.9)
	await _shot("t3_stage")
	await _time_turning()
	for index: int in [TRAINING, WEAPON, JOB, CODEX]:
		await _go(index)
		await _shot("t%d_%s" % [index, _pager.entries[index].id])
	_tap(KEY_RIGHT)
	await _wait(0.3)
	await _shot("t5_ways")
	await _drag(Vector2(500, 300), Vector2(1000, 300))
	_check("이 창에서도 끌어서 넘김", _pager.at == JOB)
	_menu.settings_open()
	await _wait(0.5)
	await _shot("t6_settings")
	_tap(KEY_ESCAPE)
	await _wait(0.3)
	await _go(STAGE)
	Settings.set_flash(false)
	_tap(KEY_SPACE)
	await _wait(0.34)
	await _shot("t7_cut")
	await _wait(1.2)
	for i in 5:
		await _wait(1.5)
		_player.touched(_player.position + Vector2(20, 0))
	while not _run.waiting():
		await _wait(0.1)
	await _wait(1.0)
	await _shot("t8_fallen")
	_tap(KEY_ESCAPE)


func _tour_end() -> void:
	_check("결과에서 Esc로 스테이지 장", _menu.paging() and _pager.at == STAGE)
	print("시험 끝: 실패 %d" % _failed)
	get_tree().quit()


## 끝에서 끝까지 넘기며 한 장면을 그리는 데 걸린 시간을 잰다.
func _time_turning() -> void:
	var took: Array[float] = []
	for key: Key in [KEY_Q, KEY_Q, KEY_E, KEY_E, KEY_E, KEY_E, KEY_Q, KEY_Q]:
		_tap(key)
		for i in 18:
			var began := Time.get_ticks_usec()
			await get_tree().process_frame
			took.append((Time.get_ticks_usec() - began) / 1000.0)
	print("시험 넘기는 동안 한 장면에 평균 %.1f 밀리초, 가장 길 때 %.1f 밀리초" % [took.reduce(func(sum: float, one: float) -> float: return sum + one) / took.size(), took.max()])
