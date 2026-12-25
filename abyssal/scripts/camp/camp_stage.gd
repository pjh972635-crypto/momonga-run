class_name CampStage
extends Stage
## 등불 야영지: 심연의 입을 품은 절벽. 한 판과 한 판 사이에 쉬고, 고치고, 이야기하는 곳이다.
## 널빤지 끝에서 뛰어내리면 다음 판이 시작된다.

const NAME := "등불 야영지"
const NOTE := "심연의 가장자리"
const REACH := 2.2
const STRIDE := 1.2
const ZOOM := 1.22
## 짝과 나누는 말 사이의 간격(초)
const CHAT_GAP := 22.0

const FIRE := Vector3(7.2, 0, 7.2)
const JUMP := Vector3(3.0, 0, 3.0)
const MOUTH := Vector3(-4.0, 0, -4.0)
const START := Vector3(5.2, 0, 4.6)
## 모닥불 둘레의 자리. 앞의 것부터 찬다.
const SEATS: Array[Vector2] = [Vector2(9.9, 6.3), Vector2(6.1, 9.8), Vector2(9.7, 8.9), Vector2(8.5, 4.6), Vector2(4.4, 8.4)]
## [조각, x, z, 각도, 충돌 반경]
const PIECES: Array[Array] = [
	["camp_cliff", 0.0, 0.0, 0, 0.0], ["camp_worn", 0.0, 0.0, 0, 0.0],
	["camp_fire", 7.2, 7.2, 0, 0.95], ["camp_plank", 2.6, 2.6, 225, 0.0],
	["camp_seat", 10.5, 6.0, 70, 0.0], ["camp_seat", 5.8, 10.5, 15, 0.0], ["camp_seat", 10.3, 9.4, 40, 0.0],
	["gen_forge", -10.6, 5.0, 45, 1.7], ["gen_altar", -5.4, 7.8, 20, 1.5], ["gen_signpost", -2.2, 11.9, 40, 0.3],
	["gen_pier", 2.4, -4.0, 90, 0.0], ["camp_rod", 0.3, -4.6, 262, 0.0], ["camp_board", 4.9, -6.4, 62, 0.5],
	["gen_book_stand", 11.6, -9.2, 20, 1.2], ["gen_mirror", 12.5, -1.4, -35, 0.6],
	["camp_tent_red", 12.3, 3.2, 20, 1.4], ["camp_tent_blue", 1.8, 12.4, 62, 1.4], ["camp_tent_moss", 7.6, -12.0, 40, 1.4], ["camp_tent_gold", -11.7, 12.0, 60, 1.4],
	["gen_trilith", -11.4, -11.4, 45, 0.0], ["gen_crag_dark", -13.4, -8.6, 30, 1.2], ["gen_crag_dark", -8.4, -13.4, 200, 1.2],
	["gen_lamp_post", 2.9, -1.4, 225, 0.25], ["gen_lamp_post", -6.4, 3.1, 45, 0.25], ["gen_lamp_post", 8.8, -9.4, 0, 0.25],
	["camp_line", 9.2, 0.6, 45, 0.0], ["camp_line", 0.4, 9.4, 45, 0.0],
	["gen_cart", -12.4, 1.6, 10, 1.1], ["gen_hay", -8.8, 13.0, 30, 0.6], ["gen_net_rack", 5.6, -9.2, 100, 0.0],
	["gen_dead_tree", 12.9, -11.0, 0, 0.5], ["gen_pine", -13.0, -13.0, 40, 0.6], ["gen_pine", -13.2, 6.6, 0, 0.5], ["gen_pine", 4.4, -13.2, 80, 0.5],
	["crates_stacked", 13.0, 7.2, 15, 0.8],
	["gen_boulder_dark", 12.8, 12.8, 0, 1.0], ["gen_bush", -3.6, 13.2, 0, 0.0], ["gen_bush", 13.1, 0.9, 0, 0.0],
	["gen_tuft_void", 3.2, 5.6, 0, 0.0], ["gen_tuft_void", -10.9, -4.2, 0, 0.0], ["gen_tuft_void", -3.4, -11.6, 0, 0.0], ["gen_tuft_void", 8.6, -3.4, 0, 0.0],
	["gen_tuft", 10.4, 11.8, 0, 0.0], ["gen_tuft", -6.4, 10.8, 0, 0.0], ["gen_tuft", 9.4, -7.0, 0, 0.0], ["gen_flowers_blue", 11.6, 7.4, 0, 0.0], ["gen_flowers_blue", 3.4, 10.4, 0, 0.0],
]
## 뒤편 테를 따라 선 전리품 자리: 지역 순서대로
const TROPHIES: Array[Vector2] = [Vector2(-12.3, 0.2), Vector2(-12.3, -2.4), Vector2(-12.3, -5.0), Vector2(-12.3, -7.6), Vector2(-7.6, -12.3), Vector2(-5.0, -12.3), Vector2(-2.4, -12.3), Vector2(0.2, -12.3)]
const STRAW := Vector3(-7.6, 0, 11.4)

