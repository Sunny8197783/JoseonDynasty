class_name DemoTabs
extends DemoHands
## 두루마리의 다섯 장을 넘기고, 사고, 고르고, 끌어 보는 시험. demo_menu.gd가 차례에 맞춰 부른다.

enum { TRAINING, WEAPON, STAGE, JOB, CODEX }

@onready var _main: Main = get_parent()
@onready var _menu: MainMenu = $"../Menu"
@onready var _pager: Pager = $"../Menu/Page/Board/Pager"
@onready var _run: Run = $"../Run"
@onready var _player: Player = $"../Player"


func _page() -> MenuPage:
	return _pager.pages[_pager.at]


## 그 장으로 가서 가만히 멈출 때까지 기다린다.
func _go(index: int) -> void:
	_click(_pager._tabs[index])
	await _wait(0.45)


## 키, 탭, 화살표, 끌기로 장을 넘긴다.
func _turn_pages() -> void:
	_check("가운데 스테이지가 먼저 보임", _pager.at == STAGE)
	_tap(KEY_E)
	await _wait(0.08)
	await _shot("p6_turning")
	await _wait(0.3)
	_check("E로 다음 장", _pager.at == JOB and not _pager.turning())
	_tap(KEY_Q)
	_tap(KEY_Q)
	await _wait(0.4)
	_check("Q를 두 번 누르면 두 장 앞", _pager.at == WEAPON)
	_click(_pager._arrows[0])
	await _wait(0.4)
	_check("왼쪽 화살표로 앞 장", _pager.at == TRAINING and not _pager._arrows[0].visible)
	_tap(KEY_Q)
	await _wait(0.3)
	_check("첫 장에서는 더 넘어가지 않음", _pager.at == TRAINING)
	await _go(CODEX)
	_check("탭을 눌러 끝 장으로", _pager.at == CODEX and not _pager._arrows[1].visible)
	await _go(STAGE)
	await _drag(Vector2(900, 300), Vector2(860, 300))
	_check("조금 끌면 제자리로", _pager.at == STAGE and not _menu.cutting())
	await _drag(Vector2(900, 300), Vector2(600, 310))
	_check("왼쪽으로 끌면 다음 장", _pager.at == JOB)
	await _drag(_middle(_page().cells[1]), _middle(_page().cells[1]) + Vector2(260, 0))
	_check("칸 위에서 끌어도 넘어가고, 그 칸은 눌리지 않음", _pager.at == STAGE and _main.jobs.chosen().id == &"swordsman")
	_tap(KEY_RIGHT)
	await _wait(0.4)
	_check("한 칸뿐인 장에서 오른쪽은 옆 장으로", _pager.at == JOB and _page().at == 0)
	_tap(KEY_RIGHT)
	await _wait(0.2)
	_check("장 안에서는 옆 칸으로", _pager.at == JOB and _page().at == 1)
	_tap(KEY_RIGHT)
	await _wait(0.4)
	_check("끝 칸에서는 옆 장으로", _pager.at == CODEX and _player.job.id == &"swordsman")
	await _go(STAGE)
	var start: Control = _page().cells[0]
	_button(_middle(start), true)
	await _wait(0.1)
	_check("누르기만 해서는 시작하지 않음", not _menu.cutting())
	_button(Vector2(500, 200), false)
	await _wait(0.2)
	_check("밖에서 떼면 시작하지 않음", not _menu.cutting() and _pager.at == STAGE)
	_key(KEY_SPACE, true)
	await _wait(0.1)
	_check("스페이스도 뗄 때", not _menu.cutting())
	_tap(KEY_E)      # 누른 채 다른 장으로 가면 그 장의 것을 사지 않는다
	await _wait(0.4)
	_tap(KEY_Q)
	await _wait(0.4)
	await _leave_dragging()


