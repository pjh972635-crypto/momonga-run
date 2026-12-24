class_name Foil
extends WildPack
## 지난날의 그늘: 발자취 셋을 되짚은 이 앞에 심연이 그날의 자기 모습을 입고 선다. 혼자 겨룬다.
## 지면 자리로 돌아가 다시 기다리고, 이기면 두 번 다시 나타나지 않는다.

## 그늘은 지금의 나만큼 강하다: 체력은 내 공격력의, 공격력은 내 최대 체력의 몇 배인가.
const TOUGH := 165.0
const HARSH := 0.2
## 빠르게 몰아치는 직업의 그늘은 그만큼 질기다.
const STURDY: Dictionary[StringName, float] = {&"rogue": 1.7, &"ranger": 1.6, &"abyssal": 1.25, &"berserker": 1.25, &"cleric": 0.95}
## 직업마다의 겨루는 법: 처음부터 쓰는 것과, 반쯤 무너진 뒤에 더하는 것.
const MOVES: Dictionary[StringName, Array] = {
	&"knight": [["general_cut", "sentinel_thrust", "chaos_stance"], ["general_iai", "sentinel_spin"]],
	&"mage": [["rift_volley", "frost_spikes", "scribe_cross"], ["weaver_spiral", "weaver_fall"]],
	&"rogue": [["mask_cut", "stalker_dash", "void_blink_cut"], ["mask_step", "inkblade_cut"]],
	&"ranger": [["archer_shot", "inkbow_fan", "stalker_dash"], ["inkbow_line", "wraith_shards"]],
	&"cleric": [["warrior_chop", "warden_ring", "warden_thrust"], ["sentinel_ring", "keeper_leap"]],
	&"berserker": [["keeper_chop", "briar_smash", "keeper_spin"], ["keeper_leap", "furnace_lines"]],
	&"abyssal": [["drowned_orb", "sentinel_vents", "wraith_shards"], ["tide_wave", "tide_vortex"]],
	&"shade": [["shade_cut", "void_cut", "shade_step"], ["gate_blink", "chaos_stance"]],
	&"warlock": [["mage_grave_burst", "rift_volley", "warden_ring"], ["gate_lines", "king_nova"]],
	&"chainer": [["warden_thrust", "husk_grab", "keeper_chop"], ["keeper_spin", "keeper_leap"]],
}
## 멀리서 싸우는 직업은 그늘도 멀리 선다.
const FAR: Array[StringName] = [&"mage", &"ranger", &"abyssal", &"warlock"]

var stage: HubStage
var story: StoryData
var station := {}
var tag := {}
var tone := Color.WHITE
var guest := FoilGuest.new()

var _figure: FoilBody


static func summon(hub: HubStage, tale: StoryData, spot: Vector2) -> Foil:
	var node := Foil.new()
	node.stage = hub
	node.story = tale
	node.lord = true
	node.hidden = true
	node.key = "foil"
	node._ground = hub.terrain.data
	node.position = WorldPlan.flat(spot)
	node.region = Database.region(WorldPlan.SPILL[WorldPlan.biome_at(spot)])
	node.tone = tale.partner_color.lerp(Color(0.45, 0.34, 0.9), 0.6)
	node.foes = [node._data()]
	node.set_meta(&"grounded", true)
	return node


func _data() -> EnemyData:
	var wear := Database.player_class(Profile.class_id)
	var made := EnemyData.new()
	made.id = StringName("foil_" + wear.id)
	made.display_name = title()
	made.rank = EnemyData.Rank.ELITE
	made.region = region.id
	made.undead = false
	made.body_script = FoilBody
	made.model = wear.model
	made.hidden_nodes = wear.hidden_nodes
	made.model_scale = 1.1
	made.rim_color = tone
	made.debris_color = tone
	made.spawn_color = tone
	made.idle_anim = wear.idle_anim
	made.walk_anim = wear.walk_anim
	made.run_anim = wear.run_anim
	made.death_anim = &"Death_A"
	made.death_sound = &"warp"
	made.max_health = stage.player.attack_power * TOUGH * STURDY.get(wear.id, 1.0)
	made.attack_power = stage.player.max_health * HARSH
	made.defense = 12.0
	made.poise = 90.0
	made.move_speed = 4.4
	made.body_radius = 0.5
	made.attack_pause = 0.85
	made.health_orb_chance = 0.0
	made.item_chance = 0.0
	made.ranged = wear.id in FAR
	made.hold_distance = 6.5 if made.ranged else 3.2
	made.retreat_distance = 2.6 if made.ranged else 0.0
	for late in 2:
		for move: String in MOVES[wear.id][late]:
			var attack := _own(load("res://resources/attacks/%s.tres" % move), wear, made.attacks.size())
			attack.min_phase = late
			made.attacks.append(attack)
	return made


