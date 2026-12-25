class_name NightMoon
extends Control
## 밤의 달. 밤이 깊어질수록 차오르고 붉어진다. 본래의 심연에서는 테두리만 남는다.

const PALE := Color(0.93, 0.89, 0.76)
const BLOOD := Color(0.93, 0.3, 0.26)
const STEPS := 40

var night := 0:
	set(value):
		night = value
		queue_redraw()


static func create(on: int, across: float) -> NightMoon:
	var node := NightMoon.new()
	node.night = on
	node.custom_minimum_size = Vector2.ONE * across
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func tone(on: int) -> Color:
	return Color(1.0, 0.72, 0.42) if on < 0 else PALE.lerp(BLOOD, clampf((on - 1.0) / (Night.MAX - 1.0), 0.0, 1.0))


func _draw() -> void:
	paint(self, size * 0.5, minf(size.x, size.y) * 0.4, night)


## 차오른 만큼. 0이면 테두리만, 1이면 보름.
static func fullness(on: int) -> float:
	return clampf(float(on) / Night.MAX, 0.0, 1.0)


static func paint(on: CanvasItem, middle: Vector2, reach: float, deep: int) -> void:
	var color := tone(deep)
	var full := fullness(deep)
	for i in 5:
		on.draw_circle(middle, reach * (1.0 + 0.055 * i), Color(color, 0.028 + 0.03 * full), true, -1.0, true)
	on.draw_circle(middle, reach, Color(0.06, 0.055, 0.09), true, -1.0, true)
	if deep > 0:
		var edge: PackedVector2Array = []
		for i in STEPS + 1:
			var a := PI * (float(i) / STEPS - 0.5)
			edge.append(middle + Vector2(cos(a), sin(a)) * reach)
		for i in range(STEPS, -1, -1):
			var a := PI * (float(i) / STEPS - 0.5)
			edge.append(middle + Vector2(cos(a) * (1.0 - 2.0 * full), sin(a)) * reach)
		on.draw_colored_polygon(edge, color.darkened(0.06))
		if reach > 40.0:
			# 바다라고 부르는 얼룩. 빛이 닿은 데만 보인다.
			for spot: Vector3 in [Vector3(0.42, -0.36, 0.17), Vector3(0.6, 0.1, 0.12), Vector3(0.3, 0.42, 0.2), Vector3(-0.1, -0.05, 0.22), Vector3(-0.45, 0.35, 0.15), Vector3(-0.42, -0.42, 0.13)]:
				var side := (1.0 - 2.0 * full) * sqrt(1.0 - spot.y * spot.y)
				if spot.x - spot.z > side:
					on.draw_circle(middle + Vector2(spot.x, spot.y) * reach, spot.z * reach, Color(color.darkened(0.3), 0.5), true, -1.0, true)
	elif deep < 0:
		on.draw_circle(middle, reach * 0.34, Color(color, 0.9), true, -1.0, true)
		on.draw_circle(middle, reach * 0.55, Color(color, 0.2), true, -1.0, true)
	on.draw_arc(middle, reach, 0.0, TAU, 64, Color(color, 0.8), maxf(1.4, reach * 0.018), true)
