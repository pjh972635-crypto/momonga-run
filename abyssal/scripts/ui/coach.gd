class_name Coach
extends Control
## 새로 시작한 모험가의 첫걸음 안내. 읽고 넘기는 글이 아니라 직접 해 보면 다음으로 넘어간다.
## 시작 방을 그냥 나서면 남은 조작 안내는 건너뛴다. 길을 막지 않는다.

const BOX := Vector2(560, 92)
const DONE_TIME := 0.7
const TIP_TIME := 9.0

signal finished()
## 새 안내가 떴다.
signal stepped(id: StringName)

var _stage: DungeonStage
var _player: Player
## {id, title, note, need}
var _steps: Array[Dictionary] = []
var _index := 0
var _amount := 0.0
var _done := 0.0
var _fade := 0.0
## 조작 안내가 끝난 뒤 상황에 맞춰 한 번씩 뜨는 귀띔.
var _tips: Array[Dictionary] = []
var _tip_left := 0.0
var _last := Vector3.ZERO
var _home := -1


static func start(stage: DungeonStage) -> Coach:
	var coach := Coach.new()
	coach._stage = stage
	coach._player = stage.player
	stage.ui.hud.add_child(coach)
	return coach


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_last = _player.global_position
	_home = _stage.chunk
	var data := _player.class_data
	var touch := Controls.touch
	_add(&"move", "움직이기", "왼쪽 화면을 끌어 보자" if touch else "%s %s %s %s 로 걸어 보자" % [Controls.key_text(&"move_up"), Controls.key_text(&"move_left"), Controls.key_text(&"move_down"), Controls.key_text(&"move_right")], 5.0)
	_add(&"attack", "공격", "빛나는 큰 단추를 누르자. 누르고 있으면 이어서 때린다" if touch else "좌클릭. 누르고 있으면 이어서 때린다", 3.0)
	_add(&"dodge", "회피", "%s 구르는 동안에는 맞지 않는다" % ("빛나는 단추를 누르자." if touch else Controls.key_text(&"dodge") + ","), 1.0)
	if _player.skill_unlocked(0):
		_add(&"skill_1", data.skills[0].display_name, "%s 기술은 잠시 뒤 다시 쓸 수 있다" % ("빛나는 단추를 누르자." if touch else Controls.key_text(&"skill_1") + ","), 1.0)
	if data.guards:
		_add(&"secondary", "방어", "%s 맞기 직전에 막으면 완벽 방어가 된다" % ("빛나는 단추를 누르고 있자." if touch else "우클릭을 누르고 있자."), 0.5)
	_add(&"leave", "길을 나서자", "문을 지나 다음 방으로. 지도는 %s" % ("오른쪽 위를 누르면 펼쳐진다" if touch else Controls.key_text(&"map")), 1.0)
	_player.swung.connect(func(_attack: AttackData, _last_one: bool) -> void: _gain(&"attack", 1.0))
	_player.dodged.connect(func(_from: Vector3) -> void: _gain(&"dodge", 1.0))
	Events.room_locked.connect(func(_room: DungeonLayout.Room) -> void:
		_skip_to_fight()
		_tip("붉은 바닥을 조심하자", "곧 공격이 닿을 자리다. 다 차오르기 전에 벗어나거나 굴러 피한다"))
	Events.room_cleared.connect(func(_room: DungeonLayout.Room) -> void:
		_tips.clear()
		_tip_left = 0.0
		if not Run.loot.is_empty():
			_gear_tip())
	Run.loot_gained.connect(_on_loot)
	Events.player_died.connect(_finish)


func _add(id: StringName, title: String, note: String, need: float) -> void:
	_steps.append({"id": id, "title": title, "note": note, "need": need})


## 지금 눌러 보라고 하는 조작. 터치 조작판이 그 단추를 밝힌다.
func wanted() -> StringName:
	return _steps[_index].id if _index < _steps.size() and _done <= 0.0 and _shows() else &""


func current_title() -> String:
	if _index < _steps.size():
		return _steps[_index].title
	return _tips[0].title if _tips else ""


func _shows() -> bool:
	return not get_tree().paused and not _player.is_dead and _stage.ui.hud.banner_left() <= 0.0


