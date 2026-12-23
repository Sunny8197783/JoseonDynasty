class_name NightPlan
extends Resource
## 한 판(하룻밤)의 짜임. 난이도는 art_source/night_plan.py의 표에서 고친다.

## 새벽까지의 시간(초)
@export var length := 600.0
## 마지막 보스와, 그 싸움터로 넘어가는 때(초). 이때부터는 보스를 쓰러뜨려야 날이 밝는다.
@export var last: GhostData
@export var last_at := 516.0
## 이른 차례로 적는다.
@export var hours: Array[NightHour] = []
@export var events: Array[NightEvent] = []
## 보통 귀신에 섞여 나오는 귀신들
@export var guests: Array[NightGuest] = []
## 밤이 깊었다가 밝아 오는 빛깔
@export var sky: Gradient
