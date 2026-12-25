class_name EnemyLook
## 같은 골격의 모델에 색과 장식을 입혀 지역 고유 몬스터를 만든다.

const HANDS := {
	&"trident": "gen_spear_trident", &"void_spear": "gen_spear_void", &"ice_club": "gen_ice_club", &"scythe": "gen_void_scythe",
	&"sun_blade": "gen_sun_blade", &"thorn_club": "gen_thorn_club", &"star_blade": "gen_star_blade", &"star_staff": "gen_star_staff",
	&"ink_blade": "gen_ink_blade", &"ink_brush": "gen_ink_brush",
}


## 색을 뺀 옷. 이 위에 skin을 곱한다.
const CLOTHES := {
	&"ink_blade": preload("res://assets/characters/outfits/ink_rogue.png"), &"ink_archer": preload("res://assets/characters/outfits/ink_rogue.png"),
	&"sunken_guard": preload("res://assets/characters/outfits/knight_white.png"),
	&"warped_knight": preload("res://assets/characters/outfits/shade_silver.png"), &"rift_mage": preload("res://assets/characters/outfits/mage_star.png"),
	&"ink_mask": preload("res://assets/characters/outfits/ink_rogue.png"), &"ink_painter": preload("res://assets/characters/outfits/ink_rogue.png"),
	&"ink_scribe": preload("res://assets/characters/outfits/ink_mage.png"),
	&"ink_guard": preload("res://assets/characters/outfits/ink_knight.png"), &"ink_general": preload("res://assets/characters/outfits/ink_knight.png"),
}


static func apply(visual: CharacterVisual, data: EnemyData, affix: Dictionary) -> void:
	if visual.root:
		if CLOTHES.has(data.look):
			visual.apply_texture(CLOTHES[data.look])
		if data.skin != Color.WHITE or data.skin_glow > 0.0:
			visual.tint_skin(data.skin, data.skin_glow)
		_dress(visual, data.look)
		if data.sketch:
			visual.make_sketch(data.boss_color)
	if affix:
		var light := OmniLight3D.new()
		light.light_color = affix.color
		light.light_energy = 1.8
		light.omni_range = 3.5
		light.position.y = 1.4
		visual.add_child(light)


