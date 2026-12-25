class_name PlayerLook
extends RefCounted
## 플레이어 겉모습: 직업 고유 장식 + 입은 장비 + 고른 외형을 한 모델에 입힌다.
## 게임, 직업 선택, 캐릭터 창, 분신이 모두 이것을 쓴다.

const HATS: Array[String] = ["Mage_Hat", "Knight_Helmet", "Barbarian_Hat"]
## 부위 장비가 몸의 어디를 바꾸는가. 모양은 SetProps가 세트별로 만든다.
const SLOT_PARTS := {"armor": ["chest", "hips", "shoulder"], "gloves": ["arm"], "boots": ["leg"], "helmet": ["head"]}
## 지역마다 전용으로 만든 투구: [조각, 크기]. 없는 세트는 SetProps의 관을 쓴다.
const CROWNS := {
	"frost": ["gen_ice_crown", 0.72], "sunken": ["gen_coral_crown", 0.72], "void": ["gen_void_crown", 0.72],
	"ash": ["gen_ember_crown", 0.72], "grove": ["gen_antlers", 0.62], "origin": ["gen_star_crown", 0.46], "ink": ["gen_ink_hat", 0.8],
}
## 옷자락이 넓은 직업은 허리 갑옷도 그만큼 벌어진다.
const HIP_SPREAD := {&"mage": 1.16, &"cleric": 1.16, &"warlock": 1.16, &"abyssal": 1.12, &"rogue": 1.08, &"ranger": 1.08, &"chainer": 1.08}
## 투구가 얹히는 높이. 모델마다 머리 모양이 다르다.
const HEAD_TOP := {&"knight": 0.66, &"mage": 0.66, &"rogue": 0.74, &"ranger": 0.66, &"cleric": 0.66, &"berserker": 0.7, &"abyssal": 0.72, &"shade": 0.72, &"warlock": 0.7, &"chainer": 0.68}

var visual: CharacterVisual
var data: ClassData
var shown_parts: Array[String] = []

var _worn: Array[Node3D] = []
var _parts: Dictionary[String, bool] = {}
var _outfit: Texture2D


func _init(target: CharacterVisual, class_info: ClassData) -> void:
	visual = target
	data = class_info
	_outfit = data.texture
	for hat in HATS:
		var node := visual.root.find_child(hat, true, false) as Node3D
		if node:
			_parts[hat] = node.visible


## 장비와 외형을 처음부터 다시 입힌다. equipped는 슬롯 -> 장비, looks는 슬롯 -> 외형 id.
func refresh(equipped: Dictionary, looks: Dictionary) -> void:
	for node in _worn:
		node.queue_free()
	_worn.clear()
	shown_parts.clear()
	visual.clear_sketch()
	visual.tint_part("Knight_Helmet", Color(0.68, 0.7, 0.75))
	for part in data.hidden_nodes:
		visual.set_part_visible(part, false)
	var picks := {}
	for slot: String in CosmeticData.SLOTS:
		var pick: CosmeticData = Database.table("cosmetics").get(StringName(looks.get(slot, "")))
		if pick and (not pick.class_id or pick.class_id == data.id):
			picks[slot] = pick
	_dye(picks.get("outfit"))
	var weapon: ItemData = null
	var pieces := {}
	var tiers := {}
	for slot: String in equipped:
		var item := ItemFactory.data(equipped[slot])
		if slot == "weapon":
			weapon = item
		for part in item.show_nodes:
			visual.set_part_visible(part, true)
			shown_parts.append(part)
		tiers[slot] = int(equipped[slot].get("rarity", 0))
		for part: String in SLOT_PARTS.get(item.slot, []):
			pieces[part] = [SetProps.piece(String(item.look), part, tiers[slot]), 1.0 + 0.02 * tiers[slot], String(item.look)]
			if part == "head" and CROWNS.has(String(item.look)):
				pieces[part][0] = CROWNS[String(item.look)][0]
				pieces[part][1] *= CROWNS[String(item.look)][1]
	_accent(pieces.has("shoulder"))
	_gear(pieces, picks.has("head"))
	if picks.has("head"):
		_head(picks.head)
	if picks.has("back"):
		_back(picks.back)
	else:
		_signature()
	_trinkets(equipped, tiers)
	var complete := SetData.complete(equipped)
	if complete and not picks.has("aura"):
		_resonance(String(complete))
	var best: int = tiers.values().max() if tiers else 0
	if picks.has("aura"):
		_aura(picks.aura)
	elif best >= 4:
		_motes(ItemFactory.RARITY_COLORS[best], tiers.values().filter(func(t: int) -> bool: return t >= 4).size())
	visual.hold_weapon(weapon)
	if picks.has("weapon"):
		visual.enchant(weapon, picks.weapon.base, picks.weapon.glow)
	elif weapon and tiers.get("weapon", 0) >= 2:
		# 고른 무기 외형이 없으면 등급이 높을수록 날이 빛난다.
		var tier: int = tiers.weapon
		visual.enchant(weapon, weapon.tint.lerp(ItemFactory.RARITY_COLORS[tier], 0.1 + 0.04 * (tier - 2)), weapon.glow + [0.06, 0.12, 0.2, 0.3][tier - 2])
	if weapon:
		_weapon_life(weapon, tiers.weapon, int(equipped.weapon.get("upgrade", 0)))
	if picks.has("outfit") and picks.outfit.sketch:
		visual.make_sketch(picks.outfit.base, false, 0.0)
	visual.refresh_overlay()


