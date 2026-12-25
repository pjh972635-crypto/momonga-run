class_name WorldMinimap
extends Control
## 열린 세계의 지도. 구워 둔 땅의 빛깔 위에 찾은 곳과 다음 목적지를 찍는다.

const COLOR := preload("res://assets/world/world_chart.png")
const TURN := PI * 0.25
const SCALE := 1.5

var stage: HubStage
## 큰 지도: 세계 전체를 창에 맞춘다.
var whole := false
var picked: StringName

var _back := OrnateBox.make(Color(0.03, 0.03, 0.05, 0.9), Color.TRANSPARENT, 12.0)
var _frame := OrnateBox.make(Color.TRANSPARENT, UiStyle.GOLD_DIM, 12.0)


func _ready() -> void:
	clip_contents = true
	if not whole:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func unit() -> float:
	return minf(size.x, size.y) / 430.0 if whole else SCALE


func _middle() -> Vector2:
	if whole:
		return WorldPlan.RECT.get_center()
	return Vector2(stage.player.global_position.x, stage.player.global_position.z)


## 세계의 자리를 지도 위의 자리로.
func spot(at: Vector2) -> Vector2:
	return size * 0.5 + ((at - _middle()) * unit()).rotated(TURN)


static func icon_of(id: StringName) -> Texture2D:
	var place := WorldPlan.PLACES[id]
	match place.kind:
		WorldPlan.Kind.VILLAGE:
			return preload("res://assets/icons/campfire.svg")
		WorldPlan.Kind.DUNGEON:
			return Database.region(place.region).icon
		WorldPlan.Kind.HOME:
			return Homestead.ICON
	return preload("res://assets/icons/star-medal.svg")


static func tone_of(id: StringName) -> Color:
	var place := WorldPlan.PLACES[id]
	match place.kind:
		WorldPlan.Kind.VILLAGE:
			return Color(1.0, 0.82, 0.5)
		WorldPlan.Kind.DUNGEON:
			return Database.region(place.region).accent.lightened(0.3)
		WorldPlan.Kind.HOME:
			return Homestead.TONE
	return Color(0.7, 0.85, 1.0)