## 다가가면 쓸 수 있는 것들: {title, pos, reach, kind, action}
var stations: Array[Dictionary] = []
var villagers: Array[Villager] = []
var spots: Array[FellowSpot] = []
var bar: HBoxContainer
var tags := NameTags.new()
var straw: StrawMan
## 심연으로 뛰어내리는 중인가
var leaping := false

var _near: Dictionary = {}
var _quiet := 7.0
var _tick := 0.0
var _fire_tag := {}
var _fish_tag := {}
var _trophy_tag := {}
var _codex_chip: Button
var _coop_chip: Button


static func region() -> RegionData:
	var made: RegionData = Database.region(&"void").duplicate()
	made.id = &"camp"
	made.display_name = NAME
	made.subtitle = NOTE
	made.floors = {"gen_camp_ground": 5.0, "gen_camp_path": 1.4} as Dictionary[String, float]
	made.walls = {"gen_camp_edge": 1.0} as Dictionary[String, float]
	made.corner_pillar = "gen_boulder_dark"
	made.wall_decor = {} as Dictionary[String, float]
	made.lamp = ""
	made.ledge_trim = "gen_ledge_void"
	made.tint = Color(0.66, 0.6, 0.54)
	made.saturation = 1.0
	made.cover_amount = 0.0
	made.glow = RegionData.Glow.NONE
	made.light_color = Color(1.0, 0.74, 0.5)
	made.flame_inner = Color(1.0, 0.85, 0.45)
	made.flame_outer = Color(1, 0.422, 0.193)
	made.ambient_color = Color(0.56, 0.55, 0.72)
	made.ambient_energy = 0.72
	made.background = Color(0.018, 0.016, 0.036)
	made.fog_color = Color(0.052, 0.046, 0.09)
	made.fog_density = 0.008
	made.moon_color = Color(0.74, 0.78, 1.0)
	made.moon_energy = 0.72
	made.weather = RegionData.Weather.STARS
	return made


func _build() -> void:
	layout = DungeonLayout.camp()
	var place := region()
	layout._region = place
	dungeon.build(layout, 7, place)
	var pieces: Array = PIECES.map(func(item: Array) -> Array: return ["gen_" + item[0] if String(item[0]).begins_with("camp_") else item[0], item[1], item[2], item[3], item[4]])
	for i in TROPHIES.size():
		var turn := 90.0 if i < 4 else 0.0
		pieces.append(["gen_trophy_stand", TROPHIES[i].x, TROPHIES[i].y, turn, 0.6])
		var won := RegionData.ordered()[i]
		if is_won(won.id):
			pieces.append(["gen_trophy_" + won.id, TROPHIES[i].x, TROPHIES[i].y, turn, 0.0])
	dungeon.furnish(0, pieces)
	dungeon.brighten(1.4)


## 야영지에는 쫓아오는 적이 없어 길찾기 지도가 필요 없다.
func _bake() -> void:
	pass


func _start_position() -> Vector3:
	return START


func _populate() -> void:
	player.stride = STRIDE
	camera_rig.zoom = ZOOM
	player.face_direction(MOUTH - START)
	_rise()
	_moon()
	_below()
	_embers()
	tags.who = player
	tags.top = 74.0 if Controls.touch else 62.0
	ui.hud.add_child(tags)
	ui.hud.camp = self
	_places()
	_people()
	gather_fellows()
	_quick_bar()
	_warn_full_bag.call_deferred()
	Coop.setting_out.connect(leap)
	Coop.changed.connect(_mark_coop)
	_mark_coop()
	_answer_invite.call_deferred()
	Sfx.music(&"music_ambient")
	if not _tell_tale():
		ui.hud.show_banner(NAME, "돌아온 것을 환영한다" if Profile.runs else NOTE)