## 뒷모습만 봐도 직업을 알 수 있게 하는 등 장식. 등 외형을 고르면 자리를 내준다.
func _signature() -> void:
	match data.id:
		&"knight":
			# 긴 망토를 두른 갑옷이면 짧은 망토는 접는다. 겹치면 옆으로 비어져 나온다.
			if "Knight_Cape" not in shown_parts:
				_wear("chest", "mantle", Vector3.ZERO, Color(0.16, 0.3, 0.62), WearProps.GOLD, 0.2)
		&"mage": _wear("chest", "tome", Vector3.ZERO, Color(0.24, 0.16, 0.5), Color(0.6, 0.55, 1.0), 1.4)
		&"rogue": _wear("chest", "sheaths", Vector3.ZERO, Color(0.2, 0.16, 0.26), Color(0.86, 0.34, 1.0), 0.9)
		&"ranger": _wear("chest", "quiver", Vector3.ZERO, WearProps.LEATHER, Color(0.5, 0.85, 0.4), 0.1)
		&"cleric": _wear("chest", "sunburst", Vector3.ZERO, WearProps.GOLD, Color(1.0, 0.86, 0.45), 1.1)
		&"berserker": _wear("chest", "fangs", Vector3.ZERO, WearProps.BONE, Color(0.7, 0.16, 0.12), 0.2, 1.1)
		&"abyssal": _wear("chest", "tentacles", Vector3.ZERO, Color(0.08, 0.3, 0.36), Color(0.25, 0.95, 0.85), 1.2)
		&"shade": _wear("chest", "eclipse_ring", Vector3.ZERO, Color(0.12, 0.08, 0.2), Color(0.66, 0.34, 1.0), 1.7)
		&"warlock": _wear("chest", "soul_jars", Vector3.ZERO, Color(0.3, 0.22, 0.2), Color(0.62, 1.0, 0.3), 1.8)
		&"chainer": _wear("chest", "anchor", Vector3.ZERO, Color(0.36, 0.36, 0.42), Color(0.95, 0.55, 0.22), 0.4)


## 목걸이와 유물도 몸에 보인다.
func _trinkets(equipped: Dictionary, tiers: Dictionary) -> void:
	if equipped.has("necklace"):
		_wear("chest", "amulet", Vector3.ZERO, WearProps.GOLD, ItemFactory.RARITY_COLORS[tiers.necklace], 0.6 + 0.3 * tiers.necklace)
	if equipped.has("relic"):
		var tint := ItemFactory.data(equipped.relic).tint
		_wear("chest", "charm", Vector3.ZERO, WearProps.GOLD, tint if tint != Color.WHITE else ItemFactory.RARITY_COLORS[tiers.relic], 1.3)


## 무기에서 세트의 빛깔이 피어오르고(영웅 이상, 또는 +5), 강화할수록 조각이 날을 돈다.
func _weapon_life(weapon: ItemData, tier: int, upgrade: int) -> void:
	if tier < 3 and upgrade < 5:
		return
	var held := visual.held_item()
	if held == null:
		return
	var box := AABB()
	for node: MeshInstance3D in held.find_children("*", "MeshInstance3D", true, false):
		var way := held.global_transform.affine_inverse() * node.global_transform
		box = way * node.get_aabb() if box.size == Vector3.ZERO else box.merge(way * node.get_aabb())
	var kit := String(weapon.region) if SetProps.TONES.has(String(weapon.region)) else "plate"
	var motes := CPUParticles3D.new()
	motes.mesh = Vfx.sized_soft_mesh()
	motes.amount = 5 + tier + upgrade / 2
	motes.lifetime = 0.9
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = box.size * 0.4
	motes.position = box.get_center()
	motes.gravity = Vector3(0, 0.9, 0)
	motes.initial_velocity_max = 0.25
	motes.scale_amount_min = 0.07
	motes.scale_amount_max = 0.17
	motes.color = Color(SetProps.color(kit), 0.8)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held.add_child(motes)
	if upgrade < 5:
		return
	var ring := WearProps.node("set_%s_orbit_%d" % [kit, 0 if upgrade < 8 else 1 if upgrade < 10 else 2], Color.WHITE, Color.WHITE)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 가장 긴 쪽을 날로 보고, 손에서 먼 쪽 3분의 2 자리에서 돈다.
	var axis := box.size.max_axis_index()
	var long := Vector3.ZERO
	long[axis] = 1.0
	var far := box.get_center() + long * box.size[axis] * 0.2 * signf(box.get_center()[axis] + 0.001)
	ring.transform = Transform3D(Basis(Quaternion(Vector3.UP, long)), far)
	held.add_child(ring)
	ring.create_tween().set_loops().tween_method(func(a: float) -> void: ring.basis = Basis(long, a) * Basis(Quaternion(Vector3.UP, long)), 0.0, TAU, 3.0)