func _draw() -> void:
	if stage == null or stage.player == null:
		return
	draw_style_box(_back, Rect2(Vector2.ZERO, size))
	var k := unit()
	draw_set_transform(spot(WorldPlan.RECT.position), TURN, Vector2.ONE * k)
	draw_texture_rect(COLOR, Rect2(Vector2.ZERO, WorldPlan.RECT.size), false, Color(1.2, 1.17, 1.1))
	draw_set_transform(Vector2.ZERO)
	var mark := 15.0 if whole else 9.0
	for id in WorldPlan.PLACES:
		var at := spot(WorldPlan.PLACES[id].pos)
		if not Rect2(Vector2.ZERO, size).grow(20).has_point(at):
			continue
		if not Profile.found.has(String(id)):
			# 아직 가 보지 못한 곳은 안개에 덮여 있다.
			for ring in 4:
				draw_circle(at, (34.0 - ring * 7.0) * k * (1.0 if whole else 0.8), Color(0.05, 0.05, 0.08, 0.3), true, -1.0, true)
			UiStyle.HEAD_FONT.draw_string(get_canvas_item(), at + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if whole else 16, Color(0.7, 0.7, 0.78, 0.8))
			continue
		var tone := tone_of(id)
		if id == picked:
			draw_arc(at, mark + 9.0, 0, TAU, 32, UiStyle.GOLD_BRIGHT, 2.5, true)
		draw_circle(at, mark + 4.0, Color(0.04, 0.035, 0.05, 0.86), true, -1.0, true)
		draw_arc(at, mark + 4.0, 0, TAU, 28, tone, 1.6, true)
		draw_texture_rect(icon_of(id), Rect2(at - Vector2.ONE * mark * 0.8, Vector2.ONE * mark * 1.6), false, tone)
		if whole:
			var title := Homestead.name_of(id)
			var width := UiStyle.HEAD_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string_outline(UiStyle.HEAD_FONT, at + Vector2(-width * 0.5, mark + 23), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, 0.85))
			draw_string(UiStyle.HEAD_FONT, at + Vector2(-width * 0.5, mark + 23), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiStyle.TEXT)
	for villager: Villager in stage.villagers:
		if not whole:
			draw_circle(spot(Vector2(villager.position.x, villager.position.z)), 2.6, Color(0.6, 1.0, 0.7) if villager.has_news() else Color(0.95, 0.9, 0.75), true, -1.0, true)
	for pack: WildPack in stage.packs:
		if not pack.is_spent() and not pack.hidden and (whole or pack.position.distance_to(stage.player.global_position) < 60.0) and Profile.found.has(String(stage.near_place(pack.position))):
			draw_circle(spot(Vector2(pack.position.x, pack.position.z)), 4.6 if pack.strong else 3.2, Color(1.0, 0.42, 0.34), true, -1.0, true)
	if stage.lord:
		var at := spot(Vector2(stage.lord.position.x, stage.lord.position.z))
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		draw_circle(at, mark * 0.7 + 3.0 + pulse * 2.0, Color(WildPack.LORD_TONE, 0.3), true, -1.0, true)
		draw_circle(at, mark * 0.7 + 1.0, Color(0.06, 0.03, 0.1, 0.92), true, -1.0, true)
		draw_texture_rect(preload("res://assets/icons/horned-skull.svg"), Rect2(at - Vector2.ONE * mark * 0.6, Vector2.ONE * mark * 1.2), false, WildPack.LORD_TONE)
	if stage.siege:
		var at := spot(Vector2(stage.siege.position.x, stage.siege.position.z)) + Vector2(mark + 5.0, -mark - 4.0)
		draw_circle(at, 9.0 + 2.0 * sin(Time.get_ticks_msec() * 0.005), Color(Siege.TONE, 0.35), true, -1.0, true)
		draw_circle(at, 7.0, Color(0.06, 0.03, 0.1, 0.92), true, -1.0, true)
		draw_texture_rect(preload("res://assets/icons/vortex.svg"), Rect2(at - Vector2.ONE * 6.0, Vector2.ONE * 12.0), false, Siege.TONE.lightened(0.2))
	for event: RoadEvent in stage.roads:
		if whole or event.position.distance_to(stage.player.global_position) < 70.0:
			var at := spot(Vector2(event.position.x, event.position.z))
			draw_circle(at, 6.5, Color(0, 0, 0, 0.8), true, -1.0, true)
			draw_circle(at, 4.5, RoadEvent.TONES[event.data.kind], true, -1.0, true)
	var steed := stage.steed
	if steed and steed.state != Steed.State.RIDDEN and steed.state != Steed.State.AWAY:
		var at := spot(Vector2(steed.position.x, steed.position.z) if Steed.is_tame() or whole == false else WorldPlan.PLACES[steed.info.place].pos + Vector2(0, 6))
		draw_circle(at, 7.5, Color(0, 0, 0, 0.78), true, -1.0, true)
		draw_texture_rect(steed.info.icon, Rect2(at - Vector2.ONE * 6.0, Vector2.ONE * 12.0), false, steed.info.tone)
	_draw_requests(mark)
	_draw_goal()
	var facing := stage.player.forward()
	var dir := Vector2(facing.x, facing.z).rotated(TURN)
	var here := spot(Vector2(stage.player.global_position.x, stage.player.global_position.z))
	var grow := 1.5 if whole else 1.0
	draw_colored_polygon(PackedVector2Array([here + dir * 9.0 * grow, here + dir.rotated(2.5) * 7.0 * grow, here + dir.rotated(-2.5) * 7.0 * grow]), Color(1.0, 0.97, 0.8))
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))


## 맡은 부탁이 가리키는 곳: 푸른 마름모.
func _draw_requests(mark: float) -> void:
	var here := {}
	if stage.step:
		var at := spot(WorldPlan.PLACES[stage.step.place].pos) + Vector2(-mark - 6.0, -mark - 4.0)
		var tone: Color = StoryData.of(Profile.class_id).partner_color
		draw_circle(at, 8.0, Color(0, 0, 0, 0.8))
		draw_arc(at, 5.5, 0.0, TAU, 20, tone, 2.0)
		draw_circle(at, 2.4, tone.lightened(0.3))
	for request in RequestData.active():
		var id := request.goal_place()
		var at := spot(WorldPlan.PLACES[id].pos) + Vector2(mark + 6.0 + here.get(id, 0) * 11.0, -mark - 4.0)
		here[id] = here.get(id, 0) + 1
		var tone := Color(0.6, 1.0, 0.65) if request.is_ready() else Color(0.5, 0.85, 1.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)]), Color(0, 0, 0, 0.8))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(4.5, 0), at + Vector2(0, 6), at + Vector2(-4.5, 0)]), tone)


func _draw_goal() -> void:
	var goal := stage.destination()
	if goal == &"":
		return
	var at := spot(WorldPlan.PLACES[goal].pos)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	var edge := size * 0.5 - Vector2(14, 14)
	var way := at - size * 0.5
	if absf(way.x) > edge.x or absf(way.y) > edge.y:
		way = way.normalized()
		at = size * 0.5 + way * minf(edge.x / maxf(absf(way.x), 0.001), edge.y / maxf(absf(way.y), 0.001))
		draw_colored_polygon(PackedVector2Array([at + way * 9.0, at + way.rotated(2.4) * 8.0, at + way.rotated(-2.4) * 8.0]), UiStyle.GOLD_BRIGHT)
		return
	draw_arc(at, (24.0 if whole else 15.0) + beat * 4.0, 0, TAU, 32, Color(UiStyle.GOLD_BRIGHT, 1.0 - beat * 0.5), 2.2, true)
