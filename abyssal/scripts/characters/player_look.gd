class_name PlayerLook
extends RefCounted
## 플레이어 겉모습: 직업 고유 장식 + 입은 장비 + 고른 외형을 한 모델에 입힌다.
## 게임, 직업 선택, 캐릭터 창, 분신이 모두 이것을 쓴다.

const HATS: Array[String] = ["Mage_Hat", "Knight_Helmet", "Barbarian_Hat"]
## 장비 look -> {부위: [조각, 바탕색, 테두리색, 빛, 크기]}
const GEAR := {
	&"mail": {"shoulder": ["pauldron", WearProps.STEEL, WearProps.LEATHER, 0.0, 1.0]},
	&"plate": {"shoulder": ["pauldron_heavy", WearProps.STEEL, WearProps.GOLD, 0.0, 1.0]},
	&"frost_armor": {"shoulder": ["gen_ice_shoulder", Color.WHITE, Color.WHITE, 0.0, 0.95]},
	&"sunken_armor": {"shoulder": ["gen_coral_shoulder", Color.WHITE, Color.WHITE, 0.0, 0.95]},
	&"void_armor": {"shoulder": ["gen_void_shoulder", Color.WHITE, Color.WHITE, 0.0, 0.95]},
	&"ash_armor": {"shoulder": ["gen_ember_shoulder", Color.WHITE, Color.WHITE, 0.0, 1.0]},
	&"grove_armor": {"shoulder": ["gen_wood_shoulder", Color.WHITE, Color.WHITE, 0.0, 0.9]},
	&"origin_armor": {"shoulder": ["gen_star_shoulder", Color.WHITE, Color.WHITE, 0.0, 1.0]},
	&"ash_helm": {"head": ["gen_ember_crown", Color.WHITE, Color.WHITE, 0.0, 0.72]},
	&"grove_helm": {"head": ["gen_antlers", Color.WHITE, Color.WHITE, 0.0, 0.62]},
	&"origin_helm": {"head": ["gen_star_crown", Color.WHITE, Color.WHITE, 0.0, 0.46]},
	&"ash_gloves": {"arm": ["bracer", Color(0.42, 0.26, 0.2), Color(1.0, 0.5, 0.16), 1.6, 1.05]},
	&"grove_gloves": {"arm": ["bracer", Color(0.3, 0.24, 0.17), Color(0.62, 0.95, 0.3), 1.0, 1.05]},
	&"ash_boots": {"leg": ["greave", Color(0.5, 0.34, 0.22), Color(1.0, 0.5, 0.16), 1.4, 1.05]},
	&"origin_boots": {"leg": ["greave", Color(0.2, 0.22, 0.36), Color(1.0, 0.84, 0.5), 1.6, 1.05]},
	&"guard_helm": {"head": ["circlet", WearProps.STEEL, Color(0.8, 0.3, 0.25), 0.2, 1.0]},
	&"knight_helm": {"head": ["circlet", WearProps.GOLD, Color(0.4, 0.65, 1.0), 0.8, 1.0]},
	&"frost_helm": {"head": ["gen_ice_crown", Color.WHITE, Color.WHITE, 0.0, 0.72]},
	&"sunken_helm": {"head": ["gen_coral_crown", Color.WHITE, Color.WHITE, 0.0, 0.72]},
	&"void_helm": {"head": ["gen_void_crown", Color.WHITE, Color.WHITE, 0.0, 0.72]},
	&"gauntlets": {"arm": ["bracer", WearProps.STEEL, WearProps.GOLD, 0.0, 1.0]},
	&"duelist_gloves": {"arm": ["bracer", WearProps.LEATHER, WearProps.STEEL, 0.0, 0.92]},
	&"frost_gloves": {"arm": ["bracer", Color(0.4, 0.62, 0.85), Color(0.7, 0.92, 1.0), 0.8, 1.0]},
	&"sunken_gloves": {"arm": ["bracer", Color(0.2, 0.46, 0.46), Color(1.0, 0.55, 0.5), 0.4, 1.0]},
	&"iron_boots": {"leg": ["greave", WearProps.STEEL, WearProps.GOLD, 0.0, 1.0]},
	&"march_boots": {"leg": ["greave", WearProps.LEATHER, WearProps.STEEL, 0.0, 0.94]},
	&"frost_boots": {"leg": ["greave", Color(0.4, 0.62, 0.85), Color(0.7, 0.92, 1.0), 0.8, 1.0]},
	&"void_boots": {"leg": ["greave", Color(0.2, 0.14, 0.32), Color(0.7, 0.35, 1.0), 1.4, 1.0]},
}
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
		var made: Dictionary = GEAR.get(item.look if item.look else item.id, {})
		for part: String in made:
			pieces[part] = _dignify(made[part], tiers[slot])
	_accent(pieces.has("shoulder"))
	_gear(pieces, picks.has("head"))
	if picks.has("head"):
		_head(picks.head)
	if picks.has("back"):
		_back(picks.back)
	else:
		_signature()
	_trinkets(equipped, tiers)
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
		visual.enchant(weapon, weapon.tint.lerp(ItemFactory.RARITY_COLORS[tier], 0.16 + 0.06 * (tier - 2)), weapon.glow + [0.12, 0.24, 0.4, 0.6][tier - 2])
	visual.refresh_overlay()


## 등급이 높을수록 테두리가 등급 색으로 빛나고 조금 커진다.
func _dignify(piece: Array, tier: int) -> Array:
	if tier < 2:
		return piece
	var out := piece.duplicate()
	out[2] = (out[2] as Color).lerp(ItemFactory.RARITY_COLORS[tier], 0.45 + 0.1 * (tier - 2))
	out[3] = maxf(out[3], [0.5, 0.9, 1.4, 2.0][tier - 2])
	out[4] *= 1.0 + 0.04 * (tier - 1)
	return out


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
	var wanted := pick.texture if pick else data.texture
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
			_pair.callv([BONES[part]] + pieces[part])
	# 투구 모델이 있는 기사는 모델이 대신 보여 준다. 고깔모자는 그대로 둔다.
	if pieces.has("head") and not crowned and data.id not in [&"knight", &"mage"]:
		var look: Array = pieces.head
		_wear("head", look[0], Vector3(0, HEAD_TOP[data.id], 0), look[1], look[2], look[3], look[4])
	elif data.id == &"knight" and pieces.has("head") and not crowned and String(pieces.head[0]).begins_with(RegionProps.PREFIX):
		_wear("head", pieces.head[0], Vector3(0, 0.84, 0), Color.WHITE, Color.WHITE, 0.0, 0.7)
	if pieces.has("head") and not crowned and data.id == &"knight" and not String(pieces.head[0]).begins_with(RegionProps.PREFIX):
		_wear("head", "plume", Vector3(0, 1.0, 0.0), (pieces.head[2] as Color).darkened(0.1), pieces.head[2], pieces.head[3] * 0.5, 1.15)
	elif pieces.has("head") and not crowned and data.id == &"mage":
		# 고깔모자의 챙 위에 두른다.
		var look: Array = pieces.head
		var made := String(look[0]).begins_with(RegionProps.PREFIX)
		_wear("head", look[0], Vector3(0, 0.6, 0), look[1], look[2], look[3], 0.78 if made else 0.86)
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
