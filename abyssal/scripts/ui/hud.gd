class_name Hud
extends Control
## 인게임 HUD: 체력/기력, 웨이브 안내, 몬스터 체력바, 데미지 숫자.

const BAR_POS := Vector2(154, -130)
const HEALTH_SIZE := Vector2(360, 26)
const STAMINA_SIZE := Vector2(290, 10)
const XP_COLOR := Color(0.42, 0.66, 1.0)
const NUMBER_LIFE := 0.75
const TOTAL_ENEMY_BAR_TIME := 4.0
const BANNER_TIME := 2.8
const TOAST_TIME := 3.4
const SLOT := 66.0
const MAP_SIZE := Vector2(250, 190)
const TOUCH_MAP := Vector2(190, 150)
const ELEMENT_COLORS := {
	AttackData.Element.FIRE: Color(1.0, 0.62, 0.3), AttackData.Element.ICE: Color(0.55, 0.85, 1.0),
	AttackData.Element.LIGHTNING: Color(0.75, 0.88, 1.0), AttackData.Element.HOLY: Color(1.0, 0.92, 0.6),
	AttackData.Element.BLEED: Color(1.0, 0.45, 0.45), AttackData.Element.POISON: Color(0.65, 0.95, 0.3),
	AttackData.Element.CORROSION: Color(0.8, 0.9, 0.2),
}
const COIN := preload("res://assets/icons/coins.svg")
const LOCK := preload("res://assets/icons/padlock.svg")

var _player: Player
var _health := 1.0
var _health_ghost := 1.0
var _stamina := 1.0
var _deny := 0.0
var _hurt := 0.0
var _numbers: Array[Dictionary] = []
## 인스턴스 id -> 체력바 상태. 노드를 키로 쓰면 해제된 뒤 지울 수 없다.
var _enemies: Dictionary[int, Dictionary] = {}
var _banner := ""
var _banner_sub := ""
var _banner_time := 0.0
## 보스 소개는 보스 얼굴을 가리지 않게 아래쪽에 띄운다.
var _banner_low := false
var _hint_time := 16.0
var _toasts: Array[Dictionary] = []
## 맞서고 있는 보스들: {boss, ghost}
var _bosses: Array[Dictionary] = []
var _soul := 0.0
var _place := ""
## 스킬이 막 준비된 순간의 번쩍임(0~1).
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _cooling: Array[bool] = [false, false, false, false]
## 지금 가장 가까운 의뢰.
var _quest: AchievementData
var _quest_wait := 0.0
var _told: Array[StringName] = []
var _slot_on := OrnateBox.make(Color(0.12, 0.09, 0.06, 0.92), UiStyle.GOLD, 11.0)
var _slot_off := OrnateBox.make(Color(0.045, 0.045, 0.06, 0.9), Color(UiStyle.GOLD_DIM, 0.7), 11.0)
var _pill := OrnateBox.make(Color(0.12, 0.09, 0.06, 0.94), UiStyle.GOLD, 12.0)
## 환경 장치 예고: {title, advice, left, total, color}
var _warning := {}
## 화면 아래 중앙에 띄울 상호작용 안내.
var prompt := ""

## 첫걸음 안내가 떠 있으면 아래쪽 조작 설명을 감춘다.
var coach: Coach

var minimap := Minimap.new()
## 열린 세계에서 미니맵 자리에 놓이는 지도.
var world_map: WorldMinimap
var subtitles := Subtitles.new()
## 화면 가장자리 어둠. HUD가 노치를 피해 줄어도 화면 전체를 덮는다.
var overlay := ColorRect.new()
var _vignette: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.show_behind_parent = true
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://shaders/vignette.gdshader")
	overlay.material = _vignette
	add_child(overlay)
	Events.hit_landed.connect(_on_hit)
	Events.enemy_spawned.connect(func(enemy: Combatant) -> void: _enemies[enemy.get_instance_id()] = {"ghost": 1.0, "shown": 0.0})
	Events.toast.connect(_on_toast)
	Events.boss_engaged.connect(_on_boss)
	Events.boss_phase.connect(func(boss: Boss, phase: int) -> void: show_banner(boss.data.display_name, boss.data.phase_titles[mini(phase, boss.data.phase_titles.size()) - 1]))
	Events.room_entered.connect(func(room: DungeonLayout.Room) -> void: _place = _room_title(room))
	Events.region_warning.connect(func(title: String, advice: String, seconds: float, color: Color) -> void: _warning = {"title": title, "advice": advice, "left": seconds, "total": seconds, "color": color})
	Events.status_damage.connect(_on_status_damage)
	Events.pit_fell.connect(_on_pit_fell)
	Events.player_healed.connect(_on_healed)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var map := TOUCH_MAP if Controls.touch else MAP_SIZE
	var margin := Vector2(18, 16) if Controls.touch else Vector2(40, 36)
	minimap.offset_left = -map.x - margin.x
	minimap.offset_right = -margin.x
	minimap.offset_top = margin.y
	minimap.offset_bottom = margin.y + map.y
	add_child(minimap)
	add_child(subtitles)


## 눌러서 큰 지도를 펼치는 자리.
func map_area() -> Rect2:
	return minimap.get_global_rect() if Run.active else world_map.get_global_rect() if world_map else Rect2()


## 열린 세계의 지도를 미니맵 자리에 건다.
func show_world(stage: HubStage) -> void:
	world_map = WorldMinimap.new()
	world_map.stage = stage
	world_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	for side: String in ["left", "right", "top", "bottom"]:
		world_map.set("offset_" + side, minimap.get("offset_" + side))
	add_child(world_map)


func bind(player: Player) -> void:
	_player = player
	player.stamina_denied.connect(func() -> void:
		_deny = 1.0
		Sfx.play(&"deny", -12.0))


func show_banner(title: String, sub := "") -> void:
	_banner = title
	_banner_sub = sub
	_banner_time = BANNER_TIME
	_banner_low = false


func banner_left() -> float:
	return _banner_time


func clear_banner() -> void:
	_banner_time = 0.0
	# 창이 뜨면 게임이 멈춰 _process가 돌지 않으므로 직접 다시 그린다.
	queue_redraw()


func _on_healed(amount: float) -> void:
	if amount >= 2.0:
		_numbers.append({"pos": Ground.lifted(_player.global_position) + Vector3.UP * 2.3, "age": 0.0, "drift": randf_range(-20, 20), "size": 24, "color": Color(0.5, 1.0, 0.55), "text": "+%d" % roundi(amount)})


func _on_toast(text: String, icon: Texture2D, color: Color) -> void:
	_toasts.append({"text": text, "icon": icon, "color": color, "age": 0.0})
	if _toasts.size() > 5:
		_toasts.pop_front()


func _on_boss(boss: Boss) -> void:
	_bosses = _bosses.filter(func(entry: Dictionary) -> bool: return is_instance_valid(entry.boss) and not entry.boss.is_dead)
	_bosses.append({"boss": boss, "ghost": 1.0})
	show_banner(boss.data.display_name, Run.region().boss_title)
	_banner_low = true