static func _dress(visual: CharacterVisual, look: StringName) -> void:
	match look:
		&"crypt_king":
			_wear(visual, "head", "gen_bone_crown", Vector3(0, 0.78, 0))
		&"frost_wraith":
			_haunt(visual, Color(0.4, 0.74, 1.0), 0.5, Color(1.0, 0.95, 0.88))
			_wear(visual, "head", "gen_ice_crown", Vector3(0, 0.72, -0.05), 0.8)
		&"frost_knight":
			_shoulders(visual, "gen_ice_shoulder", 1.15)
			_wear(visual, "head", "gen_ice_crown", Vector3(0, 0.86, 0), 0.7)
		&"frost_mage":
			_shoulders(visual, "gen_ice_shoulder", 0.75)
			_float(visual)
			var hat := visual.root.find_child("Mage_Hat", true, false) as Node3D
			hat.scale *= 0.78
			hat.position.y += 0.18
		&"golem_ice", &"golem_stone", &"golem_void":
			_golem(visual, String(look).trim_prefix("golem_"))
		&"golem_ember":
			_golem(visual, "ember")
			_shoulders(visual, "gen_ember_shoulder", 1.7)
			_wear(visual, "head", "gen_ember_crown", Vector3(0, 0.34, 0), 0.8)
		&"golem_wood":
			_golem(visual, "wood")
			_shoulders(visual, "gen_wood_shoulder", 1.7)
			_wear(visual, "head", "gen_antlers", Vector3(0, 0.3, 0), 0.95)
			_hold(visual, &"thorn_club", 1.0)
		&"ash_revenant":
			_shoulders(visual, "gen_ember_shoulder", 0.9)
			_wear(visual, "head", "gen_ember_crown", Vector3(0, 0.62, 0), 0.62)
			_hold(visual, &"sun_blade", 0.95)
		&"husk_host":
			_wear(visual, "chest", "gen_parasite_mask", Vector3(0, 0.12, -0.18), 1.25)
			_wear(visual, "head", "gen_parasite_mask", Vector3(0, 0.34, -0.08), 0.95)
			_wear(visual, "upperarm.r", "gen_flesh_bulb", Vector3(0, 0.05, 0), 0.32)
		&"primal_shade":
			_haunt(visual, Color(0.42, 0.55, 0.95), 0.5, Color(1.0, 0.86, 0.5))
			_wear(visual, "chest", "gen_star_halo", Vector3(0, 0.25, -0.25), 0.42)
			_hold(visual, &"star_blade", 0.62)
		&"chaos_knight":
			_shoulders(visual, "gen_star_shoulder", 1.35)
			_wear(visual, "head", "gen_star_crown", Vector3(0, 0.62, 0), 0.62)
			_hold(visual, &"star_blade", 1.0)
		&"star_weaver":
			_float(visual)
			_wear(visual, "head", "gen_star_halo", Vector3(0, 0.42, -0.3), 0.6)
			_shoulders(visual, "gen_star_shoulder", 0.8)
			_hold(visual, &"star_staff", 0.95)
		&"twin_sentinel":
			_shoulders(visual, "gen_star_shoulder", 1.6)
			_wear(visual, "head", "gen_star_crown", Vector3(0, 0.55, 0), 0.75)
			_wear(visual, "chest", "gen_star_halo", Vector3(0, 0.2, -0.4), 0.7)
			_hold(visual, &"star_blade", 1.05)
		&"ink_blade":
			_wear(visual, "head", "gen_ink_hat", Vector3(0, 0.84, 0), 0.92)
			_shoulders(visual, "gen_ink_shoulder", 1.7)
			_hold(visual, &"ink_blade", 0.72)
		&"ink_archer":
			_shoulders(visual, "gen_ink_shoulder", 1.6)
			_wear(visual, "head", "gen_ink_satgat", Vector3(0, 0.8, -0.04), 0.98)
		&"ink_scribe":
			_wear(visual, "head", "gen_ink_hat", Vector3(0, 0.86, 0), 0.88)
			_wear(visual, "chest", "gen_ink_scroll_back", Vector3(0, 0.05, -0.3), 0.8)
			_hold(visual, &"ink_brush", 0.85)
		&"ink_mask":
			_wear(visual, "head", "gen_ink_mask", Vector3(0, 0.38, 0.5), 1.3)
			_shoulders(visual, "gen_ink_shoulder", 1.4)
			_hold(visual, &"ink_blade", 0.52)
		&"ink_guard":
			_shoulders(visual, "gen_ink_shoulder", 2.0)
			_wear(visual, "chest", "gen_ink_shield", Vector3(-0.12, -0.3, 0.62), 0.95)
			_hold(visual, &"ink_brush", 0.8)
		&"ink_general":
			_shoulders(visual, "gen_ink_shoulder", 1.6)
			_wear(visual, "head", "gen_ink_hat", Vector3(0, 1.0, 0), 0.95)
			_wear(visual, "chest", "gen_ink_seal", Vector3(0, 0.02, 0.36), 1.0)
			_hold(visual, &"ink_blade", 0.92)
		&"ink_painter":
			_shoulders(visual, "gen_ink_shoulder", 1.35)
			_wear(visual, "head", "gen_ink_satgat", Vector3(0, 0.62, 0), 0.86)
			_wear(visual, "chest", "gen_ink_scroll_back", Vector3(0, 0.1, -0.34), 1.0)
			_wear(visual, "hips", "gen_ink_robe", Vector3(0, 0.0, 0), 1.0)
			_hold(visual, &"ink_blade", 0.98)
		&"frost_boss":
			_golem(visual, "ice")
			_wear(visual, "head", "gen_ice_crown", Vector3(0, 0.38, 0), 0.95)
			_shoulders(visual, "gen_ice_shoulder", 1.8)
			_hold(visual, &"ice_club", 1.15)
		&"stalker":
			_wear(visual, "chest", "gen_fins", Vector3(0, -0.1, -0.2), 1.2)
			_wear(visual, "head", "gen_fins", Vector3(0, 0.25, -0.1), 0.9)
		&"coral_soldier":
			_shoulders(visual, "gen_coral_shoulder", 1.1)
			_wear(visual, "head", "gen_coral_crown", Vector3(0, 0.62, -0.05), 0.75)
			_hold(visual, &"trident", 0.95)
		&"drowned_wraith":
			_haunt(visual, Color(0.25, 0.72, 0.68), 0.5, Color(1.0, 0.86, 0.62))
		&"sunken_guard":
			_shoulders(visual, "gen_stone_shoulder", 1.3)
			_hold(visual, &"trident", 1.1)
			_wear(visual, "head", "gen_coral_crown", Vector3(0, 0.95, 0), 0.6)
		&"sunken_boss":
			_golem(visual, "stone")
			_wear(visual, "head", "gen_coral_crown", Vector3(0, 0.4, 0), 1.0)
			_shoulders(visual, "gen_coral_shoulder", 1.7)
			_hold(visual, &"trident", 1.35)
		&"void_stalker":
			_haunt(visual, Color(0.7, 0.5, 0.95), 0.42, Color(1.0, 0.88, 0.86))
			_wear(visual, "chest", "gen_void_shoulder", Vector3(0, 0.2, -0.25), 1.0)
		&"rift_warden":
			_shoulders(visual, "gen_void_shoulder", 1.3)
			_hold(visual, &"void_spear", 1.05)
		&"rift_mage":
			_float(visual)
			_wear(visual, "head", "gen_orbit_shards", Vector3(0, 0.35, 0), 0.85)
		&"warped_knight":
			_shoulders(visual, "gen_void_shoulder", 1.6)
			_wear(visual, "head", "gen_void_crown", Vector3(0, 0.62, 0), 0.7)
		&"void_boss":
			_float(visual)
			_wear(visual, "head", "gen_void_crown", Vector3(0, 0.82, 0), 1.0)
			_wear(visual, "chest", "gen_orbit_shards", Vector3(0, 0.1, 0), 1.35)
			_shoulders(visual, "gen_void_shoulder", 1.5)
			_hold(visual, &"scythe", 1.1)
	visual.refresh_overlay()


