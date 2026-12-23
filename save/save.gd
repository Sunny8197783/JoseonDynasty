class_name Save
## 저장 파일 하나. 기록, 설정, 고른 스테이지, 열어 둔 것(무구·수호신·능력치·스테이지)을 담는다.
## 모르는 칸은 지우지 않고 그대로 되쓴다. 그래서 새 탭이 칸을 더해도 예전 저장 파일이 그대로 열린다.

const VERSION := 2

## 시험할 때는 진짜 기록을 건드리지 않게 다른 파일을 쓴다.
static var path := "user://save.json"

static var _data := {}
static var _ready := false
## 파일이 있는데 읽지 못했다. 멀쩡한 기록을 빈 기록으로 덮지 않게 이번에는 쓰지 않는다.
static var _locked := false


## 이름이 붙은 칸 하나. 없거나 망가졌으면 빈 칸을 만든다.
static func part(title: String) -> Dictionary:
	if not _ready:
		_read()
	if not _data.get(title) is Dictionary:
		_data[title] = {}
	return _data[title]


## 한 판을 시작했다. 도중에 창을 닫아도 판 수에 든다.
static func begin_night(stage: StringName) -> void:
	_note(stage, {"count": count(stage) + 1})


## 여기까지 버텼다. 멈추거나 창을 닫을 때마다 적어도 된다.
static func keep_time(stage: StringName, seconds: float) -> void:
	if seconds > best(stage):
		_note(stage, {"best": seconds})


## 새벽을 봤다.
static func add_dawn(stage: StringName) -> void:
	_note(stage, {"dawns": dawns(stage) + 1})


## 지금까지 한 판 수. stage를 비우면 모든 스테이지를 더한다.
static func count(stage := &"") -> int:
	if stage:
		return int(_night(stage, "count"))
	var all := 0
	for id: String in part("nights"):
		all += count(StringName(id))
	return all


## 가장 오래 버틴 시간(초)
static func best(stage: StringName) -> float:
	return _night(stage, "best")


## 새벽을 본 밤의 수
static func dawns(stage: StringName) -> int:
	return int(_night(stage, "dawns"))


## 열어 둔 것의 단계. 0이면 아직 잠겨 있다. kind는 &"relic", &"guardian", &"stat", &"stage"처럼 탭마다 하나씩 정한다.
static func level_of(kind: StringName, id: StringName) -> int:
	var kinds: Variant = part("owned").get(str(kind))
	return int(_number(kinds.get(str(id)))) if kinds is Dictionary else 0


## 하나를 열거나 한 단계 올린다.
static func raise(kind: StringName, id: StringName) -> void:
	var now := level_of(kind, id) + 1
	var owned := part("owned")
	if not owned.get(str(kind)) is Dictionary:
		owned[str(kind)] = {}
	owned[str(kind)][str(id)] = now
	write()


## 다 쓴 것을 확인한 뒤에 바꿔치기한다. 쓰다가 꺼지거나 디스크가 가득 차도 예전 파일이 남는다.
static func write() -> void:
	if not _ready:
		_read()
	if _locked:
		return
	var words := JSON.stringify(_data, "\t")
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file:
		push_warning("저장하지 못했다: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(words)
	file.close()
	if FileAccess.get_file_as_string(path + ".new") != words:
		push_warning("저장하지 못했다: 끝까지 적히지 않았다")
		return
	var error := DirAccess.rename_absolute(path + ".new", path)
	if error != OK:
		push_warning("저장하지 못했다: %s" % error_string(error))


## 다음에 쓸 때 파일에서 다시 읽는다.
static func forget() -> void:
	_data = {}
	_ready = false


static func _read() -> void:
	_ready = true
	_locked = false
	_data = {}
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if not file:
			_locked = true
			push_warning("저장 파일을 읽지 못했다: %s" % error_string(FileAccess.get_open_error()))
			return
		var words := file.get_as_text()
		file.close()
		var reader := JSON.new()
		if reader.parse(words) == OK and reader.data is Dictionary:
			_data = reader.data
			if int(_number(_data.get("version"))) < VERSION:      # 옮기기 전의 파일을 옆에 남겨 둔다
				DirAccess.copy_absolute(path, path + ".v%d.bak" % int(_number(_data.get("version"))))
				SaveLift.lift(_data)
		elif DirAccess.rename_absolute(path, path + ".broken") != OK:      # 망가진 파일은 옆에 남겨 두고 새로 시작한다
			_locked = true
	_data["version"] = maxi(VERSION, int(_number(_data.get("version"))))


## 기록에서 이 칸들만 고친다.
static func _note(stage: StringName, what: Dictionary) -> void:
	var nights := part("nights")
	if not nights.get(str(stage)) is Dictionary:
		nights[str(stage)] = {}
	(nights[str(stage)] as Dictionary).merge(what, true)
	write()


static func _night(stage: StringName, what: String) -> float:
	var night: Variant = part("nights").get(str(stage))
	return maxf(_number(night.get(what)), 0.0) if night is Dictionary else 0.0


static func _number(value: Variant) -> float:
	return float(value) if value is float or value is int else 0.0
