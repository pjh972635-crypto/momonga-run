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
	column.add_child(UiStyle.label(Database.region(result.region).result_title if victory else "%s에서 쓰러졌다" % _where(result.wave + 1) if result.region == Run.DESCENT else "심연 %d층에서 쓰러졌다" % EndlessStage.floor_of(result.wave + 1) if result.region == Run.ENDLESS else "심연에 삼켜졌다", UiStyle.HEAD_FONT, 44 if Controls.touch else 56, UiStyle.GOLD if victory else Color(0.8, 0.17, 0.16)))
	if result.region == Run.DESCENT:
		_descent_line()
	elif result.wave > 0 or result.region == Run.ENDLESS:
		column.add_child(UiStyle.label("물결 %d 돌파" % result.wave + ("   새로운 기록!" if result.record else "   최고 %d" % Profile.best_wave(Profile.class_id)), UiStyle.HEAD_FONT, 34, UiStyle.GOLD_BRIGHT if result.record else UiStyle.TEXT))
	if result.region == Run.DESCENT:
		_tell_run()
	else:
		_tell_trip()
		_news(column, 820.0)
	_guide()
	_swear_hint()
	_ease()
	var buttons := UiStyle.row(column, 18)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	Coop.went("result")
	var back := UiStyle.button("야영지로 귀환", Router.go.bind(Router.HUB))
	# 이어지는 한 판은 바로 다시 내려가는 것이 먼저다.
	if result.get("daily", ""):
		var share := UiStyle.primary(UiStyle.button("결과 복사", func() -> void: pass))
		share.pressed.connect(func() -> void:
			DailyMenu.copy(result.daily)
			share.text = "복사했다")
		buttons.add_child(share)
		buttons.add_child(back)
		share.grab_focus.call_deferred()
		return
	if result.region == Run.DESCENT and not Coop.is_linked():
		var again := UiStyle.primary(UiStyle.button("%s으로 내려가기" % Night.title(result.opened) if result.opened else "다시 내려가기", _again))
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
	if result.get("daily", ""):
		text = "오늘의 판  %s   %d걸음   %s" % [Daily.title_of(result.daily), result.wave, "오늘의 기록이 되었다" if result.official else "오늘의 기록은 첫 판의 %d걸음" % Daily.record(result.daily).step]
		if Daily.streak(result.daily) > 1:
			text += "   %d일째 이어짐" % Daily.streak(result.daily)
	var line := UiStyle.row(column, 30)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	if result.night or result.difficulty == 0:
		var on: int = Night.STORY if result.difficulty == 0 else result.night
		var night := UiStyle.row(line, 8)
		night.add_child(NightMoon.create(on, 44))
		night.add_child(UiStyle.label(Night.title(on), UiStyle.HEAD_FONT, 26, NightMoon.tone(on).lightened(0.15)))
	line.add_child(UiStyle.label(text, UiStyle.HEAD_FONT, 30, UiStyle.GOLD_BRIGHT if result.record else UiStyle.TEXT))
	if result.destiny:
		var fate: Dictionary = Destiny.TABLE[result.destiny]
		line.add_child(UiStyle.label("운명  ·  " + fate.name, UiStyle.HEAD_FONT, 24, Color(fate.color).lightened(0.2)))
	if not result.victory and result.stats.get("slayer", ""):
		line.add_child(UiStyle.label(result.stats.slayer + " 쓰러졌다", UiStyle.HEAD_FONT, 24, Color(1.0, 0.55, 0.5)))
	if result.opened:
		var next := UiStyle.row(column, 10)
		next.alignment = BoxContainer.ALIGNMENT_CENTER
		next.add_child(NightMoon.create(result.opened, 40))
		next.add_child(UiStyle.label("%s이 열렸다   %s" % [Night.title(result.opened), Night.TABLE[result.opened - 1].text], UiStyle.HEAD_FONT, 24, NightMoon.tone(result.opened).lightened(0.2)))


