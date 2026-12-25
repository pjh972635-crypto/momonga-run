class_name TouchControls
extends Control
## 화면 터치 조작. 왼쪽은 떠다니는 이동 스틱, 오른쪽은 공격·회피·보조·스킬 버튼.
## 누르기만 하면 자동 조준, 버튼을 누른 채 끌면 그 방향으로 직접 조준한다.
## 스킬은 손을 뗄 때 나가므로 끌어서 조준할 시간이 있다.

const STICK_RADIUS := 86.0
const AIM_START := 26.0
const AIM_FULL := 120.0
## 끌어서 쏜 뒤에도 투사체가 나갈 때까지 조준을 유지하는 시간.
const AIM_HOLD := 0.9
const ATTACK := &"attack"
const DODGE := &"dodge"
const SECOND := &"secondary"
const SWORDS := preload("res://assets/icons/crossed-swords.svg")
const BAG := preload("res://assets/icons/knapsack.svg")
const DASH := preload("res://assets/icons/sprint.svg")
const LOCK := preload("res://assets/icons/padlock.svg")

var move := Vector2.ZERO
var attack_pressed := false
var secondary_pressed := false
var dodge_pressed := false
var skill_pressed := -1
## 화면 기준 조준 방향과 세기(0~1). 직접 조준하지 않으면 0.
var aim := Vector2.ZERO
var aim_range := 8.0

var _player: Player
var _hud: Hud
## 손가락 번호 -> {id: 버튼 이름, start: 처음 누른 곳, now: 현재 위치}
var _fingers: Dictionary[int, Dictionary] = {}
var _aim_hold := 0.0
var _was_active := true
var _insets := Vector4.ZERO


## 노치와 둥근 모서리를 피할 여백 (왼쪽, 위, 오른쪽, 아래). 화면 좌표 단위.
static func safe_insets(view: Vector2) -> Vector4:
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if not OS.has_feature("mobile") or window.x <= 0.0 or safe.size.x <= 0.0:
		return Vector4.ZERO
	var unit := view.x / window.x
	return Vector4(maxf(safe.position.x, 0.0), maxf(safe.position.y, 0.0), maxf(window.x - safe.end.x, 0.0), maxf(window.y - safe.end.y, 0.0)) * unit


func setup(player: Player, hud: Hud) -> void:
	_player = player
	_hud = hud
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Controls.pad = self


func _exit_tree() -> void:
	if Controls.pad == self:
		Controls.pad = null


## 창이 뜨면 눌린 버튼을 모두 놓은 것으로 본다. 이동 엄지는 계속 따라가서
## 창이 닫히는 순간 밀고 있던 방향으로 이어 움직인다. 앱이 가려지면 엄지도 놓는다.
func clear(drop_stick := false) -> void:
	for index: int in _fingers.keys():
		if drop_stick or _fingers[index].id != &"stick":
			_fingers.erase(index)
	_pull = Vector2.ZERO
	move = Vector2.ZERO
	aim = Vector2.ZERO
	_aim_hold = 0.0
	consume()


## 한 번 누름은 물리 틱에서 읽은 뒤 지운다.
func consume() -> void:
	attack_pressed = false
	secondary_pressed = false
	dodge_pressed = false
	skill_pressed = -1


func is_held(id: StringName) -> bool:
	return _fingers.values().any(func(f: Dictionary) -> bool: return f.id == id)


func active() -> bool:
	return _hud.visible and not get_tree().paused and not Router.busy and not _player.is_dead


