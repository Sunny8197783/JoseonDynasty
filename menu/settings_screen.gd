extends MenuScreen
## 설정. 좌우로 바꾸거나, 스페이스나 클릭으로 켜고 끈다.

enum { VOLUME, MUSIC, SHAKE, FLASH, FULL }

@onready var _list: MenuList = $Body/List


func _ready() -> void:
	super()
	_list.fill(["소리 크기", "음악 크기", "화면 흔들림", "번쩍임", "전체 화면"])
	for i in _list.rows.size():
		_list.rows[i].kind = MenuRow.Kind.STEPS if i in [VOLUME, MUSIC] else MenuRow.Kind.SWITCH
		_list.rows[i].most = Settings.LOUDEST
	_list.picked.connect(_on_picked)
	_list.turned.connect(_on_turned)
	_list.marked.connect(_set_volume)
	get_viewport().size_changed.connect(_show_values)      # 브라우저가 전체 화면을 스스로 끄기도 한다
	_show_values()


func _show_values() -> void:
	_list.rows[VOLUME].value = Settings.volume
	_list.rows[MUSIC].value = Settings.music
	_list.rows[SHAKE].value = int(Settings.shake)
	_list.rows[FLASH].value = int(Settings.flash)
	_list.rows[FULL].value = int(Settings.full())


func _on_turned(index: int, step: int) -> void:
	if index == VOLUME:
		_set_volume(index, Settings.volume + step)
	elif index == MUSIC:
		_set_volume(index, Settings.music + step)
	else:
		_switch(index, step > 0)


func _on_picked(index: int) -> void:
	if index not in [VOLUME, MUSIC]:
		_switch(index, not _list.rows[index].value)


func _switch(index: int, on: bool) -> void:
	match index:
		SHAKE:
			Settings.set_shake(on)
		FLASH:
			Settings.set_flash(on)
		FULL:
			if on != Settings.full():
				Settings.set_full(on)
	_show_values()


func _set_volume(index: int, to: int) -> void:
	if index == MUSIC:
		Settings.set_music(to)
	else:
		Settings.set_volume(to)
		$Try.play()      # 얼마나 큰지 바로 들린다
	_show_values()