## 지역 하나나 끝없는 심연을 다녀온 표.
func _tell_trip() -> void:
	var victory: bool = result.victory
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
		("돌파한 물결" if result.region == Run.ENDLESS else "돌파한 방"): "%d / %d" % [stats.rooms, stats.rooms_total],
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
	if result.get("vow", 0) > 0:
		var kept: bool = result.vow_shards > 0
		board.add_child(UiStyle.label("맹약의 무게 %d   %s" % [result.vow, "지켜 냈다    조각 +%d" % result.vow_shards if kept else "다음에는 지켜 낼 것이다"], UiStyle.HEAD_FONT, 22, UiStyle.GOLD_BRIGHT if kept else UiStyle.TEXT_DIM))
	_stock(board)
	if result.loot:
		board.add_child(UiStyle.rule())
		_loot(board)


func _stock(board: Control) -> void:
	if result.get("materials"):
		var stock := UiStyle.row(board, 24)
		stock.alignment = BoxContainer.ALIGNMENT_CENTER
		for id: String in result.materials:
			var kind: MaterialData = Database.table("materials")[StringName(id)]
			var cell := UiStyle.row(stock, 6)
			cell.add_child(UiStyle.icon(kind.icon, 28, kind.color))
			cell.add_child(UiStyle.label("%s +%d" % [kind.display_name, result.materials[id]], UiStyle.BODY_FONT, 19, kind.color.lightened(0.3)))


func _loot(board: Control) -> void:
	if result.loot:
		var items := HFlowContainer.new()
		items.custom_minimum_size.x = 400
		items.alignment = FlowContainer.ALIGNMENT_CENTER
		for item: Dictionary in result.loot:
			var button := ItemButton.create(item)
			button.tooltip_text = "%s (%s)\n%s" % [ItemFactory.title(item), ItemFactory.RARITY_NAMES[item.rarity], "\n".join(ItemFactory.describe(item))]
			items.add_child(button)
		board.add_child(items)


## 휴대폰은 옆으로 길고 아래로 짧다. 넓게 펴서 글씨가 줄어들지 않게 한다.
var pane := Vector2(748 if Controls.touch else 560, 0)
const ORIGINS := {
	"combo": ["기본 공격", Color(0.86, 0.84, 0.78)],
	"skill": ["스킬", Color(0.5, 0.76, 1.0)],
	"card": ["카드", Color(1.0, 0.72, 0.3)],
	"status": ["불·독·피", Color(0.55, 0.82, 0.42)],
	"other": ["그 밖", Color(0.62, 0.5, 0.78)],
}