func _on_hit(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
	if result == DamageInfo.Result.HIT and _enemies.has(target.get_instance_id()):
		_enemies[target.get_instance_id()].shown = TOTAL_ENEMY_BAR_TIME
	var on_player := target == _player
	var number := {"pos": Ground.lifted(target.global_position) + Vector3.UP * 2.1, "age": 0.0, "drift": randf_range(-34, 34), "size": 30, "color": Color.WHITE, "text": ""}
	match result:
		DamageInfo.Result.HIT:
			number.text = str(roundi(dealt)) if dealt >= 0.5 else "막음"
			if on_player:
				number.color = Color(1.0, 0.32, 0.28)
				_hurt = 1.0
				Settings.vibrate(45)
			elif info.is_crit:
				number.color = Color(1.0, 0.78, 0.25)
				number.size = 46
			if info.is_proc:
				number.size = 25
				number.color = Color(0.65, 0.85, 1.0)
			if info.element in ELEMENT_COLORS and not info.is_crit and not on_player:
				number.color = ELEMENT_COLORS[info.element]
			if info.label:
				number.text = "%s %s" % [info.label, number.text]
		DamageInfo.Result.BLOCKED:
			number.text = "방어"
			number.color = Color(0.75, 0.8, 0.88)
			number.size = 26
		DamageInfo.Result.PARRIED:
			number.text = "완벽 방어"
			Settings.vibrate(25)
			number.color = Color(0.5, 0.85, 1.0)
			number.size = 38
		_:
			if not on_player or _player.state != Player.State.DODGE:
				return
			number.text = "회피"
			number.color = Color(0.7, 0.9, 0.75)
			number.size = 26
	# 받은 피해와 방어 결과는 설정과 상관없이 늘 보인다.
	if on_player or Settings.values.numbers == 0 or (Settings.values.numbers == 1 and info.is_crit):
		_numbers.append(number)


func _on_status_damage(target: Combatant, amount: float) -> void:
	if Settings.values.numbers == 0 or target == _player:
		_numbers.append({"pos": Ground.lifted(target.global_position) + Vector3.UP * 1.9, "age": 0.0, "drift": randf_range(-20, 20), "size": 22, "color": Color(1.0, 0.55, 0.2), "text": str(maxi(1, roundi(amount)))})
	if _enemies.has(target.get_instance_id()):
		_enemies[target.get_instance_id()].shown = TOTAL_ENEMY_BAR_TIME


## 떨어진 이의 머리 위에 큰 글씨 하나.
func _on_pit_fell(_who: Combatant, at: Vector3) -> void:
	var kind := Pit.style(Ground.pit_region())
	_numbers.append({"pos": Ground.lifted(at) + Vector3.UP * 1.4, "age": 0.0, "drift": 0.0, "size": 34, "color": Color(kind.splash).lerp(Color(1.0, 0.95, 0.85), 0.6), "text": kind.fall})


func _process(delta: float) -> void:
	if _player == null or not visible:
		return
	_health = _player.health / _player.max_health
	_health_ghost = maxf(_health, _health_ghost - delta * 0.35) if _hurt < 0.6 else _health_ghost
	_soul = lerpf(_soul, clampf(float(Run.fortune.souls) / maxi(Run.fortune.cost_at(Run.fortune.paid), 1), 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	for entry in _bosses:
		if is_instance_valid(entry.boss):
			entry.ghost = maxf(entry.boss.health / entry.boss.max_health, entry.ghost - delta * 0.2)
	for toast in _toasts:
		toast.age += delta
	_toasts = _toasts.filter(func(t: Dictionary) -> bool: return t.age < TOAST_TIME)
	_stamina = _player.stamina / _player.max_stamina
	_watch_skills(delta)
	_watch_quest(delta)
	_deny = maxf(0.0, _deny - delta * 3.0)
	_hurt = maxf(0.0, _hurt - delta * 2.0)
	_banner_time = maxf(0.0, _banner_time - delta)
	if _warning:
		_warning.left -= delta
		if _warning.left <= 0.0:
			_warning = {}
	_hint_time = maxf(0.0, _hint_time - delta)
	for number in _numbers:
		number.age += delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return n.age < NUMBER_LIFE)
	for id: int in _enemies.keys():
		var enemy := instance_from_id(id) as Enemy
		if enemy == null or enemy.is_dead:
			_enemies.erase(id)
			continue
		var entry := _enemies[id]
		entry.shown = maxf(0.0, entry.shown - delta)
		entry.ghost = maxf(enemy.health / enemy.max_health, entry.ghost - delta * 0.6)
	var danger := clampf(1.0 - _health / 0.3, 0.0, 1.0) * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
	_vignette.set_shader_parameter(&"danger", maxf(danger * 0.7, _hurt * 0.8))
	queue_redraw()


func _watch_skills(delta: float) -> void:
	for i in mini(_player.cooldowns.size(), _flash.size()):
		var cooling := _player.cooldowns[i] > 0.0
		if _cooling[i] and not cooling and _player.skill_unlocked(i):
			_flash[i] = 1.0
		_cooling[i] = cooling
		_flash[i] = maxf(0.0, _flash[i] - delta * 2.2)


## 스킬이 준비된 순간의 번쩍임. 터치 버튼도 같은 값을 쓴다.
func skill_flash(index: int) -> float:
	return _flash[index]


## 끝이 가장 가까운 의뢰를 골라 보여주고, 채우는 순간 알린다.
func _watch_quest(delta: float) -> void:
	_quest_wait -= delta
	if _quest_wait > 0.0:
		return
	_quest_wait = 1.5
	if _quest and _quest.is_done() and not _quest.is_claimed() and not _told.has(_quest.id):
		_told.append(_quest.id)
		Events.toast.emit("의뢰 완료: %s   도감에서 보상을 받는다" % _quest.display_name, preload("res://assets/icons/star-medal.svg"), UiStyle.GOLD_BRIGHT)
	_quest = null
	var best := 0.0
	for goal in AchievementData.all():
		var ratio := float(goal.current()) / maxi(goal.goal_amount, 1)
		if ratio < 1.0 and ratio > best and goal.goal_amount > 1:
			best = ratio
			_quest = goal


func _draw() -> void:
	if _player == null:
		return
	_draw_enemy_bars()
	_draw_fellows()
	_draw_comrade()
	_draw_numbers()
	_draw_vitals()
	if Run.active:
		_draw_statuses(Vector2(24, 152) if Controls.touch else Vector2(BAR_POS.x + 2, size.y + BAR_POS.y - 100))
		if not Controls.touch:
			_draw_skills()
		_draw_progress()
	elif world_map:
		_draw_whereabouts()
		if _player.skills_enabled:
			_draw_statuses(Vector2(24, 152) if Controls.touch else Vector2(BAR_POS.x + 2, size.y + BAR_POS.y - 100))
			if not Controls.touch:
				_draw_skills()
	_draw_gold()
	_draw_boss()
	_draw_warning()
	_draw_toasts()
	_draw_banner()
	_draw_hints()


## 다른 컨트롤 위에 같은 모양의 가운데 정렬 글자를 그린다.
func text_on(canvas: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text(font: Font, pos: Vector2, text: String, font_size: int, color: Color, centered := false) -> void:
	if centered:
		pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(4, font_size / 6), Color(0, 0, 0, color.a * 0.75))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## 밝은 바닥 위에서도 글자가 읽히게 까는 옅은 그늘. 끝은 스며들듯 사라진다.
func _shade(area: Rect2, to_right := false) -> void:
	var dark := Color(0.02, 0.018, 0.03, 0.55)
	var clear := Color(dark, 0.0)
	var mid := area.position.x + area.size.x * (0.45 if to_right else 0.5)
	var top := area.position.y
	var low := area.end.y
	draw_polygon([Vector2(area.position.x, top), Vector2(mid, top), Vector2(mid, low), Vector2(area.position.x, low)], [clear, dark, dark, clear])
	draw_polygon([Vector2(mid, top), Vector2(area.end.x, top), Vector2(area.end.x, low), Vector2(mid, low)], [dark, dark if to_right else clear, dark if to_right else clear, dark])


## 오른쪽 끝이 비스듬한 막대.
func _slant(pos: Vector2, bar: Vector2, ratio: float, color: Color) -> void:
	var width := bar.x * clampf(ratio, 0.0, 1.0)
	if width < 1.0:
		return
	var slant := minf(bar.y * 0.5, width)
	draw_colored_polygon(PackedVector2Array([pos, pos + Vector2(width, 0), pos + Vector2(width - slant, bar.y), pos + Vector2(0, bar.y)]), color)


func _draw_vitals() -> void:
	# 터치에서는 왼쪽 아래가 이동 스틱 자리라 왼쪽 위로 옮긴다.
	var origin := Vector2(118, 40) if Controls.touch else Vector2(BAR_POS.x, size.y + BAR_POS.y)
	var health_size := Vector2(236, 24) if Controls.touch else HEALTH_SIZE
	var stamina_size := Vector2(196, STAMINA_SIZE.y) if Controls.touch else STAMINA_SIZE
	_draw_medal(Vector2(62, 62) if Controls.touch else Vector2(94, size.y - 90), 38.0 if Controls.touch else 45.0)
	_text(UiStyle.HEAD_FONT, origin + Vector2(2, -11), _player.class_data.display_name, 20 if Controls.touch else 23, UiStyle.GOLD)
	_gauge(origin, health_size, _health, _health_ghost, UiStyle.BLOOD.lerp(Color(1, 0.4, 0.35), _hurt), UiStyle.GOLD_DIM.lerp(Color(1, 0.35, 0.3), _hurt))
	if _player.shield > 0.0:
		_slant(origin, Vector2(health_size.x, 8), _player.shield / _player.max_health, Color(0.55, 0.85, 1.0, 0.9))
	_text(UiStyle.BODY_FONT, origin + Vector2(12, 19), "%d / %d" % [ceili(_player.health), ceili(_player.max_health)], 17, UiStyle.TEXT)
	var low := origin + Vector2(0, health_size.y + 9)
	_gauge(low, stamina_size, _stamina, 0.0, UiStyle.STAMINA, UiStyle.GOLD_DIM.lerp(Color(1.0, 0.2, 0.2), _deny))
	_draw_power(low + Vector2(0, stamina_size.y + 7))


## 뽑기 메달. 둘레의 푸른 고리가 다음 뽑기까지 모은 혼이고, 가운데 수는 지금 뽑을 수 있는 횟수다. 거점에서는 숙련도를 보여준다.
func _draw_medal(center: Vector2, radius: float) -> void:
	var pulls := Run.fortune.ready_draws() if Run.active else 0
	var rank := pulls if Run.active else Profile.mastery_level()
	var ratio := _soul
	var calling := pulls > 0 and not in_fight()
	if calling:
		draw_circle(center, radius + 12.0 + 3.0 * sin(Time.get_ticks_msec() * 0.006), Color(DrawMenu.LUCK_COLOR, 0.22), true, -1.0, true)
	if not Run.active:
		var span := Profile.mastery_progress()
		ratio = float(span.x) / maxi(span.y, 1)
	draw_circle(center, radius + 5.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	draw_circle(center, radius, Color(0.075, 0.065, 0.09, 0.97), true, -1.0, true)
	draw_arc(center, radius - 3.0, 0, TAU, 48, Color(XP_COLOR, 0.16), 6.0, true)
	if ratio > 0.005:
		draw_arc(center, radius - 3.0, -PI * 0.5, -PI * 0.5 + TAU * minf(ratio, 1.0), 48, XP_COLOR if Run.active else _player.class_data.power_color, 6.0, true)
	draw_arc(center, radius + 2.0, 0, TAU, 56, UiStyle.GOLD, 2.0, true)
	for i in 4:
		OrnateBox._diamond(get_canvas_item(), center + Vector2.UP.rotated(i * PI * 0.5) * (radius + 2.0), 6.0, UiStyle.GOLD)
	_text(UiStyle.BODY_FONT, center + Vector2(0, -radius * 0.3), "뽑기" if Run.active else "숙련", 14, UiStyle.TEXT_DIM, true)
	_text(UiStyle.HEAD_FONT, center + Vector2(0, radius * 0.4), str(rank), int(radius * 0.78), DrawMenu.LUCK_COLOR.lightened(0.3) if calling else UiStyle.TEXT if rank else UiStyle.TEXT_DIM, true)
	if Run.active:
		_text(UiStyle.BODY_FONT, center + Vector2(0, radius + 24.0), "혼 %d" % Run.fortune.souls, 16, XP_COLOR.lightened(0.3), true)
		if calling and not Controls.touch:
			_key(center + Vector2(radius * 0.95, -radius * 0.85), Controls.key_text(&"draw"))


## 직업 고유 자원. 칸으로 쌓이는 자원과 막대를 구분해 그린다.
func _draw_power(pos: Vector2) -> void:
	var data := _player.class_data
	var kit := _player.kit
	var color := data.power_color
	if data.power_pips:
		for i in int(kit.maximum):
			var center := pos + Vector2(12 + i * 28, 10)
			var shape := PackedVector2Array([center + Vector2(0, -10), center + Vector2(10, 0), center + Vector2(0, 10), center + Vector2(-10, 0)])
			draw_colored_polygon(shape, Color(0.03, 0.02, 0.03))
			var filled := kit.value >= i + 1
			if filled:
				draw_colored_polygon(PackedVector2Array([center + Vector2(0, -7), center + Vector2(7, 0), center + Vector2(0, 7), center + Vector2(-7, 0)]), color)
			shape.append(shape[0])
			draw_polyline(shape, color if filled else UiStyle.GOLD_DIM, 1.5)
		pos.x += 12 + int(kit.maximum) * 28
	else:
		var bar := Vector2(150.0 if Controls.touch else 210.0, 11)
		_gauge(pos + Vector2(0, 5), bar, kit.value / kit.maximum, 0.0, color, color.darkened(0.35).lerp(Color(1.0, 0.2, 0.2), _deny))
		pos.x += bar.x + 10
	var status := Controls.hint(kit.status_text())
	_text(UiStyle.BODY_FONT, pos + Vector2(4, 17), data.power_name + ("  " + status if status else ""), 16, color.lerp(UiStyle.TEXT, 0.35))


## 함께 온 동료: 머리 위 이름과 체력, 쓰러지면 일으키는 고리. 화면 밖이면 가장자리의 화살표.
func _draw_comrade() -> void:
	var camera := get_viewport().get_camera_3d()
	var friend: Comrade = Coop.mate if Coop.is_on() and is_instance_valid(Coop.mate) else null
	if friend == null or camera == null:
		return
	var tone := friend.tone()
	var head := Ground.feet(friend) + Vector3.UP * (0.6 if friend.is_dead else 2.75)
	var pos := camera.unproject_position(head) - position
	var frame := Rect2(Vector2.ZERO, size).grow(-70)
	if not frame.has_point(pos) or camera.is_position_behind(head):
		var way := (friend.global_position - _player.global_position).rotated(Vector3.UP, -camera.global_rotation.y)
		var out := Vector2(way.x, way.z).normalized()
		var reach := minf(frame.size.x * 0.5 / maxf(absf(out.x), 0.001), frame.size.y * 0.5 / maxf(absf(out.y), 0.001))
		pos = frame.get_center() + out * reach
		draw_colored_polygon(PackedVector2Array([pos + out * 20, pos + out.rotated(2.4) * 15, pos + out.rotated(-2.4) * 15]), Color(1.0, 0.45, 0.35) if friend.is_dead else tone)
		_text(UiStyle.HEAD_FONT, pos - out * 34 + Vector2(0, 7), "%s %dm" % [friend.title(), roundi((friend.global_position - _player.global_position).length())], 18, tone.lightened(0.3), true)
	elif friend.is_dead:
		_draw_lift(pos, Coop.lifting(), tone, "곁에 서서 %s 일으킨다" % UiStyle.particle(friend.title(), "을", "를"))
	else:
		var bar := Vector2(88, 7)
		_text(UiStyle.HEAD_FONT, pos + Vector2(0, -9), friend.title(), 18, tone.lightened(0.35), true)
		pos.x -= bar.x * 0.5
		draw_rect(Rect2(pos - Vector2(2, 2), bar + Vector2(4, 4)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(pos, Vector2(bar.x * friend.health / friend.max_health, bar.y)), Color(0.45, 0.8, 0.5))
		if friend.shield > 0.0:
			draw_rect(Rect2(pos, Vector2(bar.x * minf(1.0, friend.shield / friend.max_health), 3)), Color(0.65, 0.85, 1.0))
		if Coop.friend.has("fate"):
			var fate: Dictionary = Destiny.TABLE[StringName(Coop.friend.fate)]
			draw_texture_rect(fate.icon, Rect2(pos + Vector2(bar.x + 6, -9), Vector2(20, 20)), false, fate.color.lightened(0.2))
		if friend.is_choosing:
			_text(UiStyle.BODY_FONT, pos + Vector2(bar.x * 0.5, -32), "능력을 고르는 중", 16, UiStyle.GOLD_BRIGHT, true)
	if _player.is_dead and Run.active:
		var mine := camera.unproject_position(Ground.feet(_player) + Vector3.UP * 0.6) - position
		_draw_lift(mine, Coop.lifting(), Color(1.0, 0.6, 0.5), "%s 곁에 서면 일어난다" % UiStyle.particle(friend.title(), "이", "가"))


func _draw_lift(pos: Vector2, done: float, tone: Color, words: String) -> void:
	draw_circle(pos, 19, Color(0, 0, 0, 0.7), true, -1.0, true)
	draw_arc(pos, 19, 0, TAU, 40, Color(1, 1, 1, 0.25), 3.0, true)
	draw_arc(pos, 19, -PI * 0.5, -PI * 0.5 + TAU * done, 40, tone, 4.5, true)
	_text(UiStyle.HEAD_FONT, pos + Vector2(0, -28), words, 19, tone.lightened(0.3), true)


func _draw_enemy_bars() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for id in _enemies:
		var enemy := instance_from_id(id) as Enemy
		if enemy == null:
			continue
		var entry := _enemies[id]
		var elite: bool = enemy.data.rank > EnemyData.Rank.NORMAL or enemy.affix != &""
		if enemy is Boss or (not elite and (Settings.values.enemy_bars == 2 or (Settings.values.enemy_bars == 0 and entry.shown <= 0.0))):
			continue
		var head: Vector3 = Ground.feet(enemy) + Vector3.UP * (2.75 * enemy.data.model_scale)
		if camera.is_position_behind(head):
			continue
		var bar := Vector2(118, 8) if elite else Vector2(74, 6)
		var pos := camera.unproject_position(head) - position - Vector2(bar.x * 0.5, 0)
		draw_rect(Rect2(pos - Vector2(2, 2), bar + Vector2(4, 4)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(pos, Vector2(bar.x * entry.ghost, bar.y)), Color(0.95, 0.8, 0.6))
		draw_rect(Rect2(pos, Vector2(bar.x * enemy.health / enemy.max_health, bar.y)), Color(0.85, 0.42, 0.12) if elite else Color(0.75, 0.14, 0.13))
		_draw_status(enemy, pos + Vector2(0, bar.y + 9))
		if elite:
			_text(UiStyle.HEAD_FONT, pos + Vector2(bar.x * 0.5, -9), enemy.title(), 19, enemy.affix_data().get("color", Color(1.0, 0.75, 0.45)), true)


## 동행의 머리 위: 다치면 체력, 쓰러지면 일으키는 만큼 차는 고리.
func _draw_fellows() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for friend: Fellow in get_tree().get_nodes_in_group(&"fellows"):
		var head := Ground.feet(friend) + Vector3.UP * (0.6 if friend.is_dead else 2.75)
		if camera.is_position_behind(head):
			continue
		var pos := camera.unproject_position(head) - position
		if friend.is_dead:
			draw_circle(pos, 19, Color(0, 0, 0, 0.7), true, -1.0, true)
			draw_arc(pos, 19, 0, TAU, 40, Color(1, 1, 1, 0.25), 3.0, true)
			draw_arc(pos, 19, -PI * 0.5, -PI * 0.5 + TAU * friend.lifting, 40, friend.tone(), 4.5, true)
			_text(UiStyle.HEAD_FONT, pos + Vector2(0, -28), "곁에 서서 %s 일으킨다" % UiStyle.particle(friend.title(), "을", "를"), 19, friend.tone().lightened(0.3), true)
		elif friend.health < friend.max_health * 0.98:
			var bar := Vector2(74, 6)
			pos.x -= bar.x * 0.5
			draw_rect(Rect2(pos - Vector2(2, 2), bar + Vector2(4, 4)), Color(0, 0, 0, 0.75))
			draw_rect(Rect2(pos, Vector2(bar.x * friend.health / friend.max_health, bar.y)), Color(0.45, 0.8, 0.5))


## 체력바 아래의 상태이상 점: 화상(주황), 냉기(파랑), 출혈(중첩 수만큼 빨강), 속박(흰색).
func _draw_status(enemy: Enemy, pos: Vector2) -> void:
	var dots: Array[Color] = []
	if enemy.statuses.is_burning():
		dots.append(Color(1.0, 0.55, 0.15))
	if enemy.statuses.chill > 0.05:
		dots.append(Color(0.45, 0.8, 1.0))
	if enemy.statuses.is_held():
		dots.append(Color.WHITE)
	if enemy.statuses.corrosion > 0:
		dots.append(Color(0.85, 0.9, 0.2))
	for i in enemy.statuses.poison_stacks:
		dots.append(Color(0.5, 0.95, 0.25))
	for i in enemy.statuses.bleed_stacks:
		dots.append(Color(0.95, 0.12, 0.15))
	for i in dots.size():
		draw_circle(pos + Vector2(4 + i * 10, 0), 4.5, Color(0, 0, 0, 0.8))
		draw_circle(pos + Vector2(4 + i * 10, 0), 3.2, dots[i])


func _draw_numbers() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for number in _numbers:
		if camera.is_position_behind(number.pos):
			continue
		var t: float = number.age / NUMBER_LIFE
		var pop := 1.0 + 0.7 * pow(1.0 - minf(t * 6.0, 1.0), 2.0)
		var rise := 58.0 * (1.0 - pow(1.0 - t, 3.0))
		var pos := camera.unproject_position(number.pos) - position + Vector2(number.drift * t, -rise)
		var color: Color = number.color
		color.a = clampf((1.0 - t) * 3.0, 0.0, 1.0)
		_text(UiStyle.HEAD_FONT, pos, number.text, int(number.size * pop), color, true)


func _draw_skills() -> void:
	const GAP := 14.0
	const SMALL := 48.0
	var data := _player.class_data
	var skills := data.skills
	var x := size.x * 0.5 - skills.size() * (SLOT + GAP) * 0.5
	var y := size.y - SLOT - 30
	# 왼쪽에 회피와 보조 행동을 작게 둔다.
	var second_ready := data.guards or _player.kit.can_secondary()
	_small_slot(Rect2(x - (SMALL + 12) * 2 - 8, y + SLOT - SMALL, SMALL, SMALL), TouchControls.DASH, _player.stamina >= data.dodge_cost * _player.kit.dodge_cost_multiplier(), Controls.key_text(&"dodge"))
	_small_slot(Rect2(x - (SMALL + 12) - 8, y + SLOT - SMALL, SMALL, SMALL), data.secondary_icon, second_ready, "우클릭")
	for i in skills.size():
		var rect := Rect2(x + i * (SLOT + GAP), y, SLOT, SLOT)
		var center := rect.get_center()
		var unlocked := _player.skill_unlocked(i)
		var left := _player.cooldowns[i]
		var ready := unlocked and left <= 0.0 and _player.can_afford(i)
		draw_style_box(_slot_on if ready else _slot_off, rect)
		draw_texture_rect(skills[i].icon, rect.grow(-10), false, data.power_color.lerp(Color(1, 0.94, 0.8), 0.6) if ready else Color(0.45, 0.45, 0.5, 0.8 if unlocked else 0.25))
		if not unlocked:
			draw_texture_rect(LOCK, Rect2(center - Vector2(12, 16), Vector2(24, 24)), false, UiStyle.TEXT_DIM)
			_text(UiStyle.BODY_FONT, center + Vector2(0, 26), "Lv.%d" % skills[i].unlock_level, 15, UiStyle.TEXT_DIM, true)
		elif left > 0.0:
			_square_pie(center, SLOT * 0.5 - 3.0, left / _player.skill_cooldown(i), Color(0, 0, 0, 0.66))
			_text(UiStyle.HEAD_FONT, center + Vector2(0, 10), "%.1f" % left if left < 3.0 else str(ceili(left)), 26, UiStyle.TEXT, true)
		elif not ready:
			_text(UiStyle.BODY_FONT, center + Vector2(0, 8), lacking(i), 15, UiStyle.BAD, true)
		if _flash[i] > 0.0:
			draw_rect(rect.grow(-3), Color(1.0, 0.95, 0.75, _flash[i] * 0.45))
		if unlocked:
			_key(Vector2(center.x, rect.end.y + 2), Controls.key_text(StringName("skill_%d" % (i + 1))))
		for rank in _player.skill_ranks.get(skills[i].id, 0):
			OrnateBox._diamond(get_canvas_item(), rect.position + Vector2(SLOT - 12 - rank * 11, 10), 4.5, UiStyle.GOLD_BRIGHT)


func _small_slot(rect: Rect2, icon: Texture2D, ready: bool, key: String) -> void:
	draw_style_box(_slot_on if ready else _slot_off, rect)
	if icon:
		draw_texture_rect(icon, rect.grow(-9), false, Color(1, 0.94, 0.8, 0.95) if ready else Color(0.45, 0.45, 0.5, 0.7))
	_key(Vector2(rect.get_center().x, rect.end.y + 2), key)


func _key(center: Vector2, text: String) -> void:
	var width := UiStyle.BODY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14
	draw_rect(Rect2(center - Vector2(width * 0.5, 9), Vector2(width, 19)), Color(0.02, 0.02, 0.03, 0.92))
	draw_rect(Rect2(center - Vector2(width * 0.5, 9), Vector2(width, 19)), Color(UiStyle.GOLD_DIM, 0.8), false, 1.0)
	_text(UiStyle.BODY_FONT, center + Vector2(0, 6), text, 14, UiStyle.TEXT, true)


## 스킬을 쓸 수 없는 까닭.
func lacking(index: int) -> String:
	var skill := _player.class_data.skills[index]
	if _player.stamina < skill.stamina_cost:
		return "기력 부족"
	return "%s 부족" % _player.class_data.power_name if skill.resource_cost > 0.0 else "지금은 불가"


## 네모 칸을 시계 방향으로 비우는 그림자.
func _square_pie(center: Vector2, half: float, ratio: float, color: Color) -> void:
	if ratio < 0.01:
		return
	var pie := PackedVector2Array([center])
	for i in 41:
		var way := Vector2.UP.rotated(-TAU * minf(ratio, 0.999) * i / 40.0)
		pie.append(center + way / maxf(absf(way.x), absf(way.y)) * half)
	draw_colored_polygon(pie, color)


## 플레이어에게 걸린 효과: [그림, 색, 남은 시간 또는 -1, 이름]
func status_list() -> Array:
	var list := []
	if _player.warcry_left > 0.0:
		list.append([preload("res://assets/icons/shouting.svg"), Color(1.0, 0.75, 0.4), _player.warcry_left, "전투의 함성"])
	for id: StringName in _player.buffs:
		var buff := _player.buffs[id]
		var picture: Texture2D = preload("res://assets/icons/enrage.svg")
		for skill in _player.class_data.skills:
			if skill.id == id:
				picture = skill.icon
		list.append([picture, Color(1.0, 0.75, 0.4), buff.left, buff.name])
	var state := _player.statuses
	if state.is_burning():
		list.append([preload("res://assets/icons/flame.svg"), Color(1.0, 0.5, 0.2), state.burn_left, "화상"])
	if state.frozen:
		list.append([preload("res://assets/icons/frozen-block.svg"), Color(0.6, 0.9, 1.0), state.held_left, "빙결"])
	elif state.chill > 0.05:
		list.append([preload("res://assets/icons/snowflake-2.svg"), Color(0.5, 0.8, 1.0), -1.0, "냉기 %d%%" % roundi(state.chill * 100.0)])
	if state.bleed_stacks > 0:
		list.append([preload("res://assets/icons/bleeding-wound.svg"), Color(1.0, 0.3, 0.3), -1.0, "출혈 %d" % state.bleed_stacks])
	if state.poison_stacks > 0:
		list.append([preload("res://assets/icons/poison-bottle.svg"), Color(0.65, 0.95, 0.3), -1.0, "중독 %d" % state.poison_stacks])
	if state.corrosion > 0:
		list.append([preload("res://assets/icons/droplets.svg"), Color(0.85, 0.9, 0.25), -1.0, "부식 %d" % state.corrosion])
	if state.heat > 0.02:
		list.append([preload("res://assets/icons/sun.svg"), Color(1.0, lerpf(0.8, 0.25, state.heat), 0.2), -1.0, "열기 %d%%" % roundi(state.heat * 100.0)])
	var garb := _player.sets.status()
	if garb:
		list.append(garb)
	if _player.relics.gear > 0:
		list.append([preload("res://assets/icons/gears.svg"), Color(1.0, 0.7, 0.35), -1.0, "톱니 %d" % _player.relics.gear])
	for pact in Run.pacts:
		var bad: bool = pact.mods.values().any(func(v: float) -> bool: return v < 0.0)
		list.append([preload("res://assets/icons/uncertainty.svg"), Color(0.85, 0.55, 1.0) if bad else Color(0.6, 1.0, 0.75), -1.0, pact.name])
	return list


## 상태를 그림 칸으로 늘어놓는다. 남은 시간은 칸 아래에 쓴다.
func _draw_statuses(pos: Vector2) -> void:
	const CELL := 36.0
	for entry: Array in status_list():
		var cell := Rect2(pos, Vector2(CELL, CELL))
		draw_rect(cell, Color(0.04, 0.04, 0.06, 0.85))
		draw_texture_rect(entry[0], cell.grow(-5), false, entry[1])
		draw_rect(cell, Color(entry[1], 0.7), false, 1.5)
		_text(UiStyle.BODY_FONT, pos + Vector2(CELL * 0.5, CELL + 15), "%d초" % ceili(entry[2]) if entry[2] >= 0.0 else entry[3], 13, entry[1], true)
		pos.x += CELL + 28


func _draw_right(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	_text(font, pos - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), text, font_size, color)


func _draw_progress() -> void:
	var pos := Vector2(size.x - 20, 16 + TOUCH_MAP.y + 26) if Controls.touch else Vector2(size.x - 42, 36 + MAP_SIZE.y + 30)
	if Run.is_endless():
		_draw_endless(pos)
		return
	if Run.is_descent():
		_draw_descent(pos)
		return
	_shade(Rect2(pos.x - 330, pos.y - 24, 344, 84), true)
	_draw_right(UiStyle.HEAD_FONT, pos, "%s   %s" % [minimap.place_name(), _place], 20, UiStyle.TEXT)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 26), "돌파한 방  %d / %d" % [Run.stats.rooms, Run.stats.rooms_total], 18, UiStyle.TEXT_DIM)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 52), "◆ " + minimap.objective(), 18, UiStyle.GOLD)
	_draw_quest(pos + Vector2(0, 84))
	_draw_vows(pos + Vector2(-34, 104 if _quest and not in_fight() else 72))


## 세계에서 지금 있는 곳과 다음에 할 일.
func _draw_whereabouts() -> void:
	var pos := Vector2(size.x - 20, 16 + TOUCH_MAP.y + 26) if Controls.touch else Vector2(size.x - 42, 36 + MAP_SIZE.y + 30)
	var asked := RequestData.active()
	var step: Dictionary = world_map.stage.step
	_shade(Rect2(pos.x - 330, pos.y - 24, 344, 60 + 22 * (mini(asked.size(), 3) + int(not step.is_empty()))), true)
	_draw_right(UiStyle.HEAD_FONT, pos, "%s   %s" % [world_map.stage.whereabouts(), DayTime.title(Profile.hour)], 20, UiStyle.TEXT)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 26), "◆ " + world_map.stage.objective(), 18, UiStyle.GOLD)
	if step:
		_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 50), ("◉ %s의 그늘" if step.has("foil") else "◉ %s의 발자취") % WorldPlan.PLACES[step.place].name, 16, StoryData.of(Profile.class_id).partner_color.lightened(0.2))
		pos.y += 22
	# 다 한 부탁이 먼저 보인다.
	asked.sort_custom(func(a: RequestData, b: RequestData) -> bool: return a.is_ready() and not b.is_ready())
	for i in mini(asked.size(), 3):
		_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 50 + i * 22), "· " + asked[i].task(), 16, UiStyle.GOOD if asked[i].is_ready() else UiStyle.TEXT_DIM.lightened(0.2))


