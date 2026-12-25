extends Node
## 창과 HUD를 차례로 열어 찍고, 넘치는 내용이 없는지 본다.
## 환경 변수: WHERE=hub|dungeon, WHAT=쉼표로 나눈 이름, OUT=폴더, CLASS, REGION
## 헤드리스로 돌리면 사진 없이 검사만 한다.

var _failed := 0
var _passed := 0


func _ready() -> void:
	seed(3)
	Profile.path = "user://test_ui.json"
	Profile.reset(StringName(_env("CLASS", "knight")))
	Profile.coached = true
	_fill_profile()
	Run.region_id = StringName(_env("REGION", "crypt"))
	DungeonStage.forced_seed = 5
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		get_tree().change_scene_to_file(Router.HUB if _env("WHERE", "hub") == "hub" else Router.DUNGEON)
		await get_tree().scene_changed
		await get_tree().create_timer(0.8).timeout
		await _run(get_tree().current_scene)
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit()).call_deferred()


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _fill_profile() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 26:
		var region: StringName = [&"crypt", &"frost", &"sunken", &"void", &"ash", &"grove", &"origin", &"ink"][i % 8]
		Profile.add_item(ItemFactory.roll(rng, 1.2, 0, region))
	Profile.add_item(ItemFactory.roll_relic(rng, &"frost"))
	for item in Profile.bag.duplicate():
		if Profile.is_better(item):
			Profile.equip(item)
	Profile.bag[2].fav = true
	Profile.gold = 1840
	Profile.shards = 47
	for kind: MaterialData in MaterialData.ordered():
		Profile.materials[String(kind.id)] = 4 + kind.order * 3
	Profile.runs = 14
	Profile.wins = 5
	for region: StringName in [&"crypt", &"frost", &"crypt"]:
		Profile.record_clear(region)
	Profile.add_mastery(1500)
	for enemy: StringName in Database.table("enemies"):
		if Database.enemy(enemy).region != &"origin":
			Profile.codex[String(enemy)] = 3 + absi(hash(enemy)) % 40
	for page: StringName in Database.table("pages").keys().slice(0, 7):
		Profile.pages.append(String(page))
	Profile.totals = {"secrets": 3, "events": 6, "parries": 41, "specials": 7, "dismantled": 12, "upgrades": 9}
	for i in 6:
		Profile.record_run({"region": ["crypt", "frost", "sunken"][i % 3], "class": ["knight", "mage", "rogue"][i % 3], "victory": i % 2 == 0, "time": 300 + i * 41, "kills": 20 + i, "gold": 90 + i * 30, "level": 4 + i})
	Profile.set_look(Profile.class_id, "back", Database.table("cosmetics")[&"back_cape"])