func _gain(id: StringName, amount: float) -> void:
	if _index >= _steps.size() or _done > 0.0 or _steps[_index].id != id:
		return
	_amount += amount
	if _amount >= _steps[_index].need:
		_done = DONE_TIME
		Sfx.play(&"pickup", -8.0)


func _skip_to_fight() -> void:
	_index = _steps.size()
	_done = 0.0


func _on_loot(_item: Dictionary) -> void:
	if not _stage.in_combat:
		_gear_tip()


func _gear_tip() -> void:
	if get_meta(&"gear", false):
		return
	set_meta(&"gear", true)
	_skip_to_fight()
	_tip("새 장비를 얻었다", "%s 모험가 창을 열어 견주고 갈아입자" % ("가방 단추를 눌러" if Controls.touch else Controls.key_text(&"inventory") + " 로"))


func _tip(title: String, note: String) -> void:
	_tips.append({"title": title, "note": note})
	if _tips.size() == 1:
		_tip_left = TIP_TIME


func _finish() -> void:
	if is_queued_for_deletion():
		return
	Profile.coached = true
	Profile.save()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	var moved := (_player.global_position - _last) * Vector3(1, 0, 1)
	_last = _player.global_position
	_gain(&"move", moved.length())
	if _player.cooldowns and _player.cooldowns[0] > 0.0:
		_gain(&"skill_1", 1.0)
	if _player.state == Player.State.GUARD:
		_gain(&"secondary", delta)
	if _stage.chunk != _home and _index < _steps.size():
		_skip_to_fight()
	if _done > 0.0:
		_done -= delta
		if _done <= 0.0:
			_index += 1
			_amount = 0.0
			if _index < _steps.size():
				stepped.emit(_steps[_index].id)
	if _tips and _shows():
		_tip_left -= delta
		if _tip_left <= 0.0:
			_tips.pop_front()
			_tip_left = TIP_TIME
			if _tips.is_empty() and get_meta(&"gear", false):
				_finish()
				return
	var busy := _index < _steps.size() or not _tips.is_empty()
	_fade = move_toward(_fade, 1.0 if busy and _shows() else 0.0, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	if _fade <= 0.0:
		return
	var entry := _steps[_index] if _index < _steps.size() else _tips[0] if _tips else {}
	if entry.is_empty():
		return
	var hud := _stage.ui.hud
	var note_width := UiStyle.BODY_FONT.get_string_size(entry.note, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var box := Vector2(maxf(BOX.x, note_width + 70), BOX.y)
	var origin := Vector2((size.x - box.x) * 0.5, size.y * (0.17 if Controls.touch else 0.11) - 12.0 * (1.0 - _fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(origin, box), Color(0.03, 0.026, 0.045, 0.82 * _fade))
	draw_rect(Rect2(origin, box), Color(UiStyle.GOLD_DIM, _fade), false, 1.5)
	var tone := UiStyle.GOOD if _done > 0.0 else UiStyle.GOLD
	var middle := origin.x + box.x * 0.5
	hud.text_on(self, UiStyle.HEAD_FONT, Vector2(middle, origin.y + 36), entry.title, 27, Color(tone, _fade))
	hud.text_on(self, UiStyle.BODY_FONT, Vector2(middle, origin.y + 67), entry.note, 21, Color(UiStyle.TEXT, _fade))
	if _index >= _steps.size():
		return
	# 지금 할 일이 얼마나 찼는지와, 몇 번째 안내인지.
	var ratio := 1.0 if _done > 0.0 else clampf(_amount / _steps[_index].need, 0.0, 1.0)
	draw_rect(Rect2(origin + Vector2(0, box.y - 4), Vector2(box.x * ratio, 4)), Color(tone, _fade))
	for i in _steps.size():
		OrnateBox._diamond(get_canvas_item(), Vector2(middle + (i - (_steps.size() - 1) * 0.5) * 20.0, origin.y + box.y + 14), 5.0, Color(UiStyle.GOLD if i < _index or (i == _index and _done > 0.0) else UiStyle.GOLD_DIM, _fade * (1.0 if i <= _index else 0.45)))