## 장을 끄는 도중에 Esc로 나갔다 와도 스페이스가 먹는다.
func _leave_dragging() -> void:
	_button(Vector2(900, 300), true)
	for x: float in [880.0, 820.0]:
		var slide := InputEventMouseMotion.new()
		slide.position = Vector2(x, 300)
		slide.global_position = slide.position
		slide.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(slide)
		await get_tree().process_frame
	_check("끄는 중", _pager._dragging)
	_tap(KEY_ESCAPE)
	await _wait(1.0)
	_button(Vector2(820, 300), false)
	_tap(KEY_SPACE)
	await _wait(0.8)
	_check("끌다가 나갔다 와도 넘기던 것이 남지 않음", _menu.paging() and _pager.at == STAGE and not _pager.turning())


## 엽전이 없으면 아무것도 사지 못하고, 엽전이 음수가 되지 않는다.
func _buy_with_nothing() -> void:
	Save.part("purse")["coins"] = 29
	await _go(TRAINING)
	for i in 4:
		_tap(KEY_SPACE)
		await _wait(0.4)
	_check("엽전이 모자라면 못 사고 줄지도 않음", Purse.have() == 29 and Save.level_of(&"stat", &"power") == 0)
	await _shot("p1_training_poor")
	await _go(WEAPON)
	_page().point(7)
	await _wait(0.4)
	await _shot("p2_weapon_poor")
	_page().point(0)


## 수련: 산 만큼 줄고 오르며, 빠르게 두 번 눌러도 한 번만 산다.
func _train() -> void:
	Save.part("purse")["coins"] = 1000
	await _go(STAGE)
	await _go(TRAINING)
	_check("살 것이 있는 장에 엽전 표시", _pager._tabs[TRAINING].ready_to_buy and _pager._tabs[WEAPON].ready_to_buy and not _pager._tabs[STAGE].ready_to_buy)
	for i in 6:
		_tap(KEY_SPACE)
	await _wait(0.4)
	_check("연타해도 한 번만 삼", Save.level_of(&"stat", &"power") == 1 and Purse.have() == 970)
	_click(_page().cells[4])
	_click(_page().cells[4])
	await _wait(0.5)
	_check("칸을 두 번 빠르게 눌러도 고르기만 함", _page().at == 4 and Save.level_of(&"stat", &"pull") == 0)
	_click(_page()._buy)
	_click(_page()._buy)
	await _wait(0.5)
	_check("단추를 두 번 빠르게 눌러도 한 번만 삼", Save.level_of(&"stat", &"pull") == 1 and Purse.have() == 940)
	await _shot("p1_training")
	_click(_page().cells[3])
	await _wait(0.5)
	for i in 3:
		_tap(KEY_SPACE)
		await _wait(0.45)
	_check("한 단계짜리는 다 익히면 더 사지지 않음", Save.level_of(&"stat", &"vigor") == 1 and Purse.have() == 690)
	Save.forget()
	_check("파일에서 다시 읽어도 그대로", Purse.have() == 690 and Save.level_of(&"stat", &"power") == 1)


## 무구: 잠긴 것을 열면 다음 밤 첫 레벨업에 나온다.
func _open_weapon() -> void:
	await _go(WEAPON)
	await _shot("p2_weapon")
	var tiger: int = _page().relics.find_custom(func(it: Upgrade) -> bool: return it.id == &"tiger")
	_click(_page().cells[tiger])
	await _wait(0.4)
	await _shot("p2_weapon_locked")
	var before := Purse.have()
	_check("잠긴 무구는 카드로 나오지 않음", not _cards_now().has(&"tiger"))
	for i in 5:
		_tap(KEY_SPACE)
	await _wait(0.4)
	await _shot("p2_weapon_opening")
	_tap(KEY_SPACE)
	await _wait(0.8)
	_check("무구를 한 번만 사고 다음 밤에 나오게 적어 둠", Save.level_of(&"relic", &"tiger") == 1 and Purse.have() == before - 150 and Save.part("choice").get("new_relic") == "tiger")
	_check("열면 카드로 나옴", _cards_now().has(&"tiger"))


