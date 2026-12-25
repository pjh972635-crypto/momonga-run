class_name Foil
extends Node3D
## 지난날의 그늘: 심연이 누군가의 옛 모습을 입고 문 너머에 선다. 혼자 내려갈 때만 만난다.
## 지난 하루 셋을 되짚은 이에게는 자기 자신이, 그 밖에는 가끔 다른 주인공의 그늘이 온다.

## 정예보다 훨씬 질기고 주인보다는 무르다. 여기에 걸음의 배율이 곱해진다.
const HEALTH := 2000.0
const ATTACK := 21.0
## 빠르게 몰아치는 직업의 그늘은 그만큼 질기다.
const STURDY: Dictionary[StringName, float] = {&"rogue": 1.15, &"ranger": 1.1, &"mage": 0.95, &"cleric": 0.95}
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
## 이만큼 내려가 본 뒤부터 다른 이의 그늘도 온다. 판마다의 확률.
const OTHERS_AFTER := 2
const OTHERS_CHANCE := 0.4
const SHARDS := 30
const OTHER_SHARDS := 12
const SPOT := Vector3(-2.6, 0, -2.6)

var stage: DescentStage
var story: StoryData
var tone := Color.WHITE
var guest := FoilGuest.new()
var enemy: Enemy

var _figure: FoilBody
var _mark: TrailMark
var _shaken := false
## 아직 들려주지 못한 마지막 이야기가 있다. 다음 싸움터로 내려가도 따라가 들려준다.
var owed := false


## 이 걸음의 문 가운데 그늘의 문이 서는가. 서면 누구의 그늘인지, 아니면 빈 이름.
static func waits_at(step: int, run_seed: int) -> StringName:
	if Coop.is_on() or Run.daily or step > DescentPlan.LAST or DescentPlan.is_lord(step):
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "shade"])
	# 2막에 한 번, 놓쳤으면 3막에 한 번 더.
	var early := DescentPlan.PACE + 2 + rng.randi() % 3
	if step != early and step != early + DescentPlan.PACE:
		return &""
	var mine := StoryData.of(Profile.class_id)
	if mine and mine.has_foil():
		return Profile.class_id
	if step == early or Profile.descent_runs() < OTHERS_AFTER or rng.randf() > OTHERS_CHANCE:
		return &""
	var others := MOVES.keys().filter(func(id: StringName) -> bool: return id != Profile.class_id)
	return others[rng.randi() % others.size()]


static func tone_of(id: StringName) -> Color:
	return StoryData.of(id).partner_color.lerp(Color(0.45, 0.34, 0.9), 0.6)


static func data_of(id: StringName) -> EnemyData:
	var wear := Database.player_class(id)
	var shade := tone_of(id)
	var made := EnemyData.new()
	made.id = StringName("foil_" + id)
	made.display_name = StoryData.of(id).foil
	made.rank = EnemyData.Rank.ELITE
	made.region = &"void"
	made.undead = false
	made.body_script = FoilBody
	made.model = wear.model
	made.hidden_nodes = wear.hidden_nodes
	made.model_scale = 1.1
	made.rim_color = shade
	made.debris_color = shade
	made.spawn_color = shade
	made.idle_anim = wear.idle_anim
	made.walk_anim = wear.walk_anim
	made.run_anim = wear.run_anim
	made.death_anim = &"Death_A"
	made.death_sound = &"warp"
	made.max_health = HEALTH * STURDY.get(id, 1.0)
	made.attack_power = ATTACK
	made.defense = 14.0
	made.poise = 90.0
	made.move_speed = 4.4
	made.body_radius = 0.5
	made.attack_pause = 0.85
	made.health_orb_chance = 0.0
	made.item_chance = 0.0
	made.ranged = id in FAR
	made.hold_distance = 6.5 if made.ranged else 3.2
	made.retreat_distance = 2.6 if made.ranged else 0.0
	for late in 2:
		for move: String in MOVES[id][late]:
			var attack := _own(load("res://resources/attacks/%s.tres" % move), wear, made.attacks.size(), shade)
			attack.min_phase = late
			made.attacks.append(attack)
	return made


## 남의 기술을 그 직업의 몸짓과 빛깔로 옮긴다. 막기와 휘돌기는 본래 동작이 곧 뜻이라 그대로 둔다.
static func _own(source: AttackData, wear: ClassData, turn: int, shade: Color) -> AttackData:
	var attack: AttackData = source.duplicate()
	attack.blast_color = shade
	attack.trail_color = shade
	if attack.anim not in [&"Block", &"2H_Melee_Attack_Spin"]:
		var motion := wear.combo[turn % wear.combo.size()]
		attack.anim = motion.anim
		attack.anim_hit_time = motion.anim_hit_time
		attack.anim_end_time = motion.anim_end_time
	if attack.follow_up:
		attack.follow_up = _own(attack.follow_up, wear, turn + 1, shade)
	return attack


