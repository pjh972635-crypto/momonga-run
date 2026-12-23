class_name Hud
extends Control
## 인게임 HUD: 체력/기력, 웨이브 안내, 몬스터 체력바, 데미지 숫자.

const BAR_POS := Vector2(56, -142)
const HEALTH_SIZE := Vector2(430, 26)
const STAMINA_SIZE := Vector2(330, 10)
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
var _xp := 0.0
var _place := ""
## 환경 장치 예고: {title, advice, left, total, color}
var _warning := {}
## 화면 아래 중앙에 띄울 상호작용 안내.
var prompt := ""

var minimap := Minimap.new()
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
	Events.room_entered.connect(func(room: DungeonLayout.Room) -> void: _place = Run.region().room_name(room.type))
	Events.region_warning.connect(func(title: String, advice: String, seconds: float, color: Color) -> void: _warning = {"title": title, "advice": advice, "left": seconds, "total": seconds, "color": color})
	Events.status_damage.connect(_on_status_damage)
	Events.player_healed.connect(_on_healed)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var map := TOUCH_MAP if Controls.touch else MAP_SIZE
	var margin := Vector2(18, 16) if Controls.touch else Vector2(40, 36)
	minimap.offset_left = -map.x - margin.x
	minimap.offset_right = -margin.x
	minimap.offset_top = margin.y
	minimap.offset_bottom = margin.y + map.y
	add_child(minimap)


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


func clear_banner() -> void:
	_banner_time = 0.0
	# 창이 뜨면 게임이 멈춰 _process가 돌지 않으므로 직접 다시 그린다.
	queue_redraw()


func _on_healed(amount: float) -> void:
	if amount >= 2.0:
		_numbers.append({"pos": _player.global_position + Vector3.UP * 2.3, "age": 0.0, "drift": randf_range(-20, 20), "size": 24, "color": Color(0.5, 1.0, 0.55), "text": "+%d" % roundi(amount)})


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
	var number := {"pos": target.global_position + Vector3.UP * 2.1, "age": 0.0, "drift": randf_range(-34, 34), "size": 30, "color": Color.WHITE, "text": ""}
	match result:
		DamageInfo.Result.HIT:
			number.text = str(roundi(dealt))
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
		_numbers.append({"pos": target.global_position + Vector3.UP * 1.9, "age": 0.0, "drift": randf_range(-20, 20), "size": 22, "color": Color(1.0, 0.55, 0.2), "text": str(maxi(1, roundi(amount)))})
	if _enemies.has(target.get_instance_id()):
		_enemies[target.get_instance_id()].shown = TOTAL_ENEMY_BAR_TIME


func _process(delta: float) -> void:
	if _player == null or not visible:
		return
	_health = _player.health / _player.max_health
	_health_ghost = maxf(_health, _health_ghost - delta * 0.35) if _hurt < 0.6 else _health_ghost
	_xp = lerpf(_xp, float(Run.xp) / Run.xp_needed(), 1.0 - exp(-8.0 * delta))
	for entry in _bosses:
		if is_instance_valid(entry.boss):
			entry.ghost = maxf(entry.boss.health / entry.boss.max_health, entry.ghost - delta * 0.2)
	for toast in _toasts:
		toast.age += delta
	_toasts = _toasts.filter(func(t: Dictionary) -> bool: return t.age < TOAST_TIME)
	_stamina = _player.stamina / _player.max_stamina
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


func _draw() -> void:
	if _player == null:
		return
	_draw_enemy_bars()
	_draw_numbers()
	_draw_vitals()
	if Run.active:
		_draw_statuses(Vector2(24, 152) if Controls.touch else Vector2(BAR_POS.x + 2, size.y + BAR_POS.y - 100))
		if not Controls.touch:
			_draw_skills()
		_draw_progress()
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


## 오른쪽 끝이 비스듬한 막대.
func _slant(pos: Vector2, bar: Vector2, ratio: float, color: Color) -> void:
	var width := bar.x * clampf(ratio, 0.0, 1.0)
	if width < 1.0:
		return
	var slant := minf(bar.y * 0.5, width)
	draw_colored_polygon(PackedVector2Array([pos, pos + Vector2(width, 0), pos + Vector2(width - slant, bar.y), pos + Vector2(0, bar.y)]), color)