func _cards_now() -> Array:
	return _run.growth.choices.filter(_run.growth._can_take).map(func(card: Upgrade) -> StringName: return card.id)


## 직업: 잠긴 옷은 입어만 보고, 사면 그 직업으로 싸운다.
func _change_job() -> void:
	await _go(JOB)
	_check("검객으로 시작함", _player.job.id == &"swordsman")
	await _shot("p4_job")
	_tap(KEY_RIGHT)
	await _wait(0.4)
	_check("잠긴 직업은 입어만 봄", _player.job.id == &"shaman" and _main.jobs.chosen().id == &"swordsman")
	await _shot("p4_job_locked")
	await _go(STAGE)
	_check("장을 떠나면 도로 갈아입음", _player.job.id == &"swordsman")
	await _go(JOB)
	_tap(KEY_RIGHT)
	await _wait(0.4)
	var before := Purse.have()
	for i in 5:
		_tap(KEY_SPACE)
	await _wait(0.5)
	Save.forget()
	_check("사면 바로 그 직업으로", Purse.have() == before - 120 and _player.job.id == &"shaman" and _main.jobs.chosen().id == &"shaman")
	await _shot("p4_job_shaman")
	var new_one: String = Save.part("choice").get("new_relic", "")
	var offered := _run.growth.offer(99).map(func(card: Upgrade) -> StringName: return card.id)
	Save.part("choice")["new_relic"] = new_one      # 위에서 펴 보느라 써 버린 것을 되돌린다
	_check("카드의 모든 단계가 앞 단계와 다름", _run.growth.choices.all(DemoPilot.every_step_counts))
	_check("무당에게는 무당의 카드만 나옴", offered.has(&"big_bolt") and not offered.has(&"big_wave") and offered.has(&"more_bolts") and not offered.has(&"heaven"))
	_click(_page().cells[0])
	await _wait(0.5)
	_check("열린 직업은 누르면 바로 고름", _player.job.id == &"swordsman" and _main.jobs.chosen().id == &"swordsman")
	_click(_page().cells[1])
	await _wait(0.5)
	await _bolt_for_sword(new_one)


## 무당으로 천벌을 열면, 검객에게 나온다고 바르게 알린다. 시험이 끝나면 되돌린다.
func _bolt_for_sword(kept: String) -> void:
	await _go(WEAPON)
	var page := _page()
	Save.raise(&"relic", &"heaven")
	Save.part("choice")["new_relic"] = "heaven"
	page.point(page.relics.find_custom(func(it: Upgrade) -> bool: return it.id == &"heaven"))
	await _wait(0.4)
	_check("무당에게는 천벌이 검객의 카드라고 알림", page._news().begins_with("검객으로"))
	await _shot("p2_weapon_bolt")
	Save.part("owned")["relic"].erase("heaven")
	Save.part("choice")["new_relic"] = kept
	page.refresh()


## 도감: 만난 귀신과 얻은 깨달음만 보인다.
func _see_codex() -> void:
	Save.raise(&"awakening", &"stroke")
	Save.raise(&"awakening", &"dance")
	await _go(CODEX)
	await _shot("p5_ghosts")
	_click(_page().cells[0])
	await _wait(0.3)
	_check("첫 칸도 처음 누르면 짚어짐", _page().cells[0].chosen and not _page()._above)
	await _shot("p5_ghosts_first")
	_tap(KEY_UP)
	_tap(KEY_DOWN)
	_tap(KEY_RIGHT)
	await _wait(0.3)
	_check("아래로 내려가 귀신을 짚음", _page().at == 1 and _page().cells[1].chosen)
	_tap(KEY_UP)
	_tap(KEY_RIGHT)
	await _wait(0.3)
	_check("깨달음은 열여덟, 얻은 것은 둘", _page()._tabs[1].whole == 18 and _page()._tabs[1].found == 2)
	await _shot("p5_ways_how")
	_tap(KEY_DOWN)
	await _wait(0.3)
	await _shot("p5_ways")
	await _go(STAGE)