## 남의 기술을 그 직업의 몸짓과 빛깔로 옮긴다. 막기와 휘돌기는 본래 동작이 곧 뜻이라 그대로 둔다.
func _own(source: AttackData, wear: ClassData, turn: int) -> AttackData:
	var attack: AttackData = source.duplicate()
	attack.blast_color = tone
	attack.trail_color = tone
	if attack.anim not in [&"Block", &"2H_Melee_Attack_Spin"]:
		var motion := wear.combo[turn % wear.combo.size()]
		attack.anim = motion.anim
		attack.anim_hit_time = motion.anim_hit_time
		attack.anim_end_time = motion.anim_end_time
	if attack.follow_up:
		attack.follow_up = _own(attack.follow_up, wear, turn + 1)
	return attack


func title() -> String:
	return story.foil.get_slice("|", 1)


func is_spent() -> bool:
	return Profile.has_seen("foil.won")


func _ready() -> void:
	super()
	var high := Ground.height(position)
	_beacon = TrailMark.create(story.partner_icon, tone, 1.7)
	_beacon.position.y = high
	add_child(_beacon)
	_figure = FoilBody.new()
	add_child(_figure)
	_figure.setup(null, [], null, null, tone, 1.1)
	_figure.loop(foes[0].idle_anim)
	_figure.position.y = high
	_figure.rotation.y = PI * 0.25
	# 대사에 적힌 이름과 같아야 초상이 나온다.
	guest.display_name = story.lines("foil.half")[0].who
	guest.body = Profile.class_id
	guest.tone = tone
	guest.show_weapon = true
	tag = stage.tags.add(position + Vector3.UP * 3.0, title(), tone.lightened(0.35))
	station = {"title": "그늘과 마주 선다", "pos": position, "reach": 2.6, "kind": &"foil", "action": meet}
	stage.stations.append(station)


func _process(delta: float) -> void:
	if _figure.visible:
		var way := stage.player.global_position - global_position
		if way.length() < 16.0:
			_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(way.x, way.z), 1.0 - exp(-4.0 * delta))


func meet() -> void:
	stage.player.face_direction((global_position - stage.player.global_position) * Vector3(1, 0, 1))
	if Profile.has_seen("foil.meet"):
		begin()
		return
	stage.talk(story.lines("foil.meet"), func() -> void:
		Profile.see("foil.meet")
		Profile.save()
		begin(), [], guest)


func begin() -> void:
	stage.stations.erase(station)
	stage._near = {}
	tag.text = ""
	_figure.hide()
	# 장비를 바꾸고 다시 왔을 수 있다.
	foes = [_data()]
	hidden = false
	Vfx.explosion(global_position, 2.4, tone)
	Events.camera_shake.emit(0.35)
	stage.ui.hud.show_banner(title(), "지난날의 그늘")


## 겨루는 동안에는 마을의 등불도 상관없다.
func tick(delta: float, player: Player, _safe: bool) -> void:
	super(delta, player, false)


func _place(data: EnemyData) -> void:
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(data, _director)
	enemy.epithet = title()
	enemy.position = global_position * Vector3(1, 0, 1)
	members.append(enemy)
	get_parent().add_child(enemy)


func _call_night() -> void:
	_called = true
	var self_before := members[0]
	self_before.phase = 1
	self_before.pause_scale = 0.8
	RingWave.launch(get_parent(), self_before.global_position, 9.0, 6.0, tone, 0.8, null, self_before, 0.1)
	Vfx.explosion(self_before.global_position, 2.6, tone)
	Sfx.play(&"warp", -3.0)
	Events.camera_shake.emit(0.45)
	stage.ui.hud.subtitles.say(story.lines("foil.half"))
	stage._quiet = maxf(stage._quiet, 12.0)


func sleep() -> void:
	super()
	hidden = true
	_figure.show()
	tag.text = title()
	if not stage.stations.has(station):
		stage.stations.append(station)
