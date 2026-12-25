class_name ResultMenu
extends Modal
## 탐험 정산 화면. 승리/사망 모두 야영지로 돌아간다.

## 협동에서 다시 떠나지 못하는 까닭을 적는 줄.
var note: Label
var result: Dictionary


func _init() -> void:
	dismissible = false
	pauses = false
	dim = 0.78


func _fill() -> void:
	var victory: bool = result.victory
	column.add_child(UiStyle.label(Database.region(result.region).result_title if victory else "%s에서 쓰러졌다" % _where(result.wave + 1) if result.region == Run.DESCENT else "심연 %d층에서 쓰러졌다" % EndlessStage.floor_of(result.wave + 1) if result.region == Run.ENDLESS else "심연에 삼켜졌다", UiStyle.HEAD_FONT, 56, UiStyle.GOLD if victory else Color(0.8, 0.17, 0.16)))
	if result.region == Run.DESCENT:
		_descent_line()
	elif result.wave > 0 or result.region == Run.ENDLESS:
		column.add_child(UiStyle.label("물결 %d 돌파" % result.wave + ("   새로운 기록!" if result.record else "   최고 %d" % Profile.best_wave(Profile.class_id)), UiStyle.HEAD_FONT, 34, UiStyle.GOLD_BRIGHT if result.record else UiStyle.TEXT))
	var lost: int = result.gold_found - result.gold_kept
	column.add_child(UiStyle.label("모든 전리품을 가지고 돌아간다." if victory else "버틴 만큼 모두 남았다." if lost == 0 else "금화 %d을 잃었지만 장비는 남았다." % lost, UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.rule())
	var board := UiStyle.card(column, Vector2(900, 0), UiStyle.GOLD_DIM if victory else Color(0.45, 0.14, 0.14))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 60)
	grid.add_theme_constant_override(&"v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var stats: Dictionary = result.stats
	var rows := {
		"탐험 시간": "%d분 %02d초" % [int(stats.time) / 60, int(stats.time) % 60],
		"뽑기 · 잭팟": "%d · %d" % [result.fortune.draws, result.fortune.jackpots],
		"걸기 · 합성": "%d승 %d패 · %d" % [result.fortune.bets_won, result.fortune.bets - result.fortune.bets_won, result.fortune.forges],
		("돌파한 물결" if result.region == Run.ENDLESS else "내려간 걸음" if result.region == Run.DESCENT else "돌파한 방"): "%d / %d" % [stats.rooms, stats.rooms_total],
		"처치": str(stats.kills),
		("완벽 방어" if Database.player_class(Profile.class_id).guards else "흘려낸 공격"): str(stats.parries),
		"넘은 시련": str(stats.trials),
		"숨겨진 방 · 사건": "%d · %d" % [stats.secrets, stats.events],
		"최고 피해": str(roundi(stats.best_hit)),
		"획득 금화": "+%d" % result.gold_kept,
		"숙련도": "+%d" % result.mastery,
	}
	for key: String in rows:
		var name_label := UiStyle.label(key, UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(name_label)
		var value := UiStyle.label(rows[key], UiStyle.HEAD_FONT, 23)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(value)
	board.add_child(grid)
	if result.region == Run.DESCENT and result.boons:
		_build_recap(board)
	if result.get("vow", 0) > 0:
		var kept: bool = result.vow_shards > 0
		board.add_child(UiStyle.label("맹약의 무게 %d   %s" % [result.vow, "지켜 냈다    조각 +%d" % result.vow_shards if kept else "다음에는 지켜 낼 것이다"], UiStyle.HEAD_FONT, 22, UiStyle.GOLD_BRIGHT if kept else UiStyle.TEXT_DIM))
	if result.get("materials"):
		var stock := UiStyle.row(board, 24)
		stock.alignment = BoxContainer.ALIGNMENT_CENTER
		for id: String in result.materials:
			var kind: MaterialData = Database.table("materials")[StringName(id)]
			var cell := UiStyle.row(stock, 6)
			cell.add_child(UiStyle.icon(kind.icon, 28, kind.color))
			cell.add_child(UiStyle.label("%s +%d" % [kind.display_name, result.materials[id]], UiStyle.BODY_FONT, 19, kind.color.lightened(0.3)))
	if result.loot:
		board.add_child(UiStyle.rule())
		var items := HFlowContainer.new()
		items.custom_minimum_size.x = 640
		items.alignment = FlowContainer.ALIGNMENT_CENTER
		for item: Dictionary in result.loot:
			var button := ItemButton.create(item)
			button.tooltip_text = "%s (%s)\n%s" % [ItemFactory.title(item), ItemFactory.RARITY_NAMES[item.rarity], "\n".join(ItemFactory.describe(item))]
			items.add_child(button)
		board.add_child(items)
	_news()
	_guide()
	_swear_hint()
	_ease()
	var buttons := UiStyle.row(column, 18)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	Coop.went("result")
	var back := UiStyle.button("야영지로 귀환", Router.go.bind(Router.HUB))
	# 이어지는 한 판은 바로 다시 내려가는 것이 먼저다.
	if result.region == Run.DESCENT and not Coop.is_linked():
		var again := UiStyle.primary(UiStyle.button("다시 내려가기", Router.go.bind(Router.DESCENT)))
		buttons.add_child(again)
		buttons.add_child(back)
		again.grab_focus.call_deferred()
		return
	buttons.add_child(UiStyle.primary(back))
	back.grab_focus.call_deferred()
	if Coop.is_linked():
		if Coop.hosting:
			buttons.add_child(UiStyle.button("함께 한 번 더", func() -> void:
				var why := Coop.depart(result.region)
				if why:
					Events.toast.emit(why, null, Color(1.0, 0.7, 0.45))
					note.text = why))
		note = UiStyle.label("%s 이어져 있다%s" % [UiStyle.particle(Coop.friend_name(), "과", "와"), "" if Coop.hosting else ". 방을 연 이가 길을 고르면 함께 떠난다"], UiStyle.BODY_FONT, 19, Coop.friend_color().lightened(0.2))
		column.add_child(note)
		return
	buttons.add_child(UiStyle.button("다시 도전" if not result.victory else "한 번 더", Router.go.bind(Router.ENDLESS if result.region == Run.ENDLESS else Router.DUNGEON)))


## 몇 번째 걸음이 어디인가.
func _where(step: int) -> String:
	return "%s  %s" % [DescentPlan.act_name(DescentPlan.act_of(step)), DescentPlan.region_of(step, Run.run_seed).display_name]


func _descent_line() -> void:
	var mine := Profile.descent_record()
	var text := "%d걸음" % result.wave
	if result.first:
		text = "처음으로 끝까지 내려갔다!"
	elif result.record:
		text += "   새로운 기록!"
	else:
		text += "   최고 %d걸음" % mine.get("best", 0)
	column.add_child(UiStyle.label(text, UiStyle.HEAD_FONT, 34, UiStyle.GOLD_BRIGHT if result.record else UiStyle.TEXT))
	if result.destiny:
		var fate: Dictionary = Destiny.TABLE[result.destiny]
		column.add_child(UiStyle.label("운명  ·  " + fate.name, UiStyle.HEAD_FONT, 24, Color(fate.color).lightened(0.2)))


## 이번 판의 빌드. 높은 등급부터 늘어놓는다.
func _build_recap(board: Control) -> void:
	board.add_child(UiStyle.rule())
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = 820
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	var ids: Array = result.boons.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Database.boon(a).tier > Database.boon(b).tier)
	for id: StringName in ids:
		var boon := Database.boon(id)
		var tone := BoonData.TIER_COLORS[boon.tier]
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(tone.r * 0.12, tone.g * 0.12, tone.b * 0.14, 0.95), tone.darkened(0.2)))
		cell.tooltip_text = "%s%s\n%s" % [boon.display_name, " x%d" % result.boons[id] if result.boons[id] > 1 else "", boon.description]
		cell.add_child(UiStyle.icon(boon.icon, 40, tone.lightened(0.25)))
		flow.add_child(cell)
	board.add_child(flow)