## 어느 직업으로든 돌파한 곳인가.
static func is_won(id: StringName) -> bool:
	return Profile.region_clears.get(String(id), 0) > 0


# --- 놓기 ---

## 구덩이에서 피어오르는 빛 알갱이.
func _rise() -> void:
	var motes := CPUParticles3D.new()
	motes.amount = [16, 32, 46][Settings.values.quality]
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(5.0, 0.2, 5.0)
	motes.direction = Vector3.UP
	motes.spread = 12.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.35
	motes.initial_velocity_max = 1.1
	motes.scale_amount_min = 0.05
	motes.scale_amount_max = 0.2
	motes.color = Color(0.62, 0.64, 1.0, 0.75)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	motes.color_ramp = ramp
	motes.mesh = Vfx.sized_soft_mesh()
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = MOUTH + Vector3.DOWN * 1.4
	motes.set_meta(&"grounded", true)
	add_child(motes)


## 구덩이 안에 뜬 달. 내려갈 밤만큼 차고 붉다. 아직 아무 밤도 열지 못했으면 뜨지 않는다.
func _moon() -> void:
	var on := Profile.night_now()
	if Profile.open_night() <= 0 or on < 0:
		return
	var holder := Node3D.new()
	# 뛰어내리는 길을 비켜, 널빤지 왼쪽에 잠긴 듯 떠 있다.
	holder.position = MOUTH + Vector3(-0.6, -0.9, 2.0)
	add_child(holder)
	var ball := SphereMesh.new()
	ball.radius = 0.8
	ball.height = 1.6
	var moon := MeshInstance3D.new()
	moon.mesh = ball
	var paint := ShaderMaterial.new()
	paint.shader = PlayerLook.MOON
	paint.set_shader_parameter(&"tone", NightMoon.tone(on).lerp(Color(0.5, 0.45, 0.55), 0.3).darkened(0.12))
	paint.set_shader_parameter(&"phase", acos(1.0 - 2.0 * NightMoon.fullness(on)) / PI)
	moon.material_override = paint
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(moon)
	var light := OmniLight3D.new()
	light.light_color = NightMoon.tone(on)
	light.light_energy = 0.4 + 0.7 * NightMoon.fullness(on)
	light.omni_range = 6.5
	holder.add_child(light)
	var drift := holder.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(holder, "position:y", 0.3, 3.4).as_relative()
	drift.tween_property(holder, "position:y", -0.3, 3.4).as_relative()


## 절벽 아래: 깊은 안개와, 앞서 내려간 이들의 등불이 남은 바위 조각들.
const ISLES: Array[Array] = [["a", 19.0, -4.5, 4.0, 0.9], ["b", 8.0, -6.0, 20.5, 1.1], ["c", 18.5, -6.5, 14.5, 1.2], ["a", -3.5, -5.0, 19.0, 0.8], ["b", 21.0, -7.5, -6.0, 1.2], ["c", -10.0, -7.0, 17.0, 1.0], ["a", 25.0, -10.0, 9.0, 1.3], ["b", 14.0, -11.0, 27.0, 1.5], ["b", -19.0, -6.0, 6.0, 1.2], ["a", 5.0, -6.0, -19.5, 1.1], ["c", -18.5, -5.0, -9.0, 1.1], ["b", -8.0, -7.0, -20.0, 1.3]]

func _below() -> void:
	var mist := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(130, 130)
	mist.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/abyss_below.gdshader")
	mist.material_override = paint
	mist.position.y = -15.0
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.set_meta(&"grounded", true)
	add_child(mist)
	for i in ISLES.size():
		var isle := RegionProps.node("gen_camp_isle_" + ISLES[i][0], ISLES[i][4], 0.8)
		isle.position = Vector3(ISLES[i][1], ISLES[i][2], ISLES[i][3])
		isle.rotation.y = i * 1.7
		isle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isle.set_meta(&"grounded", true)
		add_child(isle)
		var drift := isle.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		drift.tween_property(isle, "position:y", 0.35, 3.0 + i * 0.35).as_relative()
		drift.tween_property(isle, "position:y", -0.35, 3.0 + i * 0.35).as_relative()