## 가장 가까운 의뢰의 진행도.
func _draw_quest(pos: Vector2) -> void:
	if _quest == null or in_fight():
		return
	_draw_right(UiStyle.BODY_FONT, pos, "의뢰  %s   %d / %d" % [_quest.display_name, _quest.current(), _quest.goal_amount], 16, UiStyle.TEXT_DIM)
	var bar := Rect2(pos + Vector2(-170, 8), Vector2(170, 4))
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(_quest.current()) / _quest.goal_amount, 4)), Color(UiStyle.GOLD, 0.8))


func _room_title(room: DungeonLayout.Room) -> String:
	var stage := get_tree().current_scene as DungeonStage
	return (stage.region if stage and stage.region else Run.region()).room_name(room.type)


func in_fight() -> bool:
	return minimap.in_fight()


## 물결 번호, 최고 기록, 지금까지 쌓인 심연의 법칙.
func _draw_endless(pos: Vector2) -> void:
	var stage := get_tree().current_scene as EndlessStage
	if stage == null:
		return
	_draw_right(UiStyle.HEAD_FONT, pos + Vector2(0, 8), "물결 %d" % maxi(stage.wave, 1), 32, UiStyle.GOLD_BRIGHT)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 34), "심연 %d층   최고 물결 %d" % [EndlessStage.floor_of(maxi(stage.wave, 1)), maxi(Run.best_before, int(Run.stats.rooms))], 18, UiStyle.TEXT_DIM)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 60), stage.objective(), 18, UiStyle.GOLD)
	var at := pos + Vector2(-34, 74)
	for id in stage.laws:
		_seal(at, AbyssLaw.TABLE[id].icon, AbyssLaw.TABLE[id].color, stage.laws[id])
		at.x -= 40