static func _wear(visual: CharacterVisual, bone: String, piece: String, offset := Vector3.ZERO, scale := 1.0) -> Node3D:
	var node := RegionProps.node(piece, scale)
	node.position = offset
	visual.attach_node(bone, node)
	return node


static func _shoulders(visual: CharacterVisual, piece: String, scale: float) -> void:
	for side: String in ["l", "r"]:
		var node := _wear(visual, "upperarm." + side, piece, Vector3.ZERO, scale)
		# 팔뼈의 +Y는 바깥을 향한다. 장식이 위를 보도록 눕힌다.
		node.rotation = Vector3(0, 0, 0)
		node.position = Vector3(0, 0.02, 0)


static func _hold(visual: CharacterVisual, weapon: StringName, scale: float) -> void:
	_wear(visual, "handslot.r", HANDS[weapon], Vector3.ZERO, scale)


## 다리를 지우고 띄운다.
static func _float(visual: CharacterVisual) -> void:
	for mesh: MeshInstance3D in visual.root.find_children("*Leg*", "MeshInstance3D", true, false):
		mesh.visible = false
	visual.hover = 0.32


static func _haunt(visual: CharacterVisual, color: Color, glow := 0.5, accent := Color(0, 0, 0, 0)) -> void:
	_float(visual)
	visual.make_spirit(color, glow, true, 0.0, accent)


static func _golem(visual: CharacterVisual, tone: String) -> void:
	for mesh: MeshInstance3D in visual.root.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = false
	var parts := {"chest": "chest", "hips": "hips", "head": "head"}
	for side: String in ["l", "r"]:
		parts["upperarm." + side] = "upper"
		parts["lowerarm." + side] = "lower"
		parts["hand." + side] = "hand"
		parts["upperleg." + side] = "thigh"
		parts["lowerleg." + side] = "shin"
	for bone: String in parts:
		_wear(visual, bone, "gen_golem_%s_%s" % [tone, parts[bone]], Vector3.ZERO, 1.0)