## 버튼 이름 -> Vector3(중심 x, 중심 y, 반지름)
func buttons() -> Dictionary[StringName, Vector3]:
	var k: float = Settings.values.touch_size
	var corner := Vector2(size.x - _insets.z, size.y - _insets.w) - Vector2(122, 118) * k
	var result: Dictionary[StringName, Vector3] = {ATTACK: Vector3(corner.x, corner.y, 64 * k)}
	result[DODGE] = _around(corner, 8.0, 150.0 * k, 45.0 * k)
	if Run.active or _player.skills_enabled:
		result[SECOND] = _around(corner, 62.0, 150.0 * k, 45.0 * k)
		for i in _player.class_data.skills.size():
			result[StringName("skill_%d" % (i + 1))] = _around(corner, 2.0 + i * 25.0, 258.0 * k, 42.0 * k)
	if _player.steed:
		result[&"mount"] = _around(corner, 104.0, 258.0 * k, 38.0 * k)
	if Run.active:
		result[&"draw"] = Vector3(_insets.x + 62, _insets.y + 62, 44)
	var top := Vector2(size.x - _insets.z - Hud.TOUCH_MAP.x - 62, _insets.y + 48)
	result[&"pause"] = Vector3(top.x, top.y, 30)
	result[&"inventory"] = Vector3(top.x - 76, top.y, 30)
	return result


func _around(center: Vector2, degrees: float, distance: float, radius: float) -> Vector3:
	var pos := center + Vector2.LEFT.rotated(deg_to_rad(degrees)) * distance
	return Vector3(pos.x, pos.y, radius)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			_release(event.index, event.canceled)
		elif active():
			_press(event.index, event.position)
	elif event is InputEventScreenDrag:
		if _fingers.has(event.index):
			_fingers[event.index].now = event.position
			_update()
		elif active() and event.position.x < size.x * 0.45 and not is_held(&"stick"):
			# 창이 떠 있을 때 댄 엄지는 그 자리에서 스틱을 잡는다.
			_fingers[event.index] = {"id": &"stick", "start": event.position, "now": event.position}


func _press(index: int, pos: Vector2) -> void:
	var id := &""
	var best := INF
	var all := buttons()
	for key in all:
		var spot := all[key]
		var distance := pos.distance_to(Vector2(spot.x, spot.y))
		# 손가락은 뭉툭하므로 그림보다 조금 넓게 받는다.
		if distance < spot.z * 1.22 and distance - spot.z < best:
			best = distance - spot.z
			id = key
	if id == &"" and _hud.map_area().has_point(pos):
		id = &"map"
	if id == &"" and _hud.prompt and _hud.prompt_rect().grow(16).has_point(pos - _hud.position):
		id = &"interact"
	if id == &"" and pos.x < size.x * 0.45 and not is_held(&"stick"):
		id = &"stick"
	match id:
		&"":
			return
		&"pause", &"inventory", &"map", &"mount", &"draw":
			_send(id)
			return
		&"interact":
			_send(&"skill_2")
			return
		ATTACK:
			attack_pressed = true
		SECOND:
			secondary_pressed = true
		DODGE:
			dodge_pressed = true
	_fingers[index] = {"id": id, "start": pos, "now": pos}
	_update()


func _release(index: int, canceled: bool) -> void:
	if not _fingers.has(index):
		return
	_update()
	var id: StringName = _fingers[index].id
	_fingers.erase(index)
	if String(id).begins_with("skill_") and not canceled:
		skill_pressed = int(String(id).trim_prefix("skill_")) - 1
		aim_range = _skill_range(skill_pressed)
		var pull: Vector2 = _pull
		aim = pull
		_aim_hold = AIM_HOLD if pull else 0.0
	_update()


var _pull := Vector2.ZERO


