class_name JobBook
extends Resource
## 직업 목록과, 그중 고른 것.

## 첫째는 처음부터 열려 있어야 한다.
@export var jobs: Array[Job] = []


## 고른 직업. 고른 적이 없거나 잠겨 있으면 첫째
func chosen() -> Job:
	var id: Variant = Save.part("choice").get("job")
	for job in jobs:
		if str(job.id) == str(id) and job.opened():
			return job
	return jobs[0]


## 고른다. 메뉴 화면에서는 이어서 asked.emit(&"job")를 부르면 서 있는 주인공이 바로 갈아입는다.
func choose(job: Job) -> void:
	Save.part("choice")["job"] = str(job.id)
	Save.write()
