class_name Night
extends CanvasModulate
## 하룻밤이 흐른다. 시간에 따라 귀신을 부르고 하늘빛을 바꾸고, 새벽까지 버티면 판을 끝낸다.

signal warned(words: String)
signal dawned

## 떼가 오기 전에 미리 알리는 시간
const WARN_BEFORE := 2.0
const DAYBREAK := Color(1.0, 0.985, 0.95)

@export var plan: NightPlan
@export var player: Player
@export var ghosts: GhostPack

## 이번 판에 버틴 시간(초)
var seconds := 0.0
var over := false

var _hour := 0
var _next_warning := 0
var _next_event := 0
var _next_guest := 0

@onready var _drum: AudioStreamPlayer = $Drum
@onready var _bell: AudioStreamPlayer = $Bell


func _ready() -> void:
	_set_pace()
	color = plan.sky.sample(0.0)


## 새벽까지 남은 시간(초)
func left() -> float:
	return maxf(plan.length - seconds, 0.0)


## 그 시각으로 건너뛴다. 이미 지난 떼는 오지 않는다.
func skip_to(when: float) -> void:
	seconds = when
	while _next_event < plan.events.size() and plan.events[_next_event].at < when:
		_next_event += 1
	_next_warning = _next_event


func _physics_process(delta: float) -> void:
	if over or player.fallen() or get_tree().paused:
		return
	seconds += delta
	color = plan.sky.sample(seconds / plan.length)
	_set_pace()
	_run_events()
	if seconds >= plan.length:
		_break_day()


func _set_pace() -> void:
	while _hour + 2 < plan.hours.size() and seconds >= plan.hours[_hour + 1].at:
		_hour += 1
	var from := plan.hours[_hour]
	var to := plan.hours[mini(_hour + 1, plan.hours.size() - 1)]
	var part := clampf(inverse_lerp(from.at, to.at, seconds), 0.0, 1.0) if to.at > from.at else 0.0
	ghosts.every = lerpf(from.every, to.every, part)
	ghosts.crowd = roundi(lerpf(from.crowd, to.crowd, part))
	ghosts.toughness = lerpf(from.toughness, to.toughness, part)
	ghosts.haste = lerpf(from.haste, to.haste, part)
	if _next_guest < plan.guests.size() and seconds >= plan.guests[_next_guest].at:
		ghosts.guests.append(plan.guests[_next_guest])
		_next_guest += 1


func _run_events() -> void:
	while _next_warning < plan.events.size() and seconds >= plan.events[_next_warning].at - WARN_BEFORE:
		var words := plan.events[_next_warning].warning
		_next_warning += 1
		if words != "":
			warned.emit(words)
			_drum.play()
	while _next_event < plan.events.size() and seconds >= plan.events[_next_event].at:
		var event := plan.events[_next_event]
		_next_event += 1
		ghosts.call_many(event.kind, event.count, event.sides)


func _break_day() -> void:
	over = true
	_bell.play()
	create_tween().tween_property(self, "color", DAYBREAK, 1.4)
	ghosts.scatter()
	dawned.emit()