## 이어지는 한 판: 왼쪽에는 손에 쥐었던 것, 오른쪽에는 어떤 판이었는지.
func _tell_run() -> void:
	column.add_child(UiStyle.rule())
	var both := UiStyle.row(column, 20)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	var border: Color = UiStyle.GOLD_DIM if result.victory else Color(0.45, 0.14, 0.14)
	var left := UiStyle.card(both, pane, border)
	left.add_child(UiStyle.heading("이번 판의 손"))
	if result.boons:
		_hand(left)
	else:
		left.add_child(UiStyle.label("한 장도 뽑지 못했다", UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM))
	left.add_child(UiStyle.rule())
	_loot(left)
	_stock(left)
	_open_up(left, pane.x - 50.0)
	var right := UiStyle.card(both, pane, border)
	right.add_child(UiStyle.heading("어떤 판이었나"))
	var trail: Array = result.stats.get("trail", [])
	if trail:
		var both_ends := UiStyle.row(right, 14)
		both_ends.alignment = BoxContainer.ALIGNMENT_CENTER
		both_ends.add_child(TrailStrip.create(trail, not result.victory, pane.x - 60.0))
	_shares(right)
	var told: BoxContainer = UiStyle.row(right, 40) if Controls.touch else UiStyle.column(right, 0, 14)
	told.alignment = BoxContainer.ALIGNMENT_CENTER
	_best(told)
	_moment(told)
	right.add_child(UiStyle.rule())
	var grid := GridContainer.new()
	grid.columns = 8 if Controls.touch else 4
	grid.add_theme_constant_override(&"h_separation", 22 if Controls.touch else 26)
	grid.add_theme_constant_override(&"v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(grid)
	var stats: Dictionary = result.stats
	var luck: Dictionary = result.fortune
	# 문에 건 내기가 있었으면 최고 피해 대신 그 셈을 보인다. 칸은 늘리지 않는다.
	var bets: int = stats.get("wagers", 0)
	var last := ["문의 내기", "%d승 %d패" % [stats.get("wagers_won", 0), bets - int(stats.get("wagers_won", 0))]] if bets else ["최고 피해", str(roundi(stats.best_hit))]
	for pair: Array in [
		["시간", "%d분 %02d초" % [int(stats.time) / 60, int(stats.time) % 60]], ["처치", str(stats.kills)],
		["뽑기", "%d번" % luck.draws], ["잭팟", "%d번" % luck.jackpots],
		["걸기", "%d승 %d패" % [luck.bets_won, luck.bets - luck.bets_won]], ["합성", "%d번" % luck.forges],
		last, ["금화", "+%d" % result.gold_kept]]:
		var name_label := UiStyle.label(pair[0], UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(name_label)
		var value := UiStyle.label(pair[1], UiStyle.HEAD_FONT, 22)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size.x = 96 if Controls.touch else 110
		grid.add_child(value)
	if result.get("cards") or result.get("looks") or result.get("goals"):
		right.add_child(UiStyle.rule())
	_news(right, pane.x - 50.0)


## 손에 쥐었던 카드. 높은 등급부터.
func _hand(board: Control) -> void:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = pane.x - 50.0
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override(&"h_separation", 7)
	flow.add_theme_constant_override(&"v_separation", 7)
	var ids: Array = result.boons.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Database.boon(a).tier > Database.boon(b).tier)
	for id: StringName in ids:
		var boon := Database.boon(id)
		var tone := BoonData.TIER_COLORS[boon.tier]
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(tone.r * 0.12, tone.g * 0.12, tone.b * 0.14, 0.95), tone.darkened(0.2)))
		cell.tooltip_text = "%s%s\n%s" % [boon.display_name, " x%d" % result.boons[id] if result.boons[id] > 1 else "", FateCard.words(boon)]
		cell.add_child(UiStyle.icon(boon.icon, 38, tone.lightened(0.25)))
		flow.add_child(cell)
	board.add_child(flow)


## 피해의 몫: 막대 하나를 온 곳마다 나누어 칠한다.
func _shares(board: Control) -> void:
	var share: Dictionary = result.stats.get("share", {})
	var total := 0.0
	for key: String in share:
		total += share[key]
	if total <= 0.0:
		return
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(pane.x - 60.0, 22)
	strip.draw.connect(func() -> void:
		var x := 0.0
		for key: String in ORIGINS:
			var wide: float = strip.size.x * share.get(key, 0.0) / total
			strip.draw_rect(Rect2(x, 0, wide, 22), Color(ORIGINS[key][1]).darkened(0.18))
			strip.draw_rect(Rect2(x, 0, wide, 7), Color(ORIGINS[key][1]))
			x += wide
		strip.draw_rect(Rect2(Vector2.ZERO, strip.size), UiStyle.GOLD_DIM, false, 2.0))
	board.add_child(strip)
	var names := UiStyle.row(board, 20)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	for key: String in ORIGINS:
		if share.get(key, 0.0) / total >= 0.005:
			names.add_child(UiStyle.label("%s %d%%" % [ORIGINS[key][0], roundi(share[key] * 100.0 / total)], UiStyle.BODY_FONT, 19, ORIGINS[key][1]))