## 모닥불에서 튀는 불티.
func _embers() -> void:
	var sparks := CPUParticles3D.new()
	sparks.amount = [10, 18, 26][Settings.values.quality]
	sparks.lifetime = 2.6
	sparks.preprocess = 2.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.35
	sparks.direction = Vector3.UP
	sparks.spread = 24.0
	sparks.gravity = Vector3(0.25, 0.7, -0.15)
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.9
	sparks.scale_amount_min = 0.03
	sparks.scale_amount_max = 0.09
	sparks.color = Color(1.0, 0.62, 0.25)
	sparks.color_ramp = Vfx.fade_ramp()
	sparks.mesh = Vfx.sized_soft_mesh()
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.position = FIRE + Vector3.UP * 0.9
	add_child(sparks)


func _places() -> void:
	_add_station("심연으로 뛰어내린다", JUMP, descend, 2.6, 1.7)
	_add_station("대장간", Vector3(-9.4, 0, 6.2), func() -> void: ui.show_modal(SmithMenu.new()))
	_add_station("도감", Vector3(11.0, 0, -7.7), func() -> void: ui.show_modal(CodexMenu.new()))
	_add_station("거울", Vector3(11.9, 0, -0.6), func() -> void: ui.open_inventory(4), 3.0, 1.7)
	_add_station("직업의 제단", Vector3(-4.8, 0, 9.4), _open_classes)
	_add_station("옛길", Vector3(-2.0, 0, 11.5), open_regions, 3.2)
	_add_station("심연 낚시", Vector3(3.9, 0, -4.4), open_angling, 2.8, 1.8)
	_fish_tag = tags.tags.back()
	refresh_catch()
	stations.append({"title": "모닥불에 앉는다", "pos": FIRE, "reach": 2.1, "kind": &"fire", "action": _sit})
	_fire_tag = tags.add(FIRE + Vector3.UP * 1.7, "모닥불")
	_mark_fire()
	straw = StrawMan.stand(STRAW)
	add_child(straw)
	straw.tag = tags.add(STRAW + Vector3.UP * 2.7, "허수아비")
	_trophies()


func _add_station(title: String, pos: Vector3, action: Callable, label_height := 3.0, reach := REACH) -> void:
	stations.append({"title": title, "pos": pos, "reach": reach, "kind": &"place", "action": action})
	tags.add(pos + Vector3.UP * label_height, title)


func _people() -> void:
	for npc: NpcData in Database.table("npcs").values():
		var villager := Villager.create(npc)
		villager.position = Vector3(npc.spot.x, 0, npc.spot.y)
		add_child(villager)
		villagers.append(villager)
		villager.tag = tags.add(villager.position + Vector3.UP * 2.7, npc.display_name)
		villager.refresh()
		stations.append({"title": UiStyle.particle(npc.display_name, "과", "와") + " 이야기한다", "pos": villager.position, "reach": 2.3, "kind": &"npc", "action": _talk.bind(villager)})


## 돌파한 곳의 전리품이 늘 때마다, 짝이 그것을 보며 한마디 한다.
func _trophies() -> void:
	stations = stations.filter(func(s: Dictionary) -> bool: return s.kind != &"trophy")
	tags.tags.erase(_trophy_tag)
	var scene := _trophy_tale()
	if scene == "":
		return
	var index := RegionData.ordered().find_custom(func(r: RegionData) -> bool: return scene == "home." + r.id)
	var at := TROPHIES[index] if index >= 0 else TROPHIES[3]
	var pos := Vector3(at.x, 0, at.y)
	stations.append({"title": "전리품을 바라본다", "pos": pos, "reach": 2.2, "kind": &"trophy", "action": func() -> void:
		talk(StoryData.of(Profile.class_id).lines(scene), func() -> void:
			Profile.see(scene)
			Profile.save()
			_near = {}
			_trophies())})
	_trophy_tag = tags.add(pos + Vector3.UP * 2.3, "전리품  !", Color(1.0, 0.86, 0.5))


func _trophy_tale() -> String:
	var story := StoryData.of(Profile.class_id)
	if story == null:
		return ""
	for place in RegionData.ordered():
		if is_won(place.id) and not Profile.has_seen("home." + place.id) and story.has_scene("home." + place.id):
			return "home." + place.id
	return "home.full" if RegionData.ordered().all(func(r: RegionData) -> bool: return is_won(r.id)) and not Profile.has_seen("home.full") and story.has_scene("home.full") else ""