func _update() -> void:
	move = Vector2.ZERO
	_pull = Vector2.ZERO
	var stick_origin := Vector2.ZERO
	for finger: Dictionary in _fingers.values():
		var drag: Vector2 = finger.now - finger.start
		if finger.id == &"stick":
			if drag.length() > STICK_RADIUS:
				# 스틱이 손가락을 따라와 방향을 바로 뒤집을 수 있다.
				finger.start = finger.now - drag.limit_length(STICK_RADIUS)
			stick_origin = drag / (STICK_RADIUS * 0.75)
			move = Vector2.ZERO if stick_origin.length() < 0.16 or not active() else stick_origin.limit_length(1.0)
		elif finger.id != DODGE and drag.length() > AIM_START:
			_pull = drag.limit_length(AIM_FULL) / AIM_FULL
			aim_range = _skill_range(int(String(finger.id).trim_prefix("skill_")) - 1) if String(finger.id).begins_with("skill_") else 8.0
	if _pull:
		aim = _pull
		_aim_hold = 0.0
	elif _aim_hold <= 0.0:
		aim = Vector2.ZERO


func _skill_range(index: int) -> float:
	var skill := _player.class_data.skills[index]
	var reach := 6.0
	if skill.kind == SkillData.Kind.CHARGE:
		reach = skill.magnitude
	elif skill.attack:
		reach = maxf(skill.attack.max_range if skill.attack.max_range > 0.0 else skill.attack.reach, skill.attack.lunge)
	return clampf(reach, 3.0, 12.0)


