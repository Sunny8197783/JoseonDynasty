extends MenuScreen
## 직업 고르기. 고르면 그 직업이 무엇으로 싸우는지 보이고, 왼쪽에 서 있는 주인공이 바로 갈아입는다.

@export var jobs: JobBook

var _open: Array[Job] = []

@onready var _list: MenuList = $Body/List


func _ready() -> void:
	super()
	_open.assign(jobs.jobs.filter(func(job: Job) -> bool: return job.opened()))
	var titles := PackedStringArray()
	for job in _open:
		titles.append(job.title)
	_list.at = _open.find(jobs.chosen())
	_list.fill(titles)
	_list.picked.connect(_choose)
	_show()


func _choose(index: int) -> void:
	if _open[index] == jobs.chosen():      # 이미 고른 것을 한 번 더 누르면 정한 것이다
		closed.emit()
		return
	jobs.choose(_open[index])
	$Pick.play()
	asked.emit(&"job")
	_show()


func _show() -> void:
	($Body/Portrait as TextureRect).texture = jobs.chosen().portrait
	($Body/Line as Label).text = jobs.chosen().line