## 불가에 앉은 다른 주인공들. 새 이야기가 있는 이부터, 그다음은 판마다 돌아가며 온다.
func gather_fellows() -> void:
	for spot in spots.duplicate():
		spot.leave()
	spots.clear()
	var around := FellowData.all().filter(func(f: FellowData) -> bool: return f.is_around())
	around.sort_custom(func(a: FellowData, b: FellowData) -> bool: return _turn_of(a) < _turn_of(b))
	for i in mini(around.size(), SEATS.size()):
		var spot := FellowSpot.sit(self, around[i], SEATS[i])
		spots.append(spot)
		villagers.append(spot)
		add_child(spot)


func _turn_of(who: FellowData) -> int:
	if who.id == FellowData.chosen():
		return -200
	return (-100 if who.next_scene() else 0) + posmod(hash(String(who.id)) + Profile.runs * 7, 53)


# --- 모닥불 ---

func _mark_fire() -> void:
	var fresh := not next_tale().is_empty()
	_fire_tag.text = "모닥불  !" if fresh else "모닥불"
	_fire_tag.color = Color(1.0, 0.86, 0.5) if fresh else Color(1.0, 0.9, 0.7)


## 불가에서 나눌 다음 이야기: 못다 한 말과, 오래 묻어 둔 하루. 돌파한 곳이 늘수록 깊은 것을 꺼낸다.
static func next_tale() -> Dictionary:
	var story := StoryData.of(Profile.class_id)
	if story == null:
		return {}
	var won := StoryData.won()
	var tales: Array[Dictionary] = []
	for i in StoryData.CAMP_AFTER.size():
		tales.append({"scene": "camp.%d" % (i + 1), "after": StoryData.CAMP_AFTER[i], "title": "", "trail": false})
	for i in StoryData.TRAIL_AFTER.size():
		tales.append({"scene": "trail.%d" % (i + 1), "after": StoryData.TRAIL_AFTER[i], "title": story.trail.get_slice(";", i), "trail": true})
	tales = tales.filter(func(t: Dictionary) -> bool: return t.after <= won and not Profile.has_seen(t.scene) and story.has_scene(t.scene))
	tales.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.after < b.after)
	return tales[0] if tales else {}


func _sit() -> void:
	player.face_direction((FIRE - player.global_position) * Vector3(1, 0, 1))
	player.heal(player.max_health)
	var story := StoryData.of(Profile.class_id)
	var tale := next_tale()
	if tale.is_empty():
		talk([{"kind": StoryData.TELL, "who": "", "text": "불꽃이 낮게 탄다. 손끝에 온기가 돌아온다.", "color": UiStyle.TEXT_DIM}] as Array[Dictionary])
		return
	var lines: Array[Dictionary] = []
	if tale.trail:
		lines.append({"kind": StoryData.TELL, "who": "", "text": "불빛이 흔들리는 사이, 오래 묻어 둔 하루가 떠오른다.", "color": UiStyle.TEXT_DIM})
	lines.append_array(story.lines(tale.scene))
	talk(lines, func() -> void:
		Profile.see(tale.scene)
		if tale.trail:
			Profile.shards += 8
			Profile.add_mastery(60)
			player.refresh_stats()
			Sfx.play(&"secret", -3.0)
			ui.hud.show_banner(tale.title, "지난 하루를 되짚었다")
			Events.toast.emit("%s의 공격과 체력 +%d%%   조각 +8" % [story.hero, roundi(StoryData.TRAIL_POWER * 100.0)], story.partner_icon, story.partner_color)
		Profile.save()
		_mark_fire())


# --- 바로 가기 ---

## 걸어가지 않고도 시설을 바로 여는 줄.
func _quick_bar() -> void:
	bar = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 10)
	ui.hud.add_child(bar)
	for entry: Array in [["심연으로", descend], ["옛길", open_regions], ["낚시", open_angling], ["대장간", func() -> void: ui.show_modal(SmithMenu.new())], ["도감", func() -> void: ui.show_modal(CodexMenu.new())], ["모험가", ui.open_inventory], ["직업", _open_classes], ["함께", open_coop]]:
		var chip := UiStyle.chip(entry[0], func() -> void:
			if not ui.is_open() and not Router.busy and not leaping:
				entry[1].call(), 92)
		chip.focus_mode = Control.FOCUS_NONE
		if bar.get_child_count() == 0:
			UiStyle.primary(chip)
		bar.add_child(chip)
		if entry[0] == "도감":
			_codex_chip = chip
	_coop_chip = bar.get_child(bar.get_child_count() - 1)
	_badge()
	Profile.changed.connect(_badge)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	if Controls.touch:
		# 가방과 멈춤 단추가 오른쪽 끝을 쓴다. 가방이 곧 모험가 창이다.
		bar.get_child(5).hide()
		bar.reset_size()
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
		bar.position.x -= 158