## 네 부위를 갖추면 발밑에 세트의 문양이 천천히 돈다.
func _resonance(kit: String) -> void:
	var mark := WearProps.node("set_%s_sigil_0" % kit, Color.WHITE, Color.WHITE)
	mark.position.y = 0.05
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(mark)
	_worn.append(mark)
	mark.create_tween().set_loops().tween_property(mark, "rotation:y", TAU, 14.0).as_relative()


## 전설 이상을 입으면 등급 색 빛이 오른다. 많이 갖출수록 짙다.
func _motes(color: Color, count: int) -> void:
	var motes := CPUParticles3D.new()
	motes.mesh = Vfx.sized_soft_mesh()
	motes.amount = 3 + count * 2
	motes.lifetime = 1.5
	motes.preprocess = 1.5
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.45
	motes.position.y = 0.5
	motes.direction = Vector3.UP
	motes.gravity = Vector3(0, 0.6, 0)
	motes.initial_velocity_max = 0.5
	motes.scale_amount_min = 0.08
	motes.scale_amount_max = 0.18
	motes.color = Color(color, 0.85)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(motes)
	_worn.append(motes)


func _dye(pick: CosmeticData) -> void:
	var wanted := pick.texture if pick and pick.texture else data.texture
	if wanted != _outfit:
		_outfit = wanted
		visual.apply_texture(wanted)


func _wear(bone: String, piece: String, offset := Vector3.ZERO, base := Color.WHITE, trim := Color.WHITE, glow := 0.0, scale := 1.0) -> Node3D:
	var node := WearProps.node(piece, base, trim, glow, scale)
	node.position = offset
	_worn.append(visual.attach_node(bone, node))
	return node


## 옷이나 장비와 상관없이 직업을 알아보게 하는 장식.
func _accent(armored: bool) -> void:
	match data.id:
		&"knight":
			if not armored:
				_pair("shoulder", "pauldron", Color(0.7, 0.74, 0.8), WearProps.GOLD, 0.15, 1.08)
		&"mage":
			_wear("chest", "elements", Vector3(0, 0.1, 0))
		&"rogue":
			_wear("chest", "scarf", Vector3(0, 0.02, 0), Color(0.72, 0.12, 0.16), Color(0.72, 0.12, 0.16))
		&"ranger":
			if not armored:
				_pair("shoulder", "leaves", Color(0.2, 0.42, 0.16), Color(0.42, 0.6, 0.2), 0.0, 1.0)
		&"cleric":
			_wear("chest", "stole", Vector3(0, -0.05, 0), Color(0.92, 0.88, 0.78), WearProps.GOLD, 0.5)
		&"berserker":
			_shoulder(1.0, "fur", Color(0.36, 0.24, 0.17), Color.WHITE, 0.0, 1.05)
			if not armored:
				_shoulder(-1.0, "fur", Color(0.36, 0.24, 0.17), Color.WHITE, 0.0, 1.0)
			_shoulder(1.0, "skull", WearProps.BONE, Color(0.9, 0.2, 0.12), 0.8, 0.85, 0.06)

		&"abyssal":
			_wear("chest", "lantern", Vector3.ZERO, Color(0.1, 0.3, 0.36), Color(0.45, 1.0, 0.88), 1.8)
		&"shade":
			_wear("head", "shade_eyes", Vector3.ZERO, Color(1.0, 0.3, 0.6), Color(1.0, 0.3, 0.6), 2.6)
		&"warlock":
			_wear("head", "skull_fire", Vector3.ZERO, Color(0.62, 1.0, 0.3), Color(0.62, 1.0, 0.3), 2.4)
		&"chainer":
			_wear("chest", "hip_chain", Vector3.ZERO, Color(0.6, 0.62, 0.7), Color(0.95, 0.55, 0.22), 0.1)