## 이어지는 한 판: 어느 막의 어디쯤인가. 지나온 걸음과 남은 걸음을 점으로 보여 준다.
func _draw_descent(pos: Vector2) -> void:
	var stage := get_tree().current_scene as DescentStage
	if stage == null or stage.plan == null:
		return
	var plan := stage.plan as DescentPlan
	_shade(Rect2(pos.x - 330, pos.y - 24, 344, 84), true)
	_draw_right(UiStyle.HEAD_FONT, pos, "%s   %s" % [DescentPlan.act_name(plan.act), stage.region.display_name], 20, UiStyle.TEXT)
	var at := pos + Vector2(-4, 20)
	if plan.act > 3:
		_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 26), "%d걸음" % maxi(stage.wave, 1), 18, UiStyle.TEXT_DIM)
	else:
		for step in range(DescentPlan.LAST, 0, -1):
			var lord := DescentPlan.is_lord(step)
			var tone := UiStyle.GOLD_BRIGHT if step == stage.wave and stage.in_combat or step == stage.wave + 1 and not stage.in_combat else UiStyle.GOLD_DIM if step <= stage.wave else Color(0.4, 0.4, 0.46)
			OrnateBox._diamond(get_canvas_item(), at, 7.5 if lord else 4.5, tone)
			if step == DescentPlan.LAST:
				OrnateBox._diamond(get_canvas_item(), at, 3.0, Color(0.04, 0.04, 0.06))
			at.x -= 26.0 if DescentPlan.is_lord(step - 1) else 16.0
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 52), "◆ " + stage.objective(), 18, UiStyle.GOLD)
	var spot := pos + Vector2(-34, 72)
	if Run.destiny:
		var fate: Dictionary = Destiny.TABLE[Run.destiny]
		_seal(spot, fate.icon, fate.color)
		_draw_right(UiStyle.BODY_FONT, spot + Vector2(-8, 24), fate.name, 17, Color(fate.color).lightened(0.2))
		spot.y += 42
	for id in stage.laws:
		_seal(spot, AbyssLaw.TABLE[id].icon, AbyssLaw.TABLE[id].color, stage.laws[id])
		spot.x -= 40