func _draw_vitals() -> void:
	# 터치에서는 왼쪽 아래가 이동 스틱 자리라 왼쪽 위로 옮긴다.
	var origin := Vector2(24, 46) if Controls.touch else Vector2(BAR_POS.x, size.y + BAR_POS.y)
	var health_size := Vector2(300, HEALTH_SIZE.y) if Controls.touch else HEALTH_SIZE
	var stamina_size := Vector2(240, STAMINA_SIZE.y) if Controls.touch else STAMINA_SIZE
	_text(UiStyle.HEAD_FONT, origin + Vector2(2, -14), "%s   Lv.%d" % [_player.class_data.display_name, Run.level] if Run.active else _player.class_data.display_name, 24, UiStyle.GOLD)
	_slant(origin - Vector2(4, 4), health_size + Vector2(12, 8), 1.0, UiStyle.GOLD_DIM)
	_slant(origin - Vector2(2, 2), health_size + Vector2(7, 4), 1.0, Color(0.03, 0.02, 0.03))
	_slant(origin, health_size, _health_ghost, Color(0.95, 0.78, 0.55))
	_slant(origin, health_size, _health, UiStyle.BLOOD.lerp(Color(1, 0.4, 0.35), _hurt))
	_slant(origin, Vector2(health_size.x, 7), _health, Color(1, 0.45, 0.4, 0.3))
	_text(UiStyle.BODY_FONT, origin + Vector2(12, 20), "%d / %d" % [ceili(_player.health), ceili(_player.max_health)], 17, UiStyle.TEXT)
	var low := origin + Vector2(0, health_size.y + 9)
	_slant(low - Vector2(2, 2), stamina_size + Vector2(6, 4), 1.0, Color(0.03, 0.02, 0.03).lerp(Color(0.8, 0.1, 0.1), _deny))
	_slant(low, stamina_size, _stamina, UiStyle.STAMINA)
	_draw_power(low + Vector2(0, stamina_size.y + 9))
	if _player.shield > 0.0:
		_slant(origin, Vector2(health_size.x, 9), _player.shield / _player.max_health, Color(0.55, 0.85, 1.0, 0.9))
	if Run.active:
		var bar := Rect2(0, size.y - 5, size.x, 5)
		draw_rect(bar, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bar.position, Vector2(size.x * _xp, 5)), Color(0.42, 0.62, 0.95))
		_text(UiStyle.BODY_FONT, Vector2(origin.x, 136.0 if Controls.touch else size.y - 24), "경험치  %d / %d" % [Run.xp, Run.xp_needed()], 16, UiStyle.TEXT_DIM)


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
		var bar := Vector2(240.0 if Controls.touch else STAMINA_SIZE.x, 14)
		_slant(pos - Vector2(2, 0), bar + Vector2(6, 4), 1.0, Color(0.03, 0.02, 0.03).lerp(Color(0.8, 0.1, 0.1), _deny))
		_slant(pos + Vector2(0, 2), bar, kit.value / kit.maximum, color)
		pos.x += bar.x + 8
	var status := Controls.hint(kit.status_text())
	_text(UiStyle.BODY_FONT, pos + Vector2(4, 17), data.power_name + ("  " + status if status else ""), 16, color.lerp(UiStyle.TEXT, 0.35))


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
		var head: Vector3 = enemy.get_global_transform_interpolated().origin + Vector3.UP * (2.75 * enemy.data.model_scale)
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
	var skills := _player.class_data.skills
	var x := size.x * 0.5 - skills.size() * (SLOT + 12) * 0.5
	var y := size.y - SLOT - 34
	for i in skills.size():
		var rect := Rect2(x + i * (SLOT + 12), y, SLOT, SLOT)
		var unlocked := _player.skill_unlocked(i)
		var left := _player.cooldowns[i]
		var ready := unlocked and left <= 0.0 and _player.can_afford(i)
		draw_rect(rect, Color(0.04, 0.04, 0.06, 0.88))
		draw_texture_rect(skills[i].icon, rect.grow(-9), false, Color(1, 0.9, 0.7) if ready else Color(0.45, 0.45, 0.5, 0.8 if unlocked else 0.25))
		if not unlocked:
			draw_texture_rect(LOCK, Rect2(rect.get_center() - Vector2(12, 16), Vector2(24, 24)), false, UiStyle.TEXT_DIM)
			_text(UiStyle.BODY_FONT, rect.get_center() + Vector2(0, 26), "Lv.%d" % skills[i].unlock_level, 15, UiStyle.TEXT_DIM, true)
		elif left > 0.0:
			var ratio := left / _player.skill_cooldown(i)
			draw_rect(Rect2(rect.position, Vector2(SLOT, SLOT * ratio)), Color(0, 0, 0, 0.62))
			_text(UiStyle.HEAD_FONT, rect.get_center() + Vector2(0, 10), "%.1f" % left if left < 3.0 else str(ceili(left)), 26, UiStyle.TEXT, true)
		draw_rect(rect, UiStyle.GOLD if ready else UiStyle.GOLD_DIM * Color(1, 1, 1, 0.6), false, 2.0)
		if unlocked:
			_text(UiStyle.BODY_FONT, rect.position + Vector2(5, SLOT - 6), Controls.key_text(StringName("skill_%d" % (i + 1))), 16, UiStyle.TEXT)
		for rank in _player.skill_ranks.get(skills[i].id, 0):
			draw_circle(rect.position + Vector2(SLOT - 9 - rank * 10, 9), 3.5, UiStyle.GOLD)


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
	_draw_right(UiStyle.HEAD_FONT, pos, "%s   %s" % [Run.region().display_name, _place], 20, UiStyle.TEXT)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 26), "돌파한 방  %d / %d" % [Run.stats.rooms, Run.stats.rooms_total], 18, UiStyle.TEXT_DIM)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 52), minimap.objective(), 18, UiStyle.GOLD)


