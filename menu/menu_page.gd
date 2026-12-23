class_name MenuPage
extends Control
## 두루마리 한 장의 바탕. 칸을 늘어놓고 방향키로 옮겨 다니는 일을 맡는다. 새 장은 이것을 물려받아 _fill()에서 cells를 채운다.

## 메뉴에 일을 부탁한다. &"start"는 싸움 시작, &"job"은 서 있는 주인공 갈아입히기, &"reload"는 스테이지를 바꿔 다시 차리기
signal asked(action: StringName)
## 서 있는 주인공에게 이 직업의 옷을 입혀 본다.
signal tried(job: Job)
## 엽전을 썼다.
signal spent
## 다른 칸을 골랐다.
signal turned

## 사고 나서 이만큼은 다시 사지 않는다. 빠르게 두 번 눌러도 한 번만 산다.
const DEAF := 0.35

var cells: Array[MenuCell] = []
var at := 0
## 한 줄에 놓인 칸의 수
var across := 1

var _deaf := 0.0


func _ready() -> void:
	_fill()
	for i in cells.size():
		cells[i].pressed.connect(_press.bind(i))
		cells[i].chosen = i == at
	refresh()


func _process(delta: float) -> void:
	_deaf -= delta


## 칸을 만든다.
func _fill() -> void:
	pass


## 저장 파일을 읽어 보이는 것을 고친다. 이 장으로 넘어올 때와 엽전을 쓴 뒤에 부른다.
func refresh() -> void:
	queue_redraw()


## 이 장이 가운데로 왔다 / 떠났다.
func arrive() -> void:
	refresh()


func leave() -> void:
	pass


## 지금 가진 엽전으로 살 것이 있는가. 있으면 탭에 작은 엽전이 붙는다.
func can_buy() -> bool:
	return false


## 방향키. 더 갈 칸이 없으면 false를 돌려주고, 좌우라면 옆 장으로 넘어간다.
func move(way: Vector2i) -> bool:
	if cells.is_empty():
		return false
	@warning_ignore("integer_division")
	var to := Vector2i(at % across, at / across) + way
	if to.x < 0 or to.x >= across:
		return false
	var next := to.y * across + to.x
	if to.y >= 0 and next < cells.size():
		point(next)
	return true


## 스페이스나 엔터를 눌렀다 뗐다.
func pick() -> void:
	pass


## 한 칸을 고른다.
func point(index: int) -> void:
	if index == at and cells[index].chosen:
		return
	at = index
	for i in cells.size():
		cells[i].chosen = i == at
	turned.emit()
	refresh()


## 칸을 눌렀다. 이미 고른 칸이면 한 번 더 누른 것이다. 도감처럼 아직 아무 칸도 짚지 않은 장에서는 첫 칸도 처음 누른 것이다.
func _press(index: int) -> void:
	if index == at and cells[index].chosen:
		pick()
	else:
		point(index)
		_deaf = DEAF      # 두 번 빠르게 눌러 고르자마자 사지 않게


## 지금 사도 되는가. 되면 잠깐 귀를 막는다.
func _may_buy() -> bool:
	if _deaf > 0.0:
		return false
	_deaf = DEAF
	return true


## 샀다.
func _bought() -> void:
	refresh()
	spent.emit()