func _pair(bone: String, piece: String, base: Color, trim: Color, glow: float, scale: float) -> void:
	if bone == "shoulder":
		_shoulder(1.0, piece, base, trim, glow, scale)
		_shoulder(-1.0, piece, base, trim, glow, scale)
		return
	for side in [".l", ".r"]:
		_wear(bone + side, piece, Vector3.ZERO, base, trim, glow, scale)


## 팔뼈는 아래를 향하므로 어깨 장식은 가슴에 붙여 바깥 위쪽으로 기울인다. side 1이 왼쪽.
func _shoulder(side: float, piece: String, base: Color, trim: Color, glow: float, scale: float, lift := 0.0) -> void:
	var tilt := Basis(Vector3.BACK, -side * 0.75)
	var node := _wear("chest", piece, Vector3(side * 0.33, 0.29, -0.02) + tilt * Vector3(0, lift, 0), base, trim, glow, scale)
	node.basis = tilt * node.basis


func _gear(pieces: Dictionary, crowned: bool) -> void:
	const BONES := {"shoulder": "shoulder", "arm": "lowerarm", "leg": "lowerleg"}
	for part: String in BONES:
		if pieces.has(part):
			_pair(BONES[part], pieces[part][0], Color.WHITE, Color.WHITE, 0.0, pieces[part][1])
	if pieces.has("chest"):
		_wear("chest", pieces.chest[0])
		var skirt := _wear("hips", pieces.hips[0])
		var spread: float = HIP_SPREAD.get(data.id, 1.0)
		skirt.scale = Vector3(spread, 1.0, spread)
	if pieces.has("head") and not crowned:
		# 얼굴을 가리지 않게 저마다의 머리 모양 위에 얹는다. 기사는 투구 위, 마법사는 챙 위.
		var lift: float = {&"knight": 0.86, &"mage": 0.6, &"berserker": 0.86, &"shade": 0.86}.get(data.id, HEAD_TOP[data.id])
		if pieces.head[2] == "ink":
			# 갓은 이마 위에 얹힌다.
			lift += 0.07
		_wear("head", pieces.head[0], Vector3(0, lift, 0), Color.WHITE, Color.WHITE, 0.0, pieces.head[1] * {&"mage": 1.06, &"knight": 1.1, &"berserker": 1.08, &"shade": 1.1}.get(data.id, 1.0))
		if data.id == &"knight":
			visual.set_part_visible("Knight_Helmet", true)
			shown_parts.append("Knight_Helmet")
			# 원래 투구는 거의 흰색이라 빛을 받으면 하얗게 날아간다. 세트의 바탕색으로 칠한다.
			visual.tint_part("Knight_Helmet", (SetProps.TONES[pieces.head[2]][0] as Color).lerp(Color(0.6, 0.62, 0.68), 0.3))
			var hue := SetProps.color(pieces.head[2])
			_wear("head", "plume", Vector3(0, 1.0, 0.0), hue.darkened(0.25), hue, 0.3, 1.15)
	for hat in _parts:
		if _parts[hat] or shown_parts.has(hat):
			visual.set_part_visible(hat, not crowned)
	# 성직자의 관처럼 머리에 고정된 장식도 다른 머리 외형에 자리를 내준다.
	if visual.fixtures.has("head"):
		visual.fixtures.head.visible = not crowned


func _head(pick: CosmeticData) -> void:
	if pick.piece:
		_wear("head", pick.piece, Vector3(0, HEAD_TOP[data.id], 0) + pick.offset, pick.base, pick.trim, pick.glow, pick.scale)


func _back(pick: CosmeticData) -> void:
	if pick.piece == "cape":
		for part: String in ["Knight_Cape", "Mage_Cape", "Rogue_Cape", "Barbarian_Cape"]:
			visual.set_part_visible(part, true)
			shown_parts.append(part)
	elif pick.piece:
		_wear("chest", pick.piece, pick.offset, pick.base, pick.trim, pick.glow, pick.scale)


func _aura(pick: CosmeticData) -> void:
	var holder := Node3D.new()
	var light := OmniLight3D.new()
	light.light_color = pick.base
	light.light_energy = 0.9
	light.omni_range = 2.6
	light.position.y = 0.7
	holder.add_child(light)
	var motes := CPUParticles3D.new()
	motes.mesh = Vfx.sized_soft_mesh()
	motes.amount = 14
	motes.lifetime = 1.6
	motes.preprocess = 1.6
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.5
	motes.position.y = 0.4
	motes.direction = Vector3.UP
	motes.spread = 18.0
	motes.gravity = Vector3(0, pick.glow, 0)
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.7
	motes.scale_amount_min = 0.12
	motes.scale_amount_max = 0.3
	motes.color = Color(pick.base, 0.9)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(motes)
	visual.add_child(holder)
	_worn.append(holder)