## 물결 번호, 최고 기록, 지금까지 쌓인 심연의 법칙.
func _draw_endless(pos: Vector2) -> void:
	var stage := get_tree().current_scene as EndlessStage
	if stage == null:
		return
	_draw_right(UiStyle.HEAD_FONT, pos + Vector2(0, 8), "물결 %d" % maxi(stage.wave, 1), 32, UiStyle.GOLD_BRIGHT)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 34), "최고 %d" % maxi(Run.best_before, int(Run.stats.rooms)), 18, UiStyle.TEXT_DIM)
	_draw_right(UiStyle.BODY_FONT, pos + Vector2(0, 60), stage.objective(), 18, UiStyle.GOLD)
	var at := pos + Vector2(-34, 74)
	for id in stage.laws:
		var law: Dictionary = AbyssLaw.TABLE[id]
		var cell := Rect2(at, Vector2(34, 34))
		draw_rect(cell, Color(0.04, 0.04, 0.06, 0.85))
		draw_texture_rect(law.icon, cell.grow(-5), false, law.color)
		draw_rect(cell, Color(law.color, 0.7), false, 1.5)
		if stage.laws[id] > 1:
			_text(UiStyle.HEAD_FONT, at + Vector2(24, 34), str(stage.laws[id]), 17, UiStyle.TEXT)
		at.x -= 40


func _draw_gold() -> void:
	var amount := Run.gold if Run.active else Profile.gold
	var pos := Vector2(214, 122) if Controls.touch else Vector2(54, 40)
	if Controls.touch and not Run.active:
		pos = Vector2(24, 146)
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
	_draw_status(boss, pos + Vector2(0, bar.y + 14))
	for i in boss.data.phase_thresholds.size():
		var x := pos.x + bar.x * boss.data.phase_thresholds[i]
		OrnateBox._diamond(get_canvas_item(), Vector2(x, pos.y + bar.y + 3), 6.0, UiStyle.GOLD_DIM if i < boss.phase else UiStyle.GOLD_BRIGHT)