func _send(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _process(delta: float) -> void:
	_insets = safe_insets(size)
	if _aim_hold > 0.0:
		_aim_hold -= delta
		if _aim_hold <= 0.0:
			_update()
	var on := active()
	if on != _was_active:
		_was_active = on
		if on:
			_update()
		else:
			clear()
	queue_redraw()


# --- 그리기 ---

func _draw() -> void:
	if _player == null or not active():
		return
	_draw_aim()
	_draw_stick()
	var all := buttons()
	var wanted := _hud.coach.wanted() if is_instance_valid(_hud.coach) else &""
	for id in all:
		var spot := all[id]
		var center := Vector2(spot.x, spot.y)
		if id == wanted:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
			draw_circle(center, spot.z + 8.0 + pulse * 6.0, Color(UiStyle.GOLD_BRIGHT, 0.2 + 0.2 * pulse), true, -1.0, true)
		if String(id).begins_with("skill_"):
			_draw_skill(center, spot.z, int(String(id).trim_prefix("skill_")) - 1, is_held(id))
			continue
		if id == &"draw":
			# 고리와 숫자는 화면이 그린다. 여기서는 눌린 것만 알린다.
			if is_held(id):
				draw_circle(center, spot.z, Color(UiStyle.GOLD_BRIGHT, 0.25), true, -1.0, true)
			continue
		var ready := true
		var icon: Texture2D = null
		match id:
			ATTACK: icon = SWORDS
			DODGE:
				icon = DASH
				ready = _player.stamina >= _player.class_data.dodge_cost * _player.kit.dodge_cost_multiplier()
			SECOND:
				icon = _player.class_data.secondary_icon
				ready = _player.class_data.guards or _player.kit.can_secondary()
			&"inventory": icon = BAG
			&"mount":
				icon = _player.steed.info.icon
				ready = _player.is_riding() or _hud.world_map.stage.fighting() == false
		_disc(center, spot.z, ready, is_held(id))
		if icon:
			var box := Rect2(center, Vector2.ZERO).grow(spot.z * 0.6)
			draw_texture_rect(icon, box, false, Color(1, 0.92, 0.75, 0.92) if ready else Color(0.5, 0.5, 0.55, 0.7))
		else:
			for x: float in [-7.0, 7.0]:
				draw_rect(Rect2(center + Vector2(x - 3.5, -12), Vector2(7, 24)), UiStyle.TEXT)


func _disc(center: Vector2, radius: float, ready: bool, held: bool) -> void:
	draw_circle(center, radius, Color(0.24, 0.17, 0.1, 0.8) if held else Color(0.03, 0.03, 0.05, 0.55), true, -1.0, true)
	draw_arc(center, radius - 5.0, 0, TAU, 48, Color(UiStyle.GOLD, 0.25 if ready else 0.1), 1.2, true)
	draw_arc(center, radius, 0, TAU, 48, Color(UiStyle.GOLD, 0.95) if ready else Color(UiStyle.GOLD_DIM, 0.6), 2.5, true)


func _draw_skill(center: Vector2, radius: float, index: int, held: bool) -> void:
	var skill := _player.class_data.skills[index]
	var unlocked := _player.skill_unlocked(index)
	var left := _player.cooldowns[index]
	var ready := unlocked and left <= 0.0 and _player.can_afford(index)
	_disc(center, radius, ready, held)
	draw_texture_rect(skill.icon, Rect2(center, Vector2.ZERO).grow(radius * 0.62), false, Color(1, 0.9, 0.7) if ready else Color(0.5, 0.5, 0.55, 0.8 if unlocked else 0.25))
	if _hud.skill_flash(index) > 0.0:
		draw_circle(center, radius, Color(1.0, 0.95, 0.75, _hud.skill_flash(index) * 0.45), true, -1.0, true)
	if unlocked and left <= 0.0 and not ready:
		_hud.text_on(self, UiStyle.BODY_FONT, center + Vector2(0, 6), _hud.lacking(index), 15, UiStyle.BAD)
	if not unlocked:
		draw_texture_rect(LOCK, Rect2(center - Vector2(12, 18), Vector2(24, 24)), false, UiStyle.TEXT_DIM)
		_hud.text_on(self, UiStyle.BODY_FONT, center + Vector2(0, 24), "Lv.%d" % skill.unlock_level, 16, UiStyle.TEXT)
	elif left > 0.0:
		var ratio := left / _player.skill_cooldown(index)
		var pie := PackedVector2Array([center])
		for i in 33:
			pie.append(center + Vector2.UP.rotated(-TAU * ratio * i / 32.0) * radius)
		if ratio > 0.01:
			draw_colored_polygon(pie, Color(0, 0, 0, 0.6))
		_hud.text_on(self, UiStyle.HEAD_FONT, center + Vector2(0, 10), "%.1f" % left if left < 3.0 else str(ceili(left)), 27, UiStyle.TEXT)
	for rank: int in _player.skill_ranks.get(skill.id, 0):
		draw_circle(center + Vector2.UP.rotated(-0.35 + rank * 0.35) * radius, 4.5, UiStyle.GOLD)


func _draw_stick() -> void:
	var center := Vector2(_insets.x + 170, size.y - _insets.w - 165)
	var knob := center
	var alpha := 0.35
	for finger: Dictionary in _fingers.values():
		if finger.id == &"stick":
			center = finger.start
			knob = finger.now
			alpha = 0.8
	draw_circle(center, STICK_RADIUS, Color(0.03, 0.03, 0.05, alpha * 0.45), true, -1.0, true)
	draw_arc(center, STICK_RADIUS, 0, TAU, 48, Color(UiStyle.GOLD, alpha * 0.7), 2.0, true)
	draw_circle(knob, 34, Color(UiStyle.GOLD, alpha * 0.6), true, -1.0, true)


## 직접 조준 중이면 발밑에서 뻗는 선을, 자동 조준이면 대상 발밑의 고리를 그린다.
func _draw_aim() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _player.input == null:
		return
	var here := Ground.feet(_player)
	if _pull:
		var from := camera.unproject_position(here)
		var to := camera.unproject_position(Ground.lifted(_player.input.aim_point * Vector3(1, 0, 1)))
		draw_line(from, to, Color(UiStyle.GOLD, 0.55), 5.0, true)
		draw_circle(to, 13.0, Color(1.0, 0.9, 0.6, 0.8), false, 4.0, true)
	elif is_instance_valid(_player.input.target):
		var foe := _player.input.target
		var feet := Ground.feet(foe)
		var ring := PackedVector2Array()
		for i in 25:
			ring.append(camera.unproject_position(feet + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * (foe.body_radius + 0.35)))
		draw_polyline(ring, Color(1.0, 0.75, 0.35, 0.75), 3.0, true)