func _best(board: Control) -> void:
	var total: float = result.stats.get("share", {}).values().reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	var cards: Dictionary = result.stats.get("cards", {})
	if total <= 0.0:
		return
	var best := ""
	for id: String in cards:
		if not best or cards[id] > cards[best]:
			best = id
	if best.begins_with(CardBook.FUSION):
		var fusion: FusionData = Database.table("fusions")[StringName(best.trim_prefix(CardBook.FUSION))]
		_line(board, fusion.icon, fusion.color, "가장 많이 때린 융합", "%s  %d%%" % [fusion.display_name, roundi(cards[best] * 100.0 / total)])
	elif best:
		var boon := Database.boon(StringName(best))
		_line(board, boon.icon, boon.color(), "가장 많이 때린 카드", "%s  %d%%" % [boon.display_name, roundi(cards[best] * 100.0 / total)])


func _moment(board: Control) -> void:
	if result.fortune.get("moment", ""):
		_line(board, preload("res://assets/icons/dice.svg"), BoonData.TIER_COLORS[int(result.fortune.moment_tier)], "이번 판의 한 장면", result.fortune.moment)


func _line(board: Control, picture: Texture2D, tone: Color, head: String, text: String) -> void:
	var row := UiStyle.row(board, 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UiStyle.icon(picture, 34, tone.lightened(0.2)))
	var both := UiStyle.column(row, 0, 0)
	for pair: Array in [[head, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM], [text, UiStyle.HEAD_FONT, 22, tone.lightened(0.3)]]:
		var label := UiStyle.label(pair[0], pair[1], pair[2], pair[3])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		both.add_child(label)


## 이긴 자리에서는 바로 다음 밤으로 내려간다.
func _again() -> void:
	if result.opened:
		Profile.night = result.opened
		Profile.save()
	Router.go(Router.DESCENT)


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
	if result.region == Run.DESCENT:
		for entry in Profile.history:
			if entry.region != String(Run.DESCENT) or entry.victory:
				break
			falls += 1
		if falls >= 3:
			column.add_child(UiStyle.label("떠나기 전에 %s'이야기'를 고를 수 있다. 얻은 것은 그대로 이어진다." % ("더 얕은 밤이나 " if result.night else ""), UiStyle.BODY_FONT, 20, Color(0.7, 0.85, 1.0)))
		return
	for entry in Profile.history:
		if entry.victory or entry.wave > 0:
			break
		falls += 1
	if falls >= 2:
		column.add_child(UiStyle.label("야영지의 옛길에서 난이도를 '%s'로 낮출 수 있다. 얻은 것은 그대로 이어진다." % Run.DIFFICULTIES[0].name, UiStyle.BODY_FONT, 20, Color(0.7, 0.85, 1.0)))


## 이번 판으로 열린 운명과 카드. 남는 자리에는 가장 가까워진 것을 적는다.
func _open_up(board: Control, wide: float) -> void:
	var opened: Array = result.get("unsealed", [])
	var near := Unlocks.nearest(maxi(0, 2 - opened.size()), Profile.class_id)
	if opened or near:
		board.add_child(UiStyle.rule())
	for id: StringName in opened.slice(0, 3):
		board.add_child(UnlockRow.make(id, wide))
	if opened.size() > 3:
		board.add_child(UiStyle.label("그리고 " + ", ".join(opened.slice(3).map(Unlocks.title)), UiStyle.BODY_FONT, 18, UiStyle.GOLD))
	for id in near:
		board.add_child(UnlockRow.make(id, wide))
	if opened:
		get_tree().create_timer(0.5).timeout.connect(Sfx.play.bind(&"achievement", -6.0))


## 이번 탐험으로 새로 열린 외형과 끝낸 의뢰.
func _news(board: Control, wide: float) -> void:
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
		node.custom_minimum_size.x = wide
		board.add_child(node)
