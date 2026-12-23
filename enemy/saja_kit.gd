class_name SajaKit
extends Node2D
## 저승사자가 지니고 다니는 것: 먹 손과 웅덩이, 오랏줄, 머리 위에 뜨는 말, 쓰러질 때 떨어뜨리는 두루마리

const FONT := preload("res://ui/font/NanumBrushScript-Regular.ttf")
const SCROLL := preload("res://enemy/saja_scroll.png")
const PAPER := Color(0.96, 0.935, 0.875)
const INK := Color(0.09, 0.08, 0.095)
const WORDS := "네 이름이 여기 있다"
const WORDS_SIZE := 46
const WORDS_STAY := 2.0
## 말이 뜨는 높이와, 화면 가장자리에서 떨어지는 거리
const OVER_HEAD := 204.0
const MARGIN := Vector2(190, 150)
## 두루마리가 떨어지는 시간, 바닥에 놓여 있는 시간, 스러지는 시간
const FALL := 0.42
const LIE := 3.2
const DRY := 0.9
const SCROLL_WIDE := 124.0
## 쏟아진 넋불에 묻히지 않게 이만큼 옆으로 떨어진다.
const ASIDE := Vector2(128, 30)

var ink := SajaInk.new()
var rope := SajaRope.new()
## 두루마리를 펼친 적이 있는가
var opened := false

var _ghost: Ghost
var _words := Label.new()
var _told := false
var _dropped := false


func _init(ghost: Ghost) -> void:
	_ghost = ghost
	add_child(ink)
	add_child(rope)
	_words.text = WORDS
	_words.z_index = 5
	_words.modulate.a = 0.0
	_words.add_theme_font_override(&"font", FONT)
	_words.add_theme_font_size_override(&"font_size", WORDS_SIZE)
	_words.add_theme_color_override(&"font_color", INK)
	_words.add_theme_color_override(&"font_outline_color", PAPER)
	_words.add_theme_constant_override(&"outline_size", 14)
	add_child(_words)


func _physics_process(_delta: float) -> void:
	var seen := _ghost.pack.camera.seen()
	if not _told and GhostHabit.shown(_ghost):
		_told = true
		_tell()
	if _words.modulate.a > 0.0:
		var at := _ghost.global_position - Vector2(0.0, OVER_HEAD)
		_words.global_position = at.clamp(seen.position + MARGIN, seen.end - MARGIN) - _words.size * 0.5
	if _ghost.dead() and not _dropped:
		_dropped = true
		_drop()
	elif not _ghost.visible and not _dropped:
		queue_free()


## 붓으로 쓰듯 왼쪽부터 한 글자씩 나타난다.
func _tell() -> void:
	_words.visible_ratio = 0.0
	_words.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_words, "visible_ratio", 1.0, 0.7)
	tween.tween_property(_words, "modulate:a", 0.0, 0.5).set_delay(WORDS_STAY)


## 몸이 먹으로 풀리는 동안 이름 두루마리가 바닥에 떨어진다. 한동안 놓여 있다가 스러진다.
func _drop() -> void:
	_words.hide()
	ink.spill(_ghost.global_position, 210.0, 1.4)
	var scroll := Sprite2D.new()
	scroll.texture = SCROLL
	scroll.scale = Vector2.ONE * SCROLL_WIDE / SCROLL.get_width()
	add_child(scroll)
	scroll.z_index = 1
	scroll.rotation = 0.9
	var side := -_ghost.body.facing
	var tween := create_tween()
	scroll.global_position = _ghost.global_position + Vector2(20.0 * side, -88.0)
	tween.tween_property(scroll, "global_position:y", _ghost.global_position.y + ASIDE.y, FALL).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(scroll, "global_position:x", _ghost.global_position.x + ASIDE.x * side, FALL)
	tween.parallel().tween_property(scroll, "rotation", 0.0, FALL * 0.7)
	tween.tween_property(scroll, "modulate:a", 0.0, DRY).set_delay(LIE)
	tween.tween_callback(queue_free)
