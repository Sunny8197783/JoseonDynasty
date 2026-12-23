class_name Settings
## 소리, 음악, 흔들림, 번쩍임, 전체 화면. 바꾸는 즉시 듣고 보이고, 저장된다.

const LOUDEST := 10

static var volume := LOUDEST
## 음악만 따로 줄인 크기
static var music := LOUDEST
static var shake := true
## 끄면 흰 빛이 번쩍이는 대신 옅은 먹으로 보인다.
static var flash := true


## 저장된 설정을 읽어 맞춘다.
static func take_up() -> void:
	var saved := Save.part("settings")
	volume = _loud(saved.get("volume", LOUDEST))
	music = _loud(saved.get("music", LOUDEST))
	shake = saved.get("shake") != false
	flash = saved.get("flash") != false
	_set_loudness()
	if saved.get("full") == true and not OS.has_feature("web") and not full():
		set_full(true)


static func set_volume(to: int) -> void:
	volume = clampi(to, 0, LOUDEST)
	_set_loudness()
	_keep("volume", volume)


static func set_music(to: int) -> void:
	music = clampi(to, 0, LOUDEST)
	_set_loudness()
	_keep("music", music)


static func set_shake(on: bool) -> void:
	shake = on
	_keep("shake", on)


static func set_flash(on: bool) -> void:
	flash = on
	_keep("flash", on)


static func full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## 웹에서는 키나 클릭을 받은 그 순간에만 켤 수 있어서, 저장해 두었다가 켜지는 못한다.
static func set_full(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_keep("full", on)


static func _set_loudness() -> void:
	for bus: Array in [[0, volume], [AudioServer.get_bus_index(&"Music"), music]]:
		if bus[0] >= 0:
			AudioServer.set_bus_mute(bus[0], bus[1] == 0)
			AudioServer.set_bus_volume_db(bus[0], linear_to_db(pow(maxf(bus[1], 1.0) / LOUDEST, 1.6)))


## 저장 파일이 망가졌으면 가장 크게
static func _loud(saved: Variant) -> int:
	return clampi(int(saved), 0, LOUDEST) if saved is float or saved is int else LOUDEST


static func _keep(what: String, value: Variant) -> void:
	Save.part("settings")[what] = value
	Save.write()