func _seal(at: Vector2, icon: Texture2D, tone: Color, count := 1) -> void:
	var cell := Rect2(at, Vector2(34, 34))
	draw_rect(cell, Color(0.04, 0.04, 0.06, 0.85))
	draw_texture_rect(icon, cell.grow(-5), false, tone)
	draw_rect(cell, Color(tone, 0.7), false, 1.5)
	if count > 1:
		_text(UiStyle.HEAD_FONT, at + Vector2(24, 34), str(count), 17, UiStyle.TEXT)


## 이번 탐험에 건 맹약.
func _draw_vows(at: Vector2) -> void:
	for id in Run.vows:
		var vow: Dictionary = Vow.TABLE[id]
		var cell := Rect2(at, Vector2(30, 30))
		draw_rect(cell, Color(0.04, 0.04, 0.06, 0.85))
		draw_texture_rect(vow.icon, cell.grow(-4), false, vow.color)
		draw_rect(cell, Color(vow.color, 0.7), false, 1.5)
		at.x -= 35


func _draw_gold() -> void:
	var amount := Run.gold if Run.active else Profile.gold
	var pos := Vector2(24, 116) if Controls.touch else Vector2(48, 36)
	_plate(pos - Vector2(14, 6), Vector2(170, 40), UiStyle.GOLD, 0.8)
	draw_texture_rect(COIN, Rect2(pos, Vector2(28, 28)), false, UiStyle.GOLD)
	_text(UiStyle.HEAD_FONT, pos + Vector2(38, 23), str(amount), 24, UiStyle.TEXT)