func _run(stage: Stage) -> void:
	var ui := stage.ui
	if stage is DungeonStage:
		_fill_run(stage)
	for shot in _env("WHAT", "hub,abyss,classes,gear,bulk,stats,skills,builds,looks,quests,book,story,regions,enemies,sets,relics,pages,history,smith,set0,set1,set2,set3" if stage is CampStage else "hud,map,draw,cards,bet,jackpot,myth,keep,forge,event,gear,stats,skills,builds,pause,confirm,result").split(","):
		match shot:
			"gear", "stats", "skills", "builds", "looks":
				if shot == "looks" and OS.has_environment("OUTFIT"):
					Profile.codex.merge({"draft_crypt": 1, "draft_frost": 1, "draft_sunken": 1, "draft_ash": 1, "draft_grove": 1, "draft_void": 1, "draft_origin": 1, "draft_ink": 1})
					Profile.set_look(Profile.class_id, "outfit", Database.table("cosmetics")[&"outfit_sketch"])
					Profile.set_look(Profile.class_id, "weapon", Database.table("cosmetics")[&"weapon_paper"])
					stage.player.look.refresh(Profile.equipped, Profile.looks_of(Profile.class_id))
				ui.open_inventory(["gear", "stats", "skills", "builds", "looks"].find(shot))
				if shot == "gear":
					(ui.modal as InventoryMenu).show_detail(Profile.bag[4], false)
			"quests", "book", "story", "regions", "enemies", "sets", "relics", "pages", "history":
				for scene: String in ["prologue", "world", "crypt.won", "crypt.after", "frost.arrive", "camp.1", "trail.1", "draft.first", "draft.crypt", "draft.frost"]:
					Profile.see(scene)
				CodexMenu.chapter = _env("CHAPTER", "crypt")
				CodexMenu.bundle = StringName(_env("BUNDLE", ""))
				CodexMenu.picked = _env("CARD", "")
				for boon in CardBook.all():
					if hash(boon.id) % 4 != 0:
						Profile.cards[String(boon.id)] = {"runs": 1 + absi(hash(boon.id)) % 9, "best": 3 + absi(hash(boon.id)) % 13, "wins": int(hash(boon.id) % 5 == 1)}
				for fusion: FusionData in Database.table("fusions").values().slice(0, 20):
					Profile.cards[CardBook.fusion_key(fusion)] = {"runs": 2, "best": 9}
				Profile.totals.merge({"draws": 130, "forges": 26, "jackpots": 11, "bets": 7, "bets_won": 4, "bets_lost": 3, "redraws": 5}, true)
				Profile.descent = {"knight": {"runs": 6, "wins": 1, "best": 16, "fate:clover": 1}}
				var codex := CodexMenu.new()
				codex.page = ["quests", "book", "story", "regions", "enemies", "sets", "relics", "pages", "history"].find(shot)
				ui.show_modal(codex)
			"nights":
				Profile.descent = {String(Profile.class_id): {"runs": 14, "wins": 9, "best": 16, "deep": 8}}
				Profile.night = 7
				ui.show_modal(NightMenu.new())
			"daily":
				Daily.forced = _env("DAY", "2026-12-25")
				Profile.descent = {String(Profile.class_id): {"runs": 14, "wins": 9, "best": 16, "deep": 8}}
				for i in range(int(_env("PLAYED", "0")), 7):
					Daily.settle(Time.get_date_string_from_unix_time((Daily.count_of(Daily.today()) - i) * Daily.DAY), [16, 12, 16, 9, 6, 16, 11][i], i % 5 == 0, 874 + i * 20, {"draws": 36 - i, "jackpots": 6, "best": 4}, [4, 22, 11, 9, 51, 3, 18, 33, 12, 46, 8, 12, 60, 19, 88, 41].slice(0, [16, 12, 16, 9, 6, 16, 11][i]))
				print(Daily.share(Daily.today()))
				ui.show_modal(DailyMenu.new())
			"deck":
				ui.open_draw()
				(ui.modal as DrawMenu).open_deck()
			"abyss":
				ui.show_modal(RegionMenu.new())
			"vows":
				Profile.region_clears["crypt"] = 3
				Profile.vow_best["crypt"] = 7
				Profile.vows.assign([&"iron", &"edge", &"draft"])
				Profile.see("crypt.won")
				var gate := RegionMenu.new()
				gate.only = &"crypt"
				ui.show_modal(gate)
				gate._vow_button.pressed.emit()
			"classes":
				ui.show_modal(ClassMenu.new())
			"bulk":
				ui.open_inventory(0)
				(ui.modal.body.get_node("Row") as EquipPage)._show_bulk()
			"smith":
				ui.show_modal(SmithMenu.new())
			"set0", "set1", "set2", "set3":
				var settings := SettingsMenu.new()
				settings.page = int(shot.right(1))
				ui.show_modal(settings)
			"draw":
				Run.fortune = Fortune.new()
				Run.fortune.gain(140)
				ui.open_draw()
			"cards", "bet", "wheel", "jackpot", "myth", "keep":
				# 원하는 색이 나올 때까지 씨앗을 넘긴다.
				var fate := Fortune.new()
				Run.fortune = fate
				fate.gain(400)
				fate.luck = 4
				if shot == "keep":
					fate.kept.append(&"burn")
				var tiers: Array = {"cards": [2, 0, 2], "bet": [1, 3, 2], "wheel": [1, 2, 0], "jackpot": [2, 2, 2], "myth": [4, 1, 2], "keep": [0, 2, 1]}[shot]
				ui.open_draw()
				var draw_menu: DrawMenu = ui.modal
				draw_menu._guard = 0.0
				for roll_seed in 200000:
					Run.rng.seed = roll_seed
					if Fate.deal(Run.boons, stage.player.effects, Profile.class_id, Run.rng, 4).map(func(b: BoonData) -> int: return b.tier) == tiers:
						Run.rng.seed = roll_seed
						break
				draw_menu.draw()
				draw_menu.hurry()
				if shot in ["bet", "wheel"]:
					draw_menu.pick(1)
				if shot == "wheel":
					draw_menu.bet()
			"rules":
				ui.open_draw()
				(ui.modal as DrawMenu).open_rules()
			"forge":
				Run.fortune = Fortune.new()
				Run.fortune.gain(500)
				ui.open_draw()
				(ui.modal as DrawMenu).open_forge()
				(ui.modal as DrawMenu).suggest()
			"event":
				Run.fortune = Fortune.new()
				(stage as DungeonStage)._open_event()
			"map":
				ui.open_map()
			"pause":
				ui.open_pause()
			"confirm":
				ui.open_pause()
				(ui.modal as PauseMenu)._confirm(Router.HUB)
			"result":
				ui.open_result(Run.finish(true))
		await get_tree().create_timer(float(_env("HOLD", "0.5")) if shot in ["jackpot", "myth"] else float(_env("WAIT", "0.45")), true, false, true).timeout
		if ui.is_open():
			_inspect(ui.modal, shot)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/ui_%s.jpg" % [_env("OUT", "."), shot], 0.9)
		if ui.is_open() and shot != "result":
			var open := ui.modal
			while open is DrawMenu and open.betting:
				await get_tree().process_frame
			ui.modal.close()
			await get_tree().process_frame