## 끝을 비스듬히 깎은 막대. 잔상, 채움, 윗면의 빛을 차례로 그린다.
func _gauge(pos: Vector2, box: Vector2, ratio: float, ghost: float, color: Color, edge: Color) -> void:
	var slant := box.y * 0.5
	var shape := func(width: float, grow: float) -> PackedVector2Array:
		return PackedVector2Array([pos + Vector2(-grow, -grow), pos + Vector2(width + grow + slant * 0.5, -grow), pos + Vector2(width + grow - slant * 0.5, box.y + grow), pos + Vector2(-grow + slant * 0.0, box.y + grow)])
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
	_text(UiStyle.HEAD_FONT, center, _warning.title, 32, Color(color, alpha), true)
	_text(UiStyle.BODY_FONT, center + Vector2(0, 28), _warning.advice, 20, UiStyle.TEXT, true)
	var bar := Rect2(center + Vector2(-110, 42), Vector2(220, 5))
	draw_rect(bar.grow(2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _warning.left / _warning.total, bar.size.y)), color)


func _draw_toasts() -> void:
	for i in _toasts.size():
		var toast := _toasts[_toasts.size() - 1 - i]
		var alpha := clampf((TOAST_TIME - toast.age) * 2.0, 0.0, 1.0)
		var pos := Vector2(56 - 40.0 * pow(1.0 - minf(toast.age * 5.0, 1.0), 2.0), 236 + i * 40 if Controls.touch else size.y - 280 - i * 44)
		var color: Color = toast.color
		if toast.icon:
			draw_texture_rect(toast.icon, Rect2(pos - Vector2(0, 26), Vector2(34, 34)), false, Color(color, alpha))
			pos.x += 44
		_text(UiStyle.HEAD_FONT, pos, toast.text, 22, Color(color, alpha))


func _draw_banner() -> void:
	if _banner_time <= 0.0:
		return
	var alpha := minf(_banner_time / 0.6, 1.0) * minf((BANNER_TIME - _banner_time) / 0.25, 1.0)
	var center := Vector2(size.x * 0.5, size.y * (0.7 if _banner_low else 0.2))
	_text(UiStyle.HEAD_FONT, center, _banner, 52, Color(UiStyle.TEXT, alpha), true)
	var half := 210.0 * alpha
	draw_line(center + Vector2(-half, 20), center + Vector2(half, 20), Color(UiStyle.GOLD, alpha), 1.5)
	if _banner_sub:
		_text(UiStyle.BODY_FONT, center + Vector2(0, 54), _banner_sub, 22, Color(UiStyle.TEXT_DIM, alpha), true)


## 상호작용 안내 글자를 감싸는 칸. 터치에서는 이 칸이 버튼이다.
func prompt_rect() -> Rect2:
	var width := UiStyle.HEAD_FONT.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	return Rect2(size.x * 0.5 - width * 0.5 - 30, size.y * 0.72 - 45, width + 60, 66)


func _draw_hints() -> void:
	if prompt:
		if Controls.touch:
			var pill := prompt_rect()
			draw_rect(pill, Color(0.12, 0.09, 0.06, 0.92))
			draw_rect(pill, UiStyle.GOLD, false, 2.5)
		_text(UiStyle.HEAD_FONT, Vector2(size.x * 0.5, size.y * 0.72), prompt, 28, Color(1.0, 0.9, 0.66), true)
	if Settings.values.show_fps:
		_text(UiStyle.BODY_FONT, Vector2(size.x * 0.5, 24), "%d FPS · 3D %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)], 17, Color(0.7, 1.0, 0.75), true)
	if _hint_time <= 0.0:
		return
	if Controls.touch:
		_text(UiStyle.BODY_FONT, Vector2(size.x * 0.44, size.y - 58), "왼쪽을 끌어 이동 · 버튼을 끌면 직접 조준", 20, Color(UiStyle.TEXT, minf(_hint_time, 1.0) * 0.9), true)
		return
	var alpha := minf(_hint_time, 1.0) * 0.9
	var y := size.y - SLOT - 62 if Run.active else size.y - 40
	_text(UiStyle.BODY_FONT, Vector2(size.x * 0.5, y), "좌클릭 공격      %s      %s 회피      %s 모험가      %s 지도" % ["우클릭 방어 (맞기 직전이면 완벽 방어)" if _player.class_data.guards else _player.class_data.secondary_note, Controls.key_text(&"dodge"), Controls.key_text(&"inventory"), Controls.key_text(&"map")], 19, Color(UiStyle.TEXT, alpha), true)
