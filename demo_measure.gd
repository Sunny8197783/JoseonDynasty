extends Node
## 깨달음이 얼마나 센지 재는 자동 시험. "measure=whirl"이면 그 무기만 익히고 깨달은 채로 초당 피해를 잰다.
## 죽지 않는 귀신 떼 속을 달리며 잰다. "solo"를 더하면 떼 대신 두억시니 하나와, "base"를 더하면 깨닫지 않고, "deep"을 더하면 무기를 끝까지 익히고.

## 떼가 다 모일 때까지 기다렸다가 잰다.
const WARM := 9.0
const SPAN := 18.0
const CROWD := 55

@export var awakenings: Awakenings
@export var ghosts: GhostPack
@export var souls: Souls

var _clock := 0.0
var _until_look := 0.0
var _sum := 0.0
var _hits := 0
var _path: WeaponPath
var _way := ""
var _solo := false
var _plain := false


func _ready() -> void:
	set_physics_process(false)
	var asked := OS.get_cmdline_user_args()
	for word in asked:
		if word.begins_with("measure="):
			_way = word.trim_prefix("measure=")
	if not _way:
		return
	_set_up.call_deferred(asked)


## Main이 판을 연 뒤에 밤을 세우고 귀신 떼를 갖춘다.
func _set_up(asked: PackedStringArray) -> void:
	seed(4)
	_solo = asked.has("solo")
	_plain = asked.has("base")
	_path = $"../DemoAwaken"._path_with(_way)
	$"../DemoAwaken"._arm(_path.weapon)
	awakenings.night.process_mode = PROCESS_MODE_DISABLED
	awakenings.player.health.endless = true
	awakenings.growth.first_need = 1e9      # 레벨이 올라 멈추지 않게
	ghosts.toughness = 1e7
	ghosts.every = 0.04
	ghosts.crowd = 0 if _solo else CROWD
	ghosts.hit.connect(_on_hit)
	if _solo:
		_call_boss()
	if not _plain:
		awakenings.wake(_path, _path.way(_way))
	set_physics_process(true)


func _call_boss() -> void:
	var boss := ghosts.call_at(preload("res://enemy/dueok.tres"), awakenings.player.position + Vector2(260, 0))
	boss._health = 1e8
	boss._full = 1e8


func _on_hit(_ghost: Ghost, strike: Strike) -> void:
	if strike.weapon == _path.weapon and _clock > WARM:
		_sum += strike.damage
		_hits += 1


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock > WARM + SPAN:
		print("세기 %s %s %s: 초당 %.1f, 맞힘 초당 %.1f" % [_way, "하나" if _solo else "떼", "깨닫기 전" if _plain else "깨달음", _sum / SPAN, _hits / SPAN])
		get_tree().quit()
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = 0.3
		var way := DemoPilot.dodge(awakenings.player, ghosts, souls)
		if _solo:      # 보스 곁을 맴돈다
			var gap := ghosts.nearest(awakenings.player.position) - awakenings.player.position
			way = (gap.normalized() * (gap.length() - 170.0) / 90.0 + gap.normalized().orthogonal() + way * 0.5).normalized()
		for action: StringName in [&"left", &"right", &"up", &"back"]:
			Input.action_release(action)
		if absf(way.x) > 0.35:
			Input.action_press(&"right" if way.x > 0.0 else &"left")
		if absf(way.y) > 0.35:
			Input.action_press(&"back" if way.y > 0.0 else &"up")
