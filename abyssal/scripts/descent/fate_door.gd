class_name FateDoor
extends Node3D
## 서 있는 카드 모양의 문. 앞에 잠깐 머물면 그리로 간다. 물러서면 마음을 바꾼 것이다.

const REACH := 1.35
const HOLD := 0.7
const BOX := Vector2(1.9, 2.8)
const SHADER := preload("res://shaders/fate_door.gdshader")
const VEIL := Color(0.55, 0.53, 0.62)
const ELITE_COLOR := Color(1.0, 0.36, 0.3)

signal entered()

var id: StringName
var elite := false
## 무엇이 걸렸는지 보이지 않는 문 (Night)
var veiled := false
## 걸린 내기. 없으면 빈 이름 (Wager)
var dare: StringName = &""
## 둘이 내려가는가. 내기의 셈이 다르다.
var pair := false
## 다음 걸음. 얻을 양이 여기서 나온다.
var step := 1
## 고르기까지 얼마나 머물렀는가. HOLD면 다 찼다.
var held := 0.0
var locked := false

var _paint := ShaderMaterial.new()
var _ring := ShaderMaterial.new()
var _icon := Sprite3D.new()
var _card := Node3D.new()
var _clock := randf() * TAU
## 한 번 물러났다 온 이들. 문이 솟은 자리에 서 있던 것을 고른 것으로 치지 않는다.
var _stepped := {}
## 둘이 내려갈 때 누가 이 문 앞에 섰는지 보여 주는 표식: [나, 동료]
var _marks: Array[Sprite3D] = []
var _age := 0.0
var _light := OmniLight3D.new()


static func create(which: StringName, next: int, guarded := false, hidden := false, bet := &"") -> FateDoor:
	var node := FateDoor.new()
	node.id = which
	node.step = next
	node.elite = guarded
	node.veiled = hidden
	node.dare = bet
	return node


func tone() -> Color:
	return VEIL if veiled else Doors.TABLE[id].color


func title() -> String:
	return ("정예  ·  " if elite else "내기  ·  " if dare else "") + ("가려진 문" if veiled else String(Doors.TABLE[id].name))


func note() -> String:
	return "무엇이 걸렸는지 보이지 않는다" if veiled else Doors.note(id, step, 2 if elite or dare else 1) + (",  어기면 없다" if dare else "")


## 내기의 조건 한 줄.
func rule() -> String:
	var plan := DescentPlan.plan_step(step, Run.run_seed, false, false, pair)
	Night.bend(plan, Run.run_seed)
	return "%s:  %s" % [Wager.TABLE[dare].name, Wager.rule(dare, plan, pair)]