func _draw_boss() -> void:
	var at := 74.0
	for entry in _bosses:
		if is_instance_valid(entry.boss) and not entry.boss.is_dead:
			_draw_boss_bar(entry.boss, entry.ghost, at)
			at += 74.0


func _draw_boss_bar(boss: Boss, ghost: float, top: float) -> void:
	var bar := Vector2(minf(size.x * (0.38 if Controls.touch else 0.46), 860.0), 18)
	var pos := Vector2((size.x - bar.x) * 0.5, top)
	_text(UiStyle.HEAD_FONT, pos + Vector2(bar.x * 0.5, -13), boss.data.display_name, 27, UiStyle.GOLD_BRIGHT, true)
	_gauge(pos, bar, boss.health / boss.max_health, ghost, Color(0.74, 0.1, 0.24), UiStyle.GOLD)
	for side: float in [0.0, 1.0]:
		OrnateBox._diamond(get_canvas_item(), pos + Vector2(bar.x * side + (18.0 if side else -18.0), bar.y * 0.5), 9.0, UiStyle.GOLD)
	var below := bar.y + 14.0
	if boss.trial and boss.trial.gauge >= 0.0:
		_gauge(pos + Vector2(bar.x * 0.15, bar.y + 9), Vector2(bar.x * 0.7, 9), boss.trial.gauge, 0.0, boss.trial.gauge_color, UiStyle.GOLD_DIM)
		# 막 열렸을 때는 이름이 커졌다가 제자리로 줄어든다.
		var fresh := clampf(1.6 - boss.trial.age, 0.0, 1.0)
		var line := size.x * 0.5
		_shade(Rect2(line - 380, pos.y + bar.y + 18, 760, 72 + 14 * fresh))
		_text(UiStyle.HEAD_FONT, Vector2(line, pos.y + bar.y + 48 + 10 * fresh), boss.trial.title, roundi(26 + 12 * fresh), UiStyle.GOLD_BRIGHT, true)
		_text(UiStyle.BODY_FONT, Vector2(line, pos.y + bar.y + 76 + 14 * fresh), boss.trial.advice, 20, Color(0.85, 0.94, 1.0), true)
		below += 76.0
		var omens := boss.trial.omens()
		for i in omens.size():
			_draw_omen(pos + Vector2(bar.x * 0.5 + (i - (omens.size() - 1) * 0.5) * 52.0, bar.y + 108 + (4 if i == 0 else 0)), omens[i] > 0, 19.0 if i == 0 else 11.0)
		below += 46.0 if omens else 0.0
	elif boss.exposed > 0.0:
		_text(UiStyle.HEAD_FONT, pos + Vector2(bar.x * 0.5, bar.y + 27), "무방비", 21, Color(0.55, 0.85, 1.0), true)
		below += 22.0
	_draw_status(boss, pos + Vector2(0, below))
	for i in boss.data.phase_thresholds.size():
		var x := pos.x + bar.x * boss.data.phase_thresholds[i]
		OrnateBox._diamond(get_canvas_item(), Vector2(x, pos.y + bar.y + 3), 6.0, UiStyle.GOLD_DIM if i < boss.phase else UiStyle.GOLD_BRIGHT)


