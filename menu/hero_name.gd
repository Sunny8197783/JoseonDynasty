class_name HeroName
extends Control
## 서 있는 주인공 곁에 세로로 내려 쓴 직업 이름과, 무엇으로 싸우는지 한 줄.

const TALL := 104
const LINE := 32

var job: Job:
	set(to):
		job = to
		queue_redraw()


func _draw() -> void:
	if not job:
		return
	for i in job.title.length():
		Brush.write(self, job.title[i], 60.0, 92.0 + i * TALL * 0.92, TALL, Brush.INK, 0.5)
	var words := job.line.split(" ")      # 두 줄로 나눠 적는다
	var half := ceili(words.size() * 0.5)
	for i in 2:
		Brush.write(self, " ".join(words.slice(i * half, (i + 1) * half)), 126.0, 60.0 + i * LINE * 1.1, LINE, Color(Brush.INK, 0.82))
