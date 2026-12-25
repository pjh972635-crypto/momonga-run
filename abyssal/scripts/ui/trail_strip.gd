class_name TrailStrip
extends Control
## 걸음마다 얼마나 다쳤는지 한 줄로. 초록은 거의 안 다친 걸음, 붉은 것은 고비였던 걸음, 해골은 쓰러진 자리.

const SKULL := preload("res://assets/icons/horned-skull.svg")
const GAP := 4.0
## 막과 막 사이
const BREAK := 14.0

var trail: Array = []
var fallen := false
var cell := 24.0


static func create(lost: Array, dead: bool, wide: float, tall := 24.0) -> TrailStrip:
	var node := TrailStrip.new()
	node.trail = lost
	node.fallen = dead
	node.cell = tall
	node.custom_minimum_size.y = tall + 6.0
	node.custom_minimum_size.x = node._width()
	if node.custom_minimum_size.x > wide:
		node.cell *= wide / node.custom_minimum_size.x
		node.custom_minimum_size = Vector2(wide, node.cell + 6.0)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _spot(i: int) -> float:
	return i * (cell + GAP) + mini(i, DescentPlan.LAST) / DescentPlan.PACE * BREAK


func _width() -> float:
	return _spot(maxi(trail.size() + int(fallen), 1) - 1) + cell


func _draw() -> void:
	var from := (size.x - _width()) * 0.5
	for i in trail.size():
		var tone: Color = Daily.mark(trail[i])[2]
		var box := Rect2(from + _spot(i), 3.0, cell, cell)
		draw_rect(box, tone.darkened(0.3))
		draw_rect(Rect2(box.position, Vector2(cell, cell * 0.34)), tone)
		# 주인을 이긴 걸음에는 테를 두른다.
		if DescentPlan.is_lord(i + 1):
			draw_rect(box.grow(2.0), UiStyle.GOLD_BRIGHT, false, 2.0)
	if fallen:
		draw_texture_rect(SKULL, Rect2(from + _spot(trail.size()), 3.0, cell, cell), false, Color(1.0, 0.45, 0.42))