## 동료와 이어져 있으면 단추에 그 이름이 뜬다.
func _mark_coop() -> void:
	_coop_chip.text = Coop.friend_name() if Coop.is_linked() else "대기 중" if Coop.link else "함께"
	_coop_chip.add_theme_color_override(&"font_color", Coop.friend_color().lightened(0.3) if Coop.is_linked() else UiStyle.GOOD if Coop.link else UiStyle.TEXT)


## 받을 의뢰 보상이 있으면 도감 단추에 수를 적는다.
func _badge() -> void:
	var count := AchievementData.waiting()
	_codex_chip.text = "도감  %d" % count if count else "도감"
	_codex_chip.add_theme_color_override(&"font_color", UiStyle.GOOD if count else UiStyle.TEXT)


## 초대 링크로 들어왔으면 야영지에 닿자마자 그 방으로 이어 준다.
func _answer_invite() -> void:
	var room := CoopMenu.take_invite()
	if not room or Coop.link:
		return
	while Router.busy or ui.is_open():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	open_coop(room)


## 오른쪽 위에 적는 글: [[글, 색] …]. 첫 줄은 이름, 그다음은 할 일과 기록.
func notes() -> Array[Array]:
	var out: Array[Array] = [[NAME, UiStyle.TEXT], ["◆ " + objective(), UiStyle.GOLD]]
	var mine := Profile.descent_record()
	if mine:
		out.append(["이긴 판 %d / %d    가장 깊이 %d걸음" % [mine.get("wins", 0), mine.get("runs", 0), mine.get("best", 0)], UiStyle.TEXT_DIM.lightened(0.15)])
	var haul := Angling.held()
	if haul:
		out.append(["건져 둔 것  %s" % haul.name, (haul.color as Color).lightened(0.25)])
	return out


func objective() -> String:
	if Bookmark.exists():
		var page := Bookmark.read()
		return "내려가던 길 잇기  %d걸음" % (page.wave + int(not page.at_doors))
	if Profile.descent_runs() == 0:
		return "널빤지 끝에서 심연으로 뛰어내리기"
	if AchievementData.waiting():
		return "도감에서 의뢰 보상 받기"
	if not next_tale().is_empty():
		return "모닥불 곁에 앉기"
	return "심연으로 뛰어내리기"


# --- 떠나기 ---

## 이어지는 한 판을 시작한다.
func descend() -> void:
	if leaping:
		return
	if Coop.is_linked():
		if Coop.hosting and Coop.friend_place in ["hub", "result"]:
			_ask_night(_depart.bind(Run.DESCENT), true)
		else:
			_depart(Run.DESCENT)
		return
	if Bookmark.exists():
		var menu := ResumeMenu.new()
		menu.resumed.connect(_go_down.bind(true))
		menu.renewed.connect(_ask_night.bind(_go_down.bind(false), false))
		menu.turned_daily.connect(open_daily)
		ui.show_modal(menu)
		return
	_ask_night(_go_down.bind(false), false)


## 어느 밤에 내려갈지 묻는다. 처음 온 이에게는 묻지 않는다.
func _ask_night(then: Callable, pair: bool) -> void:
	if Profile.descent_runs() == 0:
		then.call()
		return
	var menu := NightMenu.new()
	menu.pair = pair
	menu.chosen.connect(then)
	menu.turned_daily.connect(open_daily)
	ui.show_modal(menu)


func open_daily() -> void:
	var menu := DailyMenu.new()
	menu.chosen.connect(func() -> void:
		await leap()
		Router.go(Router.DESCENT))
	ui.show_modal(menu)


func _go_down(resume: bool) -> void:
	DescentStage.resume = resume
	Run.region_id = Run.DESCENT
	await leap()
	Router.go(Router.DESCENT)


