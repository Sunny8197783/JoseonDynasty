class_name GhostData
extends Resource
## 귀신 한 종류의 수치와 그림. 값은 넋길 해원굿의 귀신 목록(data/enemies.json)에서 가져왔다.

@export var title := ""
## 시작하기 전 귀신 정보에 적는 한마디
@export var hint := ""
@export var health := 12.0
## 초당 픽셀. 목록의 속도 ÷ 주인공 속도(4.0) × 270
@export var speed := 148.0
## 닿았을 때 주인공이 입는 피해. 지금은 무엇에 닿든 목숨 하나를 잃어 쓰이지 않는다.
@export var touch_damage := 2.0
@export var experience := 0.5
## 무거울수록 덜 밀린다. Ghost.HEAVY 이상이면 맞아도 멈칫하지 않고 다가온다.
@export var weight := 1.0
## 몸통 반지름(픽셀)
@export var radius := 15.0
@export var picture_scale := 0.37
## 그림에서 발이 닿는 점
@export var foot := Vector2(192, 336)
## 옷자락을 나부끼며 떠다니는가. 아니면 쿵쿵 걷는다.
@export var floats := true
## 보스는 밀리지 않고, 이름과 남은 체력이 화면에 보인다.
@export var boss := false
## 다가오는 것 말고 하는 짓. 없으면 다가오기만 한다.
@export var habit: GhostHabit
@export var drift: Texture2D
@export var reel: Texture2D
## 걸음 한 바퀴의 그림과, 한 장마다 나아가는 거리(픽셀)
@export var walk: Array[Texture2D] = []
@export var stride := 14.0
## habit이 쓰는 동작 이름과 그 그림들
@export var acts: Dictionary[StringName, Array] = {}