## 돌파로 새 길이 열렸으면 어디로 가야 하는지 알려 준다.
func _guide() -> void:
	if not result.victory or result.region in [Run.ENDLESS, Run.DESCENT] or Profile.region_clears.get(String(result.region), 0) != 1:
		return
	for place: RegionData in RegionData.ordered() + [Database.region(Run.ENDLESS)]:
		if place.unlock_after == result.region:
			var line := UiStyle.row(column, 14)
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_child(UiStyle.icon(place.icon, 46, place.accent))
			line.add_child(UiStyle.label("새 길이 열렸다:  %s" % place.display_name, UiStyle.HEAD_FONT, 26, place.accent.lightened(0.25)))


## 돌파한 곳이 생겼는데 아직 맹약을 걸어 본 적이 없으면 한 줄로 알려 준다.
func _swear_hint() -> void:
	if result.victory and not result.region in [Run.ENDLESS, Run.DESCENT] and Profile.vow_best.is_empty() and Profile.wins <= 3:
		column.add_child(UiStyle.label("돌파한 던전에는 '심연의 맹약'을 걸 수 있다. 무거울수록 얻는 것이 많다. 야영지의 옛길에서 고른다.", UiStyle.BODY_FONT, 20, Color(0.85, 0.75, 1.0)))


## 거듭 쓰러지면 더 쉬운 길이 있다는 것을 알려 준다.
func _ease() -> void:
	if result.victory or result.region == Run.ENDLESS or result.get("difficulty", 1) == 0:
		return
	var falls := 0
	for entry in Profile.history:
		if entry.victory or entry.wave > 0:
			break
		falls += 1
	if falls >= 2:
		column.add_child(UiStyle.label("야영지의 옛길에서 난이도를 '%s'로 낮출 수 있다. 얻은 것은 그대로 이어진다." % Run.DIFFICULTIES[0].name, UiStyle.BODY_FONT, 20, Color(0.7, 0.85, 1.0)))


## 이번 탐험으로 새로 열린 외형과 끝낸 의뢰.
func _news() -> void:
	result.merge({"looks": [], "goals": [], "cards": []})
	var lines: PackedStringArray = []
	if result.cards:
		var names: Array = result.cards.slice(0, 6).map(CardBook.title)
		lines.append("새로 만난 카드:  " + ", ".join(names) + ("  외 %d장" % (result.cards.size() - 6) if result.cards.size() > 6 else ""))
	if result.looks:
		lines.append("새 외형:  " + ", ".join(result.looks.map(func(id: StringName) -> String: return Database.table("cosmetics")[id].display_name)))
	if result.goals:
		lines.append("의뢰 완료:  " + ", ".join(result.goals.map(func(id: StringName) -> String: return Database.table("achievements")[id].display_name)))
	for line in lines:
		var node := UiStyle.label(line, UiStyle.BODY_FONT, 20, Color(0.6, 0.9, 1.0))
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.custom_minimum_size.x = 820
		column.add_child(node)