func _ready() -> void:
	add_to_group(&"doors")
	set_meta(&"map_color", tone())
	# 카메라를 마주 본다.
	_card.rotation.y = PI * 0.25
	add_child(_card)
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BOX.x * 0.94, BOX.y * 0.96, 0.12)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.075, 0.11)
	dark.roughness = 0.6
	box.material = dark
	slab.mesh = box
	slab.position = Vector3(0, BOX.y * 0.5 + 0.12, -0.07)
	_card.add_child(slab)
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = BOX
	face.mesh = quad
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"tone", tone())
	_paint.set_shader_parameter(&"guard", 1.0 if elite else 0.0)
	_paint.set_shader_parameter(&"bet", 1.0 if dare else 0.0)
	_paint.set_shader_parameter(&"box", BOX)
	face.material_override = _paint
	face.position = Vector3(0, BOX.y * 0.5 + 0.12, 0)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_card.add_child(face)
	_icon.texture = preload("res://assets/icons/padlock.svg") if veiled else Doors.TABLE[id].icon
	_icon.pixel_size = 0.92 / _icon.texture.get_width()
	_icon.modulate = tone().lightened(0.45)
	_icon.shaded = false
	_icon.position = Vector3(0, BOX.y * 0.5 + 0.12, 0.06)
	_card.add_child(_icon)
	var up := 0.4 if dare else 0.0
	_write(title(), 46, BOX.y + 0.82 + up, ELITE_COLOR.lightened(0.25) if elite else Wager.COLOR if dare else tone().lightened(0.35))
	_write(note(), 34, BOX.y + 0.42 + up, UiStyle.TEXT)
	if dare:
		_write(rule(), 32, BOX.y + 0.42, Wager.COLOR)
		# 카드 아래쪽에 무슨 내기인지 그림으로도 붙인다.
		var badge := Sprite3D.new()
		badge.texture = Wager.TABLE[dare].icon
		badge.pixel_size = 0.5 / badge.texture.get_width()
		badge.modulate = Wager.COLOR
		badge.shaded = false
		badge.position = Vector3(0, 0.48, 0.07)
		_card.add_child(badge)
	var plate := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * REACH * 2.0
	plate.mesh = plane
	plate.position.y = 0.06
	_ring.shader = Vfx.GROUND
	_ring.set_shader_parameter(&"shape", Vfx.GroundShape.RING)
	_ring.set_shader_parameter(&"arc", 0.8)
	_ring.set_shader_parameter(&"color", Color(tone(), 0.75))
	plate.material_override = _ring
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	_light.light_color = tone()
	_light.light_energy = 1.5
	_light.omni_range = 4.0
	_light.position = Vector3(0.7, 1.4, 0.7)
	add_child(_light)
	# 바닥에서 솟는다.
	_card.position.y = -BOX.y - 0.6
	var rise := create_tween()
	rise.tween_property(_card, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Vfx.dust(global_position, 10)


func _write(text: String, points: int, height: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = UiStyle.HEAD_FONT if points > 40 else UiStyle.BODY_FONT
	label.font_size = roundi(points * (1.25 if Controls.touch else 1.0))
	label.pixel_size = 0.0066
	label.outline_size = 12
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = height
	# 긴 글은 옆 문을 덮지 않게 두 줄로 나눈다.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = 500.0 if dare else 430.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if points > 40 else VERTICAL_ALIGNMENT_CENTER
	label.render_priority = 3
	label.outline_render_priority = 2
	add_child(label)


func _process(delta: float) -> void:
	_clock += delta
	_icon.position.y = BOX.y * 0.5 + 0.12 + sin(_clock * 1.7) * 0.05
	_paint.set_shader_parameter(&"power", 0.75 + 0.2 * sin(_clock * 2.1) + held / HOLD * 1.2)
	_ring.set_shader_parameter(&"progress", held / HOLD)


func near(who: Node3D) -> bool:
	var gap := who.global_position - global_position
	return Vector2(gap.x, gap.z).length() < REACH


## 이 문을 고르려고 서 있는가.
func stands(who: Combatant) -> bool:
	if _age < 0.6 or not is_instance_valid(who) or who.is_dead:
		return false
	if not near(who):
		_stepped[who] = true
		return false
	return _stepped.has(who)


## 누가 여기 서 있는지 문 위에 얼굴 대신 직업의 표식을 띄운다.
func show_votes(mine: bool, friends: bool) -> void:
	if _marks.is_empty():
		for who: Array in [[Profile.class_id, UiStyle.GOLD_BRIGHT], [StringName(Coop.friend.class), Coop.friend_color()]]:
			var mark := Sprite3D.new()
			mark.texture = Database.player_class(who[0]).skills[0].icon
			mark.pixel_size = 0.5 / mark.texture.get_width()
			mark.modulate = who[1].lightened(0.3)
			mark.shaded = false
			mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			mark.no_depth_test = true
			mark.render_priority = 4
			mark.position = Vector3(0, BOX.y + (1.85 if Controls.touch else 1.6), 0) + Vector3(1, 0, -1).normalized() * (0.4 * (_marks.size() * 2 - 1))
			add_child(mark)
			_marks.append(mark)
	_marks[0].visible = mine
	_marks[1].visible = friends


func clear_votes() -> void:
	for mark in _marks:
		mark.queue_free()
	_marks.clear()


func _physics_process(delta: float) -> void:
	_age += delta
	# 둘이 내려갈 때는 무대가 두 사람의 뜻을 모아 정한다.
	if locked or _age < 0.6 or Coop.is_on():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player == null or player.is_dead or Router.busy:
		return
	held = clampf(held + (delta if stands(player) else -delta * 2.0), 0.0, HOLD)
	if held >= HOLD:
		locked = true
		entered.emit()


## 고른 문은 빛나고, 고르지 않은 문은 가라앉는다.
func resolve(taken: bool) -> void:
	locked = true
	held = HOLD if taken else 0.0
	if taken:
		Vfx.explosion(global_position + Vector3.UP, 1.8, tone())
		return
	create_tween().tween_property(_card, "position:y", -BOX.y - 0.6, 0.4).set_ease(Tween.EASE_IN)
	for child in get_children():
		if child is Label3D:
			child.hide()