func _fill_run(stage: DungeonStage) -> void:
	for id in stage.layout.rooms.size():
		stage.discovered[id] = id % 5 != 4
		if id % 2 == 0:
			stage.cleared[id] = true
	for link in stage.dungeon.chunks:
		if link >= DungeonLayout.CORRIDOR:
			stage.discovered[link] = true
	Run.level = 6
	for boon: StringName in Database.table("boons").keys().filter(func(b: StringName) -> bool: return not Database.boon(b).relic and (Database.boon(b).classes.is_empty() or Database.boon(b).classes.has(Profile.class_id))).slice(0, 9):
		Run.add_boon(boon)
	Run.add_pact("연회의 잔", {"max_health": 30.0, "move": -0.05})
	Run.loot.assign(Profile.bag.slice(0, 8))
	Run.add_gold(84, "처치")
	Run.add_gold(40, "상자")
	Run.stats.kills = 23
	Run.stats.rooms = 3
	Run.stats.time = 312.0
	var player := stage.player
	player.add_buff(player.class_data.skills[0].id, player.class_data.skills[0].display_name, 9.0, {})
	player.statuses.add_chill(0.6)


## 창이 화면을 벗어나거나, 글자가 자기 칸보다 넓으면 실패다.
func _inspect(modal: Modal, shot: String) -> void:
	var area := modal.column.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, modal.column.size)
	var bad: PackedStringArray = []
	if not get_viewport().get_visible_rect().grow(1.0).encloses(area):
		bad.append("창이 화면을 벗어남")
	if modal is TabMenu:
		var room := (modal as TabMenu).body.get_global_rect().grow(2.0)
		for child: Control in (modal as TabMenu).body.get_children():
			if not room.encloses(child.get_global_rect()) or child.get_combined_minimum_size().x > (modal as TabMenu).body.size.x + 1.0 or child.get_combined_minimum_size().y > (modal as TabMenu).body.size.y + 1.0:
				bad.append("쪽 내용이 넘침 %s" % child.get_combined_minimum_size())
	if bad:
		_failed += 1
		print("  FAIL  ", shot, "  ", bad)
	else:
		_passed += 1
		print("  ok    ", shot, "  배율 %.2f" % modal._center.scale.x)