func _depart(id: StringName) -> void:
	var why := Coop.depart(id)
	if why:
		Events.toast.emit(why, null, Color(1.0, 0.7, 0.45))


## 널빤지를 박차고 심연으로 뛰어든다. 둘이면 출발 소식과 함께 저마다 뛴다.
func leap() -> void:
	if leaping:
		return
	leaping = true
	_near = {}
	ui.hud.prompt = ""
	player.play_leap()
	Sfx.play(&"dodge", -2.0)
	var from := player.global_position
	var to := MOUTH + (from - MOUTH) * Vector3(1, 0, 1) * 0.12
	to.y = 0.0
	player.face_direction(to - from)
	var far := from.distance_to(to)
	var fall := create_tween()
	fall.tween_method(func(t: float) -> void:
		var flat := from.lerp(to, minf(t, 1.0))
		player.global_position = Vector3(flat.x, 0.0, flat.z)
		player.visual.position.y = 4.4 * t * (1.0 - t) * minf(far * 0.12, 1.4) * 2.0 - maxf(t - 0.8, 0.0) * 22.0, 0.0, 1.15, 0.72)
	fall.tween_callback(func() -> void:
		Vfx.explosion(MOUTH, 2.6, Color(0.6, 0.6, 1.0))
		Sfx.play(&"warp", -4.0)
		Events.camera_shake.emit(0.3)
		player.visual.hide())
	await fall.finished
	await get_tree().create_timer(0.12).timeout


# --- 열기 ---

func open_regions() -> void:
	var menu := RegionMenu.new()
	menu.chosen.connect(func(id: StringName) -> void:
		if Coop.is_linked():
			_depart(id)
			return
		Run.region_id = id
		Router.go(Router.ENDLESS if id == Run.ENDLESS else Router.DUNGEON))
	ui.show_modal(menu)


func open_angling() -> void:
	var menu := AnglingMenu.new()
	menu.closed.connect(refresh_catch)
	ui.show_modal(menu)


## 다음 판에 가져갈 것이 있으면 이름표에 적는다.
func refresh_catch() -> void:
	var held := Angling.held()
	_fish_tag.text = "심연 낚시" if held.is_empty() else "심연 낚시   ·   %s" % held.name
	_fish_tag.color = Color(1.0, 0.9, 0.7) if held.is_empty() else (held.color as Color).lightened(0.3)


## 친구와 방을 만들거나 들어가는 창.
func open_coop(invite := "") -> void:
	var menu := CoopMenu.new()
	menu.invite = invite
	menu.pick_region.connect(open_regions)
	ui.show_modal(menu)


func _open_classes() -> void:
	var menu := ClassMenu.new()
	menu.confirm_text = "이 직업으로 바꾼다"
	menu.chosen.connect(func(id: StringName) -> void:
		if id != Profile.class_id:
			Profile.select_class(id)
			# 처음 고른 직업은 저마다의 이야기에서 시작한다.
			Router.go(Router.HUB if Profile.has_seen("prologue") or not StoryData.of(id) else Router.PROLOGUE))
	ui.show_modal(menu)


func _talk(villager: Villager) -> void:
	villager.face(player.global_position)
	player.face_direction((villager.global_position - player.global_position) * Vector3(1, 0, 1))
	var lines := villager.next_lines()
	Profile.save()
	var extras: Array[Array] = []
	if villager.data.service:
		var doors: Dictionary[StringName, Callable] = {&"smith": func() -> void: ui.show_modal(SmithMenu.new()), &"codex": func() -> void: ui.show_modal(CodexMenu.new()), &"regions": open_regions, &"looks": func() -> void: ui.open_inventory(4), &"angling": open_angling}
		extras.append([villager.data.service_text, doors[villager.data.service]])
	talk(lines, func() -> void:
		villager.rest()
		villager.refresh(), extras, villager.data)


## 대화 창을 연다.
func talk(lines: Array[Dictionary], done := Callable(), extras: Array[Array] = [], guest: NpcData = null) -> void:
	var menu := TalkMenu.new()
	menu.lines = lines
	menu.extras = extras
	menu.guest = guest
	if done.is_valid():
		menu.finished.connect(done)
	ui.show_modal(menu)


# --- 이야기 ---