## 해는 햇살, 달은 초승달. 색을 못 가려도 모양으로 안다.
func _draw_omen(at: Vector2, sun: bool, radius: float) -> void:
	draw_circle(at, radius * 1.5, Color(0.03, 0.03, 0.05, 0.8))
	if sun:
		for i in 8:
			var out := Vector2.from_angle(TAU * i / 8.0)
			draw_line(at + out * radius * 0.75, at + out * radius * 1.2, Color(1.0, 0.75, 0.3), radius * 0.18, true)
		draw_circle(at, radius * 0.55, Color(1.0, 0.75, 0.3), true, -1.0, true)
		return
	var points := PackedVector2Array()
	for i in 15:
		points.append(at + Vector2.from_angle(lerpf(0.9, TAU - 0.9, i / 14.0)) * radius)
	for i in 13:
		points.append(at + Vector2(radius * 0.42, 0) + Vector2.from_angle(lerpf(TAU - 1.35, 1.35, (i + 1) / 14.0)) * radius * 0.8)
	draw_colored_polygon(points, Color(0.5, 0.7, 1.0))


## 끝을 비스듬히 깎은 막대. 잔상, 채움, 윗면의 빛을 차례로 그린다.
func _gauge(pos: Vector2, box: Vector2, ratio: float, ghost: float, color: Color, edge: Color) -> void:
	var slant := box.y * 0.5
	var shape := func(width: float, grow: float) -> PackedVector2Array:
		return PackedVector2Array([pos + Vector2(-grow, -grow), pos + Vector2(width + grow + slant * 0.5, -grow), pos + Vector2(maxf(width + grow - slant * 0.5, 0.6 - grow), box.y + grow), pos + Vector2(-grow, box.y + grow)])
	draw_colored_polygon(shape.call(box.x, 4.0), Color(0, 0, 0, 0.55))
	draw_colored_polygon(shape.call(box.x, 1.0), Color(0.05, 0.04, 0.06, 0.95))
	if ghost > 0.004:
		draw_colored_polygon(shape.call(box.x * ghost, 0.0), Color(0.98, 0.84, 0.62))
	if ratio > 0.004:
		var body: PackedVector2Array = shape.call(box.x * ratio, 0.0)
		draw_polygon(body, PackedColorArray([color.lightened(0.22), color.lightened(0.22), color.darkened(0.35), color.darkened(0.35)]))
	var frame: PackedVector2Array = shape.call(box.x, 3.0)
	frame.append(frame[0])
	draw_polyline(frame, edge, 1.6, true)