## 무대에 그늘을 세운다. 싸움이 시작되기 전까지는 서서 바라본다.
static func stand(where: DescentStage, id: StringName) -> Foil:
	var node := Foil.new()
	node.stage = where
	node.story = StoryData.of(id)
	node.tone = tone_of(id)
	node.position = SPOT
	return node


func is_mine() -> bool:
	return story.id == Profile.class_id


func title() -> String:
	return story.foil


func _ready() -> void:
	var high := Ground.height(position)
	_mark = TrailMark.create(story.partner_icon, tone, 1.7)
	_mark.position.y = high
	add_child(_mark)
	_figure = FoilBody.new()
	add_child(_figure)
	FoilBody.whose = story.id
	_figure.setup(null, [], null, null, tone, 1.1)
	_figure.loop(Database.player_class(story.id).idle_anim)
	_figure.position.y = high
	_figure.rotation.y = PI * 0.25
	# 대사에 적힌 이름과 같아야 초상이 나온다.
	guest.display_name = title()
	guest.body = story.id
	guest.tone = tone
	guest.show_weapon = true
	_greet.call_deferred()


## 나의 그늘과는 마주 이야기하고, 남의 그늘은 한마디만 건넨다.
func _greet() -> void:
	while Router.busy:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if is_mine() and not Profile.has_seen("foil.meet"):
		_talk("foil.meet", func() -> void:
			Profile.see("foil.meet")
			Profile.save())
	else:
		_say("foil.meet")


func _talk(scene: String, done: Callable) -> void:
	var menu := TalkMenu.new()
	menu.lines = story.lines(scene)
	menu.guest = guest
	menu.finished.connect(done)
	stage.ui.show_modal(menu)


## 그 장면에서 그늘이 하는 첫마디.
func _say(scene: String) -> void:
	var lines := story.lines(scene).filter(func(line: Dictionary) -> bool: return line.who == title())
	if lines:
		stage.ui.hud.subtitles.say([lines[0]] as Array[Dictionary])


func _process(delta: float) -> void:
	if _figure.visible:
		var way := stage.player.global_position - global_position
		_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(way.x, way.z), 1.0 - exp(-4.0 * delta))
	if not _shaken and is_instance_valid(enemy) and not enemy.is_dead and enemy.health < enemy.max_health * 0.5:
		_shake()


## 몸을 얻는다. 여기부터는 적이다.
func rise(body: Enemy) -> void:
	enemy = body
	_figure.hide()
	_mark.hide()
	Vfx.explosion(global_position, 2.4, tone)
	Events.camera_shake.emit(0.35)


func _shake() -> void:
	_shaken = true
	enemy.phase = 1
	enemy.pause_scale *= 0.8
	RingWave.launch(get_parent(), enemy.global_position, 9.0, 6.0, tone, 0.8, null, enemy, 0.1)
	Vfx.explosion(enemy.global_position, 2.6, tone)
	Sfx.play(&"warp", -3.0)
	Events.camera_shake.emit(0.45)
	if is_mine():
		stage.ui.hud.subtitles.say(story.lines("foil.half"))


## 이겼다. 얻는 것은 바로 주고, 마지막 이야기는 숨을 고른 뒤에 들려준다.
func pass_away() -> void:
	var mine := is_mine() and not Profile.has_seen("foil.won")
	Profile.shards += SHARDS if mine else OTHER_SHARDS
	Profile.tally("foils")
	if not mine:
		_say("foil.won")
		Events.toast.emit("%s 물러났다   조각 +%d" % [UiStyle.particle(title(), "이", "가"), OTHER_SHARDS], story.partner_icon, tone.lightened(0.3))
		return
	Profile.see("foil.won")
	Profile.add_mastery(150)
	var item := ItemFactory.roll(Run.rng, Database.region(&"grove").luck, 3, &"grove")
	if Run.add_item(item):
		Events.toast.emit(ItemFactory.title(item), ItemFactory.data(item).icon, ItemFactory.color(item))
	Events.toast.emit("%s의 공격과 체력 +%d%%   조각 +%d" % [story.hero, roundi(StoryData.FOIL_POWER * 100.0), SHARDS], story.partner_icon, story.partner_color)
	stage.player.refresh_stats()
	owed = true
	await get_tree().create_timer(1.6, false).timeout
	while is_inside_tree() and (stage.ui.is_open() or Router.busy or stage.in_combat):
		await get_tree().process_frame
	owed = false
	if is_inside_tree() and not stage.player.is_dead:
		_talk("foil.won", func() -> void:
			stage.ui.hud.show_banner(title(), "지난날을 보내 주었다")
			if stage.foil != self:
				queue_free())