## 판을 마치고 돌아왔으면 그 뒤의 이야기를 들려준다. 들려줄 것이 없으면 false.
func _tell_tale() -> bool:
	if Profile.letter:
		_read_letter()
		return true
	var story := StoryData.of(Profile.class_id)
	if story == null:
		return false
	if Profile.has_seen("prologue") and not Profile.has_seen("world") and story.has_scene("world"):
		_tell_later(story.lines("world"), "world")
		return true
	for place in RegionData.ordered():
		var scene := "%s.after" % place.id
		if not Profile.has_seen("%s.won" % place.id) or Profile.has_seen(scene) or not story.has_scene(scene):
			continue
		var lines := story.lines(scene)
		if place.id == &"ink":
			# 맺음은 끝의 목소리까지 이긴 뒤에 온다.
			if not Profile.has_seen("origin.won"):
				continue
			lines.append_array(story.lines("ending.light" if Profile.mind() >= 0 else "ending.dark"))
		_tell_later(lines, scene)
		return true
	return false


func _tell_later(lines: Array[Dictionary], scene: String) -> void:
	await _settled()
	if not is_inside_tree() or ui.is_open():
		return
	Profile.see(scene)
	talk(lines, Profile.save)


func _settled() -> void:
	while Router.busy:
		await get_tree().process_frame


## 저장본이 옮겨진 뒤 처음 온 날: 돌려받은 것을 하론이 읽어 준다.
func _read_letter() -> void:
	await _settled()
	if not is_inside_tree() or ui.is_open():
		return
	var host: NpcData = Database.table("npcs")[&"captain"]
	var words := Profile.letter
	Profile.letter = ""
	talk(host.to_lines(words), Profile.save, [], host)


## 문득 나누는 말. 창이 열렸거나 다른 말이 흐르는 동안에는 기다린다.
func _chat() -> void:
	_quiet -= 0.2
	if _quiet > 0.0 or ui.is_open() or Router.busy or leaping or ui.hud.subtitles.is_talking() or not Profile.has_seen("world"):
		return
	var story := StoryData.of(Profile.class_id)
	for moment in _moments():
		var scene := "walk." + moment
		if not Profile.has_seen(scene) and story.has_scene(scene):
			Profile.see(scene)
			ui.hud.subtitles.say(story.lines(scene))
			_quiet = CHAT_GAP
			return
	_quiet = 2.0


## 지난 판이 어땠는가에 따라 할 말이 다르다.
func _moments() -> PackedStringArray:
	var out: PackedStringArray = []
	var last: Dictionary = Profile.history[0] if Profile.history else {}
	if last.get("class", "") == String(Profile.class_id):
		out.append("won" if last.victory else "fallen")
		if last.victory:
			out.append("dawn")
	if Profile.runs >= 2:
		out.append("night")
	return out


## 가방이 거의 차면 다음 판에서 장비를 못 줍는다. 떠나기 전에 알린다.
func _warn_full_bag() -> void:
	if Profile.bag.size() < Profile.BAG_SIZE - 6:
		return
	await get_tree().create_timer(1.2).timeout
	Events.toast.emit("가방 %d / %d  모험가 창의 일괄 정리로 비워라" % [Profile.bag.size(), Profile.BAG_SIZE], null, Color(1.0, 0.7, 0.4))


# --- 걷기 ---

func _physics_process(delta: float) -> void:
	if leaping:
		return
	_near = {}
	var best := INF
	for station in stations:
		var gap := player.global_position.distance_to(station.pos)
		if gap < station.reach and gap < best:
			best = gap
			_near = station
	ui.hud.prompt = (_near.title if Controls.touch else "[%s]  %s" % [Controls.key_text(&"skill_2"), _near.title]) if _near and not ui.is_open() else ""
	# 상호작용 키와 스킬 키가 같다. 스킬은 허수아비 앞에서만 쓴다.
	player.skills_enabled = _near.is_empty() and player.global_position.distance_to(STRAW) < 6.5
	if player.health < player.max_health:
		player.heal(player.max_health * 0.12 * delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	_chat()


func _unhandled_input(event: InputEvent) -> void:
	if ui.is_open() or Router.busy or leaping:
		return
	if event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()
		open_regions()
	elif event.is_action_pressed(&"skill_2") and _near:
		get_viewport().set_input_as_handled()
		Sfx.play(&"ui_click", -8.0)
		_near.action.call()