func _draw_warning() -> void:
	if _warning.is_empty():
		return
	var center := Vector2(size.x * 0.5, size.y * 0.3)
	var color: Color = _warning.color
	var alpha := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
	_shade(Rect2(center.x - 340, center.y - 34, 680, 90))
	_text(UiStyle.HEAD_FONT, center, _warning.title, 32, Color(color, alpha), true)
	_text(UiStyle.BODY_FONT, center + Vector2(0, 28), _warning.advice, 20, UiStyle.TEXT, true)
	var bar := Rect2(center + Vector2(-110, 42), Vector2(220, 5))
	draw_rect(bar.grow(2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _warning.left / _warning.total, bar.size.y)), color)


## 오른쪽으로 사라지는 어두운 받침과 왼쪽 색 띠.
func _plate(pos: Vector2, box: Vector2, color: Color, alpha: float) -> void:
	var dark := Color(0.02, 0.018, 0.03, 0.78 * alpha)
	var clear := Color(dark, 0.0)
	var middle := pos + Vector2(box.x * 0.6, 0)
	draw_polygon(PackedVector2Array([pos, middle, middle + Vector2(0, box.y), pos + Vector2(0, box.y)]), PackedColorArray([dark, dark, dark, dark]))
	draw_polygon(PackedVector2Array([middle, pos + Vector2(box.x, 0), pos + box, middle + Vector2(0, box.y)]), PackedColorArray([dark, clear, clear, dark]))
	draw_rect(Rect2(pos, Vector2(3, box.y)), Color(color, alpha))


func _draw_toasts() -> void:
	for i in _toasts.size():
		var toast := _toasts[_toasts.size() - 1 - i]
		var alpha := clampf((TOAST_TIME - toast.age) * 2.0, 0.0, 1.0)
		var pos := Vector2(56 - 40.0 * pow(1.0 - minf(toast.age * 5.0, 1.0), 2.0), 246 + i * 42 if Controls.touch else size.y - 290 - i * 46)
		var color: Color = toast.color
		var width := UiStyle.HEAD_FONT.get_string_size(toast.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_plate(pos - Vector2(12, 27), Vector2(width * 1.25 + 90, 39), color, alpha)
		if toast.icon:
			draw_texture_rect(toast.icon, Rect2(pos - Vector2(0, 24), Vector2(32, 32)), false, Color(color, alpha))
			pos.x += 42
		_text(UiStyle.HEAD_FONT, pos, toast.text, 20, Color(color, alpha))


func _draw_banner() -> void:
	if _banner_time <= 0.0:
		return
	var alpha := minf(_banner_time / 0.6, 1.0) * minf((BANNER_TIME - _banner_time) / 0.25, 1.0)
	var center := Vector2(size.x * 0.5, size.y * (0.7 if _banner_low else 0.2))
	_text(UiStyle.HEAD_FONT, center, _banner, 52, Color(UiStyle.TEXT, alpha), true)
	var half := 280.0 * alpha
	for side: float in [-1.0, 1.0]:
		draw_polyline_colors(PackedVector2Array([center + Vector2(12 * side, 22), center + Vector2(half * side, 22)]), PackedColorArray([Color(UiStyle.GOLD, alpha), Color(UiStyle.GOLD, 0.0)]), 2.0, true)
	OrnateBox._diamond(get_canvas_item(), center + Vector2(0, 22), 6.0, Color(UiStyle.GOLD_BRIGHT, alpha))
	if _banner_sub:
		_text(UiStyle.BODY_FONT, center + Vector2(0, 54), _banner_sub, 22, Color(UiStyle.TEXT_DIM, alpha), true)


## 상호작용 안내 글자를 감싸는 칸. 터치에서는 이 칸이 버튼이다.
func prompt_rect() -> Rect2:
	var width := UiStyle.HEAD_FONT.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	return Rect2(size.x * 0.5 - width * 0.5 - 30, size.y * 0.72 - 45, width + 60, 66)


func _draw_hints() -> void:
	if prompt:
		draw_style_box(_pill, prompt_rect())
		_text(UiStyle.HEAD_FONT, Vector2(size.x * 0.5, size.y * 0.72), prompt, 28, Color(1.0, 0.9, 0.66), true)
	if Settings.values.show_fps:
		_text(UiStyle.BODY_FONT, Vector2(size.x * 0.5, 24), "%d FPS · 3D %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)], 17, Color(0.7, 1.0, 0.75), true)
	if _hint_time <= 0.0 or is_instance_valid(coach):
		return
	if Controls.touch:
		var words := "왼쪽을 끌어 이동, 버튼을 끌면 직접 조준"
		var middle := Vector2(size.x * 0.44, size.y - 58)
		var wide := UiStyle.BODY_FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
		var fade := minf(_hint_time, 1.0)
		# 세계의 이름표와 겹쳐도 읽히게 바탕을 깐다.
		draw_rect(Rect2(middle.x - wide * 0.5, middle.y - 25, wide, 36), Color(0.03, 0.03, 0.05, 0.86 * fade))
		_text(UiStyle.BODY_FONT, middle, words, 20, Color(UiStyle.TEXT, fade), true)
		return
	var alpha := minf(_hint_time, 1.0) * 0.9
	var y := size.y - SLOT - 52 if Run.active or _player.skills_enabled else size.y - 40
	_text(UiStyle.BODY_FONT, Vector2(size.x * 0.5, y), "좌클릭 공격      %s      %s 회피      %s 모험가      %s 지도%s" % ["우클릭 방어 (맞기 직전이면 완벽 방어)" if _player.class_data.guards else _player.class_data.secondary_note, Controls.key_text(&"dodge"), Controls.key_text(&"inventory"), Controls.key_text(&"map"), "      %s 탈것" % Controls.key_text(&"mount") if _player.steed else ""], 19, Color(UiStyle.TEXT, alpha), true)
