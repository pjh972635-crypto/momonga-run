class_name DrawMenu
extends Modal
## 심연의 뽑기. 혼을 내고 세 장을 편다. 색이 모두 같으면 모두 가진다.
## 고른 장은 가지거나, 걸거나, 그 장만 다시 굴리거나, 맡길 수 있다. 칸이 넘치면 셋을 합친다.

const CLOVER := preload("res://assets/icons/clover.svg")
const DICE := preload("res://assets/icons/dice.svg")
const SOUL := preload("res://assets/icons/soul.svg")
const LUCK_COLOR := Color(0.55, 0.92, 0.6)
const SOUL_COLOR := Color(0.55, 0.8, 1.0)
const ALTAR := preload("res://shaders/fate_altar.gdshader")
const WIDE := 1240.0
const WIDE_TOUCH := 1560.0

enum Page { TABLE, FORGE, RULES, DECK }

var page := Page.TABLE
var cards: Array[FateCard] = []
var picked := -1
## 합칠 재료로 고른 것들.
var chosen: Array[StringName] = []
var primary_button: Button
var _class_data: ClassData
var _player: Player
var _fate: Fortune
var _head: HBoxContainer
var _odds: HBoxContainer
var _stage: HBoxContainer
var _tip: Label
var _acts: HBoxContainer
var _strip: HBoxContainer
var _dealing := false
## 건 장이 떨고 있다. 결과가 나올 때까지는 아무것도 누를 수 없다.
var betting := false
## 시너지가 일곱이라 칸을 좁힌다.
var _tight := false
var _reveal: Tween
var _altar: ShaderMaterial
var _guard := 0.25


func _init() -> void:
	shelters = true
	dim = 0.8


func _fill() -> void:
	_player = get_tree().get_first_node_in_group(&"player")
	_class_data = _player.class_data
	_fate = Run.fortune
	_fate.waiting = false
	_add_altar()
	column.add_theme_constant_override(&"separation", 10)
	column.custom_minimum_size.x = _wide()
	_head = UiStyle.row(column, 20)
	column.add_child(UiStyle.rule())
	_odds = UiStyle.row(column, 10)
	_odds.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(UiStyle.gap(2))
	_stage = UiStyle.row(column, 24)
	_stage.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage.custom_minimum_size.y = FateCard.BOX.y + 22
	_tip = UiStyle.label("", UiStyle.HEAD_FONT, FateCard.font(22), UiStyle.TEXT_DIM)
	column.add_child(_tip)
	_acts = UiStyle.row(column, 14)
	_acts.alignment = BoxContainer.ALIGNMENT_CENTER
	_acts.custom_minimum_size.y = 66
	column.add_child(UiStyle.gap(2))
	_strip = UiStyle.row(column, 10)
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	if _fate.board:
		_lay_cards(true)
	elif _fate.crowded():
		page = Page.FORGE
	_fate.parted.connect(_on_parted)
	refresh()


static func _wide() -> float:
	return WIDE_TOUCH if Controls.touch else WIDE


func _process(delta: float) -> void:
	_guard -= delta


## 뽑는 도중에 동료가 떠나 펴 놓은 장이 바뀌었다. 바뀐 장으로 다시 편다.
func _on_parted() -> void:
	if not cards.is_empty() and not betting:
		if _reveal:
			_reveal.kill()
		_dealing = false
		_lay_cards(true)
	refresh()


# --- 그리기 ---

func refresh() -> void:
	_draw_head()
	_draw_odds()
	if page == Page.FORGE:
		_draw_forge()
	elif page == Page.RULES:
		_draw_rules()
	elif page == Page.DECK:
		_draw_deck()
	elif cards.is_empty():
		_draw_empty()
	_draw_acts()
	_draw_synergies()
	_tint_altar()


func _draw_head() -> void:
	UiStyle.clear(_head)
	var left := UiStyle.row(_head, 8)
	left.custom_minimum_size.x = 300
	left.add_child(UiStyle.icon(SOUL, 34, SOUL_COLOR))
	left.add_child(UiStyle.label(str(_fate.souls), UiStyle.HEAD_FONT, FateCard.font(32), SOUL_COLOR.lightened(0.3)))
	left.add_child(UiStyle.label("혼", UiStyle.BODY_FONT, FateCard.font(18), UiStyle.TEXT_DIM))
	var title := UiStyle.label(["심연의 뽑기", "합성", "뽑기의 규칙", "이번 판의 덱"][page], UiStyle.HEAD_FONT, FateCard.font(42), UiStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(title)
	var right := UiStyle.column(_head, 300, 2)
	var left_over := maxi(_fate.pity - _fate.dry, 0)
	var gold := BoonData.TIER_COLORS[BoonData.Tier.LEGENDARY]
	var words := UiStyle.label("다음 뽑기에 전설 확정!" if left_over == 0 else "늦어도 %d번 뒤 전설" % (left_over + 1), UiStyle.BODY_FONT, FateCard.font(18), gold if left_over <= 3 else gold.lerp(UiStyle.TEXT_DIM, 0.45))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(words)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(0, 16)
	pips.draw.connect(func() -> void:
		for i in _fate.pity:
			OrnateBox._diamond(pips.get_canvas_item(), Vector2(pips.size.x - 10 - (_fate.pity - 1 - i) * 18, 8), 6.0, gold if i < _fate.dry else Color(gold, 0.2)))
	right.add_child(pips)


## 지금 운에서의 확률. 화면에 적힌 것이 그대로 쓰인다.
func _draw_odds() -> void:
	UiStyle.clear(_odds)
	_odds.add_child(UiStyle.icon(CLOVER, 32, LUCK_COLOR))
	_odds.add_child(UiStyle.label("운 %d" % _fate.luck, UiStyle.HEAD_FONT, FateCard.font(25), LUCK_COLOR))
	_odds.add_child(_space(6))
	var now := _fate.odds()
	var next := _fate.odds(1)
	for tier in BoonData.TIER_NAMES.size():
		var tone := BoonData.TIER_COLORS[tier]
		var text := "%s %s%%" % [BoonData.TIER_NAMES[tier], _percent(now[tier])]
		_odds.add_child(UiStyle.label(text, UiStyle.BODY_FONT, FateCard.font(19), tone))
		_odds.add_child(_space(4))
	if _fate.debt > 0:
		_odds.add_child(UiStyle.label("빚 %d" % _fate.debt, UiStyle.HEAD_FONT, FateCard.font(20), UiStyle.BAD))
	if _fate.sells_luck and _fate.luck < Fate.LUCK_MAX:
		var up := UiStyle.chip("운 키우기   %d혼%s" % [_fate.luck_price(), _key("U")], raise_luck, 250 if Controls.touch else 210)
		up.disabled = not _fate.can_raise() or _dealing
		up.tooltip_text = "전설 %s%% → %s%%   신화 %s%% → %s%%\n걸기와 합성 대박도 1%%씩 오른다" % [_percent(now[3]), _percent(next[3]), _percent(now[4]), _percent(next[4])]
		_odds.add_child(up)


static func _percent(value: float) -> String:
	return "%.1f" % value if value < 10.0 else str(roundi(value))


static func _space(width: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size.x = width
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## 합치는 데 드는 수를 말로.
func _many() -> String:
	return "둘" if _fate.merge == 2 else "셋"


static func _key(name: String) -> String:
	return "" if Controls.touch else "   " + name


## 아직 뽑지 않았을 때: 빈 자리 셋과 칸의 사정.
func _draw_empty() -> void:
	UiStyle.clear(_stage)
	for i in _fate.seats:
		var seat := Control.new()
		seat.custom_minimum_size = FateCard.BOX
		seat.draw.connect(func() -> void:
			# 뒤에 겹친 묶음까지 석 장.
			for depth: float in [2.0, 1.0, 0.0]:
				var frame := OrnateBox.make(Color(0.05, 0.042, 0.066, 0.92), Color(UiStyle.GOLD_DIM, 0.75 - 0.22 * depth), 16.0)
				frame.inner = depth == 0.0
				seat.draw_style_box(frame, Rect2(Vector2(depth * 5.0, -depth * 5.0), FateCard.BOX))
			FateCard.draw_eye(seat, UiStyle.GOLD_DIM.lightened(0.12), 0.0))
		_stage.add_child(seat)


## 판 뒤의 원진. 지금 펴진 장 가운데 가장 높은 등급의 색을 띤다.
func _add_altar() -> void:
	var sheet := ColorRect.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_altar = ShaderMaterial.new()
	_altar.shader = ALTAR
	sheet.material = _altar
	sheet.resized.connect(func() -> void: _altar.set_shader_parameter(&"box", sheet.size))
	add_child(sheet)
	move_child(sheet, 1)


func _tint_altar() -> void:
	var best := -1
	if page == Page.TABLE and cards and not _dealing:
		best = _fate.board.map(func(b: BoonData) -> int: return b.tier).max()
	var tone := BoonData.TIER_COLORS[best] if best >= BoonData.Tier.RARE else UiStyle.GOLD_DIM
	_altar.set_shader_parameter(&"tone", tone)
	_altar.set_shader_parameter(&"force", 0.3 + 0.12 * maxi(best - 1, 0))


func _draw_acts() -> void:
	UiStyle.clear(_acts)
	primary_button = null
	_tip.text = ""
	_tip.add_theme_color_override(&"font_color", UiStyle.TEXT_DIM)
	if page == Page.FORGE:
		_forge_acts()
	elif page >= Page.RULES:
		_act("돌아가기", close_forge, true)
		if page == Page.DECK:
			_say("이 판에 섞인 희귀 이상의 카드. 판마다 다르다", UiStyle.TEXT_DIM)
	elif _dealing:
		_tip.text = "%s" % ["화면을 누르면 바로 뒤집힌다" if Controls.touch else "누르면 바로 뒤집힌다"]
	elif cards.is_empty():
		_ready_acts()
	elif _fate.is_jackpot():
		_say("세 장의 색이 같다. 모두 가진다!", cards[0].boon.color())
		_act("모두 가진다", take_all, true)
	else:
		_pick_acts()


func _ready_acts() -> void:
	if _fate.crowded():
		_say("칸이 넘쳤다. %s을 합치거나 하나를 녹여야 뽑을 수 있다" % _many() if _fate.merge else "칸이 넘쳤다. 하나를 녹여야 뽑을 수 있다", UiStyle.BAD)
	elif _fate.free > 0:
		_say("값 없이 뽑을 수 있다  %d번" % _fate.free, UiStyle.GOLD_BRIGHT)
	elif not _fate.can_draw():
		_say("혼이 모자란다. 적을 쓰러뜨리면 모인다", UiStyle.TEXT_DIM)
	else:
		_say(Destiny.TABLE[Run.destiny].name + ":  " + Destiny.TABLE[Run.destiny].gain if Run.destiny else "세 장의 색이 모두 같으면 모두 가진다", UiStyle.TEXT_DIM)
	var pull := _act("뽑기   %s%s" % ["공짜" if _fate.free > 0 else "%d혼" % _fate.price(), _key("1")], draw, true)
	pull.custom_minimum_size.x = 380
	pull.disabled = not _fate.can_draw()
	_act("합성   %d / %d칸%s" % [_fate.used(), _fate.room, _key("F")], open_forge, _fate.crowded())
	_act("덱%s" % _key("J"), open_deck)
	_act("규칙%s" % _key("H"), open_rules)
	_act("닫기" if not _fate.can_draw() else "나중에", close)


func _pick_acts() -> void:
	if picked < 0:
		var pair := _pair_tier()
		if _fate.blind:
			_say("뒤집지 않은 채로 한 장을 고른다", Destiny.TABLE[&"blind"].color)
		elif pair > 0 and _fate.twins:
			_say("%s 두 장이 짝이다. 하나를 고르면 둘 다 가진다" % BoonData.TIER_NAMES[pair], BoonData.TIER_COLORS[pair])
		elif pair >= 0 and _fate.jackpots and _fate.seats >= Fate.CARDS:
			_say("두 장이 %s! 남은 한 장을 다시 굴리면 %s%% 확률로 셋을 모두 가진다" % [BoonData.TIER_NAMES[pair], _percent(_fate.odds()[pair])], BoonData.TIER_COLORS[pair])
		else:
			_say("한 장을 고른다", UiStyle.TEXT_DIM)
		return
	var card := _fate.board[picked]
	_act("%s%s" % ["가진다" if _fate.partners(picked).is_empty() else "함께 가진다", _key(str(picked + 1))], take, true)
	if _fate.can_bet(picked):
		var bet_button := _act("건다  %d%%%s" % [roundi(_fate.bet_chance(picked) * 100.0), _key("G")], bet)
		bet_button.add_theme_color_override(&"font_color", BoonData.TIER_COLORS[card.tier + 1])
		_say("걸면 %d%%로 %s, 아니면 %s" % [roundi(_fate.bet_chance(picked) * 100.0), BoonData.TIER_NAMES[card.tier + 1], _stake(card)], UiStyle.TEXT_DIM)
	if picked < _fate.board.size() - _fate.extra and _fate.seats >= Fate.CARDS:
		var again := _act("다시 굴린다  주사위 %d%s" % [_fate.free_rolls(), _key("R")] if _fate.free_rolls() > 0 else "주사위가 없다", redraw)
		again.disabled = not _fate.can_redraw(picked)
	if _fate.can_keep(picked):
		var gift := Coop.can_gift(card)
		_act("%s  %d%s" % ["넘긴다" if gift else "맡긴다", _fate.keeps, _key("K")], keep)


## 졌을 때 일어나는 일.
func _stake(card: BoonData) -> String:
	if _fate.has(&"f_net"):
		return "절반은 이 장만 남고, 절반은 모두 사라지고 혼 %d" % _fate.shard(card.tier)
	return "%s 사라지고 혼 %d" % ["세 장 모두" if _fate.board.size() > 1 else "이 장도", _fate.shard(card.tier)]


func _say(text: String, color: Color) -> void:
	_tip.text = text
	_tip.add_theme_color_override(&"font_color", color)


func _act(text: String, action: Callable, main := false) -> Button:
	var node := UiStyle.button(text, func() -> void:
		if _guard <= 0.0:
			action.call())
	node.custom_minimum_size = Vector2(maxf(220.0, UiStyle.HEAD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FateCard.font(23)).x + 52.0), 80 if Controls.touch else 64)
	node.add_theme_font_size_override(&"font_size", FateCard.font(23))
	if main:
		UiStyle.primary(node)
		primary_button = node
		_focus.call_deferred()
	_acts.add_child(node)
	return node


func _focus() -> void:
	if is_instance_valid(primary_button) and primary_button.is_inside_tree() and not Controls.touch:
		primary_button.grab_focus()


## 두 장이 같은 색이면 그 등급. 아니면 -1.
func _pair_tier() -> int:
	var fresh := _fate.fresh()
	for i in fresh.size():
		for j in i:
			if fresh[i].tier == fresh[j].tier:
				return fresh[i].tier
	return -1


## 지금 모으는 시너지: 빌드 셋과 융합 셋, 그리고 하나라도 모았으면 운명의 손.
func _draw_synergies() -> void:
	UiStyle.clear(_strip)
	var luck := ClassData.LUCK.count(Run.boons) > 0
	_tight = luck
	for build in _class_data.lines():
		if build != ClassData.LUCK or luck:
			_chip(build.icon, build.display_name, build.count(Run.boons), build.goal(Run.boons), LUCK_COLOR if build == ClassData.LUCK else _class_data.power_color, build.rank(Run.boons) > 0)
	for fusion in FusionData.of(_class_data.id):
		_chip(fusion.icon, fusion.display_name, fusion.progress(Run.boons), FusionData.NEED * 2, fusion.color, fusion.is_awake(Run.boons))


func _chip(icon: Texture2D, title: String, have: int, need: int, color: Color, on: bool) -> void:
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(212 if _tight else 232, 66) if Controls.touch else Vector2(166 if _tight else 184, 58)
	var frame := OrnateBox.make(Color(color.r * 0.16, color.g * 0.16, color.b * 0.18, 0.92) if on else Color(0.05, 0.045, 0.065, 0.85), color if on else UiStyle.GOLD_DIM.darkened(0.25), 8.0)
	frame.halo = 0.8 if on else 0.0
	for side: Side in [SIDE_LEFT, SIDE_RIGHT]:
		frame.set_content_margin(side, 7 if _tight else 10)
	holder.add_theme_stylebox_override(&"panel", frame)
	_strip.add_child(holder)
	var line := UiStyle.row(holder, 8)
	var tone := color.lightened(0.2) if on else color.lerp(UiStyle.TEXT_DIM, 0.35) if have else UiStyle.TEXT_DIM.darkened(0.25)
	line.add_child(UiStyle.icon(icon, 32, tone))
	var box := UiStyle.column(line, 0, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(UiStyle.label(title, UiStyle.HEAD_FONT, FateCard.font(17), tone))
	box.add_child(UiStyle.label("깨어남" if on and have >= need else "%d / %d" % [have, need], UiStyle.BODY_FONT, FateCard.font(14), tone))


# --- 뽑기 ---

func draw() -> void:
	if _dealing or cards or page != Page.TABLE or not _fate.can_draw():
		return
	if not _fate.deal(_player.effects, _class_data.id):
		# 더 얻을 것이 없으면 남은 힘이 몸에 스민다.
		Run.echo_power(1)
		Events.toast.emit("더 뽑을 증강이 없다. 남은 힘이 몸에 스민다", CLOVER, UiStyle.GOLD)
		refresh()
		return
	Sfx.play(&"boon_open", -5.0)
	_lay_cards(false)
	refresh()


func _lay_cards(shown: bool, note := "맡긴 장") -> void:
	UiStyle.clear(_stage)
	cards.clear()
	picked = -1
	var hints := RandomNumberGenerator.new()
	hints.seed = hash([Run.run_seed, _fate.tally.draws, _fate.tally.redraws])
	for i in _fate.board.size():
		var boon := _fate.board[i]
		var spare := i >= _fate.board.size() - _fate.extra
		# 뒷면의 빛은 열에 넷이 한 등급 낮춰 보인다. 뒤집히며 올라가는 맛을 위한 것이고 결과는 이미 정해져 있다.
		var card := FateCard.make(boon, _class_data, 0 if _hidden() else boon.tier - int(hints.randf() < 0.4), note if spare else "")
		card.chosen.connect(pick.bind(i))
		_stage.add_child(card)
		cards.append(card)
	if shown and not _fate.blind:
		for card in cards:
			card.flip(true)
		return
	if shown:
		return
	_dealing = true
	_reveal = create_tween()
	for i in cards.size():
		var body := cards[i].card
		body.modulate.a = 0.0
		body.position.y = 90.0
		var rise := create_tween()
		rise.tween_interval(0.07 * i)
		rise.tween_property(body, "modulate:a", 1.0, 0.1)
		rise.parallel().tween_property(body, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reveal.tween_interval(0.36)
	for i in cards.size() if not _hidden() else 0:
		if i == 2 and _fate.extra < cards.size() - 2 and cards[0].boon.tier == cards[1].boon.tier:
			# 두 장이 같은 색이다. 마지막 장은 뜸을 들인다.
			_reveal.tween_callback(func() -> void:
				Sfx.play(&"heartbeat", -2.0, 0.0)
				cards[2].tremble(0.62))
			_reveal.tween_interval(0.64)
		_reveal.tween_callback(cards[i].flip)
		_reveal.tween_interval(0.24)
	_reveal.tween_interval(0.12)
	_reveal.tween_callback(_revealed)


## 뜸 들이는 것을 건너뛴다.
func hurry() -> void:
	if not _dealing or betting:
		return
	_reveal.kill()
	for card in cards:
		card.card.modulate.a = 1.0
		card.card.position.y = 0.0
		if not _hidden():
			card.flip(true)
	_revealed()


func _revealed() -> void:
	_dealing = false
	var best: int = _fate.board.map(func(b: BoonData) -> int: return b.tier).max()
	if _fate.is_jackpot():
		var tier := cards[0].boon.tier
		FateBurst.pop(self, cards[0].boon.color(), "잭팟!", "%s 셋을 모두 가진다" % BoonData.TIER_NAMES[tier], 0.7 + 0.25 * tier)
		Sfx.play(&"jackpot", 0.0, 0.0)
	elif best == BoonData.Tier.MYTHIC and not _hidden():
		FateBurst.pop(self, BoonData.TIER_COLORS[best], "", "", 0.8)
	refresh()


func pick(index: int) -> void:
	if _dealing:
		hurry()
		return
	if index < 0 or index >= cards.size() or _guard > 0.0 or page != Page.TABLE:
		return
	if _fate.is_jackpot():
		take_all()
		return
	if _hidden():
		_pick_blind(index)
		return
	if picked == index:
		take()
		return
	picked = index
	Sfx.play(&"ui_click", -10.0)
	for i in cards.size():
		cards[i].pick(i == index, true)
	_draw_acts()


## 눈먼 별: 잭팟이 아니면 뒷면인 채로 고른다.
func _hidden() -> bool:
	return _fate.blind and not _fate.is_jackpot()


## 고른 장이 뒤집히고, 놓친 장들도 잠깐 보인다.
func _pick_blind(index: int) -> void:
	picked = index
	_dealing = true
	betting = true
	for i in cards.size():
		cards[i].pick(i == index, true)
		if i != index:
			cards[i].flip.call_deferred()
	cards[index].flip()
	_acts_wait()
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		_dealing = false
		betting = false
		take())


func take() -> void:
	if picked < 0 or _dealing:
		return
	var before := Run.boons.duplicate()
	_fate.take(picked)
	if _fate.mimicked:
		var also := Database.boon(_fate.mimicked)
		Events.toast.emit("흉내쟁이:  %s 다음 뽑기에 따라온다" % UiStyle.particle(also.display_name, "이", "가"), also.icon, also.color())
	_got(before)


func take_all() -> void:
	if _dealing or not _fate.is_jackpot():
		return
	var before := Run.boons.duplicate()
	var spare := _fate.board.slice(_fate.board.size() - _fate.extra)
	_fate.take_all()
	for card in spare:
		_fate.kept.push_front(card.id)
	_got(before)


## 얻은 뒤: 새로 깨어난 시너지를 알리고 빈 판으로 돌아간다.
func _got(before: Dictionary) -> void:
	_announce(before)
	Sfx.play(&"boon_pick", -3.0)
	_clear_table()


func _clear_table() -> void:
	_dealing = false
	betting = false
	cards.clear()
	picked = -1
	UiStyle.clear(_stage)
	refresh()


func _announce(before: Dictionary) -> void:
	for build in _class_data.lines():
		if build.rank(Run.boons) > build.rank(before):
			var title := "시너지" if build.rank(Run.boons) == 1 else "극의"
			Events.toast.emit("%s: %s (%s)" % [title, build.display_name, build.bonus_text(build.rank(Run.boons))], build.icon, _class_data.power_color)
	for fusion in FusionData.of(_class_data.id):
		if fusion.is_awake(Run.boons) and not fusion.is_awake(before):
			Events.toast.emit("융합 시너지: %s" % fusion.display_name, fusion.icon, fusion.color)


func redraw() -> void:
	if picked < 0 or _dealing or not _fate.redraw(picked, _player.effects, _class_data.id):
		return
	var index := picked
	var boon := _fate.board[index]
	picked = -1
	var card := FateCard.make(boon, _class_data, maxi(boon.tier - 1, 0) if randf() < 0.4 else boon.tier)
	card.chosen.connect(pick.bind(index))
	var old := cards[index]
	_stage.add_child(card)
	_stage.move_child(card, old.get_index())
	_stage.remove_child(old)
	old.queue_free()
	cards[index] = card
	for one in cards:
		one.pick(false, false)
	_dealing = true
	_reveal = create_tween()
	var close_call := _pair_tier_without(index) >= 0
	if close_call:
		Sfx.play(&"heartbeat", -2.0, 0.0)
		card.tremble(0.55)
	_reveal.tween_interval(0.57 if close_call else 0.14)
	_reveal.tween_callback(card.flip)
	_reveal.tween_interval(0.36)
	_reveal.tween_callback(_revealed)
	refresh()


func _pair_tier_without(index: int) -> int:
	var rest := _fate.fresh()
	rest.remove_at(index)
	return rest[0].tier if rest.size() == 2 and rest[0].tier == rest[1].tier else -1


func bet() -> void:
	if _dealing or not _fate.can_bet(picked):
		return
	var old := cards[picked]
	var lost := _fate.board[picked]
	var odds := _fate.bet_chance(picked)
	var won := _fate.bet(picked, _player.effects, _class_data.id)
	_dealing = true
	betting = true
	Sfx.play(&"heartbeat", 0.0, 0.0)
	for card in cards:
		if card != old:
			card.shatter()
	old.pick(true, true)
	_acts_wait()
	var wheel := FateWheel.spin(old.card, odds, _fate.cast, BoonData.TIER_COLORS[lost.tier + 1])
	var shake := create_tween()
	shake.tween_method(func(value: float) -> void:
		old.card.rotation = sin(value * 90.0) * 0.012 * (1.0 - value), 0.0, 1.0, FateWheel.SPIN)
	shake.tween_interval(0.22)
	shake.tween_callback(func() -> void:
		wheel.queue_free()
		if won:
			_dealing = false
			betting = false
			var boon := _fate.board[0]
			_lay_cards(true, "걸어서 얻었다")
			FateBurst.pop(self, boon.color(), "성공!", "%s → %s" % [BoonData.TIER_NAMES[lost.tier], BoonData.TIER_NAMES[boon.tier]], 0.5 + 0.2 * boon.tier)
			Sfx.play(&"jackpot" if boon.tier >= BoonData.Tier.LEGENDARY else &"boon_open", -3.0)
			refresh()
		elif _fate.netted:
			_dealing = false
			betting = false
			_lay_cards(true, "그물에 걸렸다")
			Sfx.play(&"block", -3.0)
			Events.toast.emit("%s 그물에 걸려 남았다" % UiStyle.particle(lost.display_name, "이", "가"), Database.boon(&"f_net").icon, UiStyle.GOLD_BRIGHT)
			refresh()
		else:
			old.shatter()
			Sfx.play(&"ice_break", -2.0)
			Events.toast.emit("%s 깨졌다   혼 +%d" % [UiStyle.particle(lost.display_name, "이", "가"), _fate.shard(lost.tier)], SOUL, UiStyle.BAD)
			get_tree().create_timer(0.3).timeout.connect(_clear_table))


func _acts_wait() -> void:
	UiStyle.clear(_acts)
	_say("……", UiStyle.TEXT_DIM)


## 한 장을 남겨 둔다. 둘이면 친구에게 간다.
func keep() -> void:
	if _dealing or not _fate.can_keep(picked):
		return
	var card := _fate.board[picked]
	var gift := Coop.can_gift(card)
	_fate.keep(picked)
	if gift:
		Coop.gift(card.id)
		_fate.tally.gave += 1
		Events.toast.emit("%s 넘겼다" % UiStyle.particle(card.display_name, "을", "를"), card.icon, card.color())
	else:
		_fate.kept.append(card.id)
		Events.toast.emit("%s 맡겼다. 다음 뽑기에 덤으로 나온다" % UiStyle.particle(card.display_name, "을", "를"), card.icon, card.color())
	Sfx.play(&"pickup", -4.0)
	_lay_cards(true)
	refresh()


func raise_luck() -> void:
	if _dealing or not _fate.can_raise():
		return
	_fate.raise_luck()
	Sfx.play(&"upgrade", -4.0)
	FateBurst.pop(self, LUCK_COLOR, "", "", 0.35)
	refresh()


# --- 규칙 ---

func open_rules() -> void:
	if _dealing or cards:
		return
	page = Page.RULES
	refresh()


## 지금 판의 숫자로 적는다. 셈은 모두 Fate에서 가져온다.
func _draw_rules() -> void:
	UiStyle.clear(_stage)
	var view := UiStyle.column(_stage, _wide() - 120.0, 12)
	view.alignment = BoxContainer.ALIGNMENT_CENTER
	var raise := range(BoonData.Tier.MYTHIC).map(func(tier: int) -> String: return "%d%%" % roundi(_fate.raise_chance(tier) * 100.0))
	for line: Array in [
		[SOUL, SOUL_COLOR, "뽑기", "혼을 내고 세 장을 펴서 한 장을 가진다. 뽑을 때마다 값이 %d혼씩 오른다." % roundi(_fate.step * _fate.rate)],
		[BoonData.TIER_COLORS[2], BoonData.TIER_COLORS[2], "잭팟", "세 장의 색이 모두 같으면 셋을 다 가진다."],
		[DICE, UiStyle.TEXT, "다시 굴린다", "주사위 하나로 고른 한 장만 바꾼다. 주사위는 주사위의 문에서 얻는다."],
		[BoonData.TIER_COLORS[4], BoonData.TIER_COLORS[4], "걸기", "한 등급 위로 올린다. 지면 세 장이 모두 사라진다. 지금 확률은 일반부터 %s." % ", ".join(raise)],
		[CLOVER, LUCK_COLOR, "운", "높을수록 희귀, 전설, 신화가 자주 나온다. 걸기와 합성의 대박도 1%씩 오른다."],
		[BoonData.TIER_COLORS[3], BoonData.TIER_COLORS[3], "천장", "전설 없이 %d번을 뽑으면 다음 뽑기에 전설 이상이 한 장 나온다." % _fate.pity],
		[BoonData.TIER_COLORS[1], BoonData.TIER_COLORS[1], "합성", "증강은 %d칸까지 담는다. 같은 등급 %s을 합치면 한 등급 위 하나가 된다." % [_fate.room, _many()]],
		[UiStyle.GOLD, UiStyle.GOLD_BRIGHT, "맡기기", "판마다 세 번. 다음 뽑기에 덤으로 나온다. 둘이면 친구에게 넘어간다."]]:
		var row := UiStyle.row(view, 16)
		if line[0] is Texture2D:
			row.add_child(UiStyle.icon(line[0], 36, line[1]))
		else:
			var gem := Control.new()
			gem.custom_minimum_size = Vector2(36, 36)
			gem.draw.connect(func() -> void: OrnateBox._diamond(gem.get_canvas_item(), gem.size * 0.5, 13.0, line[0]))
			row.add_child(gem)
		var name_label := UiStyle.label(line[2], UiStyle.HEAD_FONT, FateCard.font(23), (line[1] as Color).lightened(0.2))
		name_label.custom_minimum_size.x = 190.0 if Controls.touch else 150.0
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(name_label)
		var words := UiStyle.text(line[3], UiStyle.TEXT, FateCard.font(19))
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(words)


func open_deck() -> void:
	if _dealing or cards:
		return
	page = Page.DECK
	refresh()


## 이번 판에 섞인 신화와 전설과 희귀. 가진 것은 밝고, 더 가질 수 없는 것은 어둡다. 누르면 아래에 설명이 나온다.
func _draw_deck() -> void:
	UiStyle.clear(_stage)
	var view := UiStyle.column(_stage, _wide(), 13)
	view.alignment = BoxContainer.ALIGNMENT_CENTER
	view.custom_minimum_size.y = FateCard.BOX.y
	for tier: int in [BoonData.Tier.MYTHIC, BoonData.Tier.LEGENDARY, BoonData.Tier.RARE]:
		var row := UiStyle.row(view, 12)
		var name_label := UiStyle.label(BoonData.TIER_NAMES[tier], UiStyle.HEAD_FONT, FateCard.font(23), BoonData.TIER_COLORS[tier])
		name_label.custom_minimum_size.x = 70
		row.add_child(name_label)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override(&"h_separation", 7)
		flow.add_theme_constant_override(&"v_separation", 7)
		row.add_child(flow)
		for boon in Deck.of(tier, _class_data.id):
			flow.add_child(_deck_chip(boon))
		if tier > BoonData.Tier.RARE:
			view.add_child(UiStyle.rule(0.0, BoonData.TIER_COLORS[tier].darkened(0.4)))


func _deck_chip(boon: BoonData) -> Button:
	var have: int = Run.boons.get(boon.id, 0)
	var chip := UiStyle.chip(boon.display_name, func() -> void: _say("%s:  %s" % [boon.display_name, FateCard.words(boon).replace("\n", ", ")], boon.color().lightened(0.25)))
	chip.icon = boon.icon
	chip.expand_icon = false
	chip.add_theme_constant_override(&"icon_max_width", 30)
	chip.add_theme_constant_override(&"h_separation", 7)
	var tone := boon.color().lightened(0.2) if have else boon.color().lerp(UiStyle.TEXT_DIM, 0.35)
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_focus_color"]:
		chip.add_theme_color_override(state, tone)
	chip.add_theme_color_override(&"font_color", tone)
	UiStyle.paint(chip, Color(boon.color(), 0.2) if have else Color(0.05, 0.045, 0.065, 0.9), boon.color() if have else boon.color().darkened(0.6))
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var box: StyleBox = chip.get_theme_stylebox(state)
		box.content_margin_left = 10
		box.content_margin_right = 12
	return chip


# --- 합성 ---

func open_forge() -> void:
	if _dealing or cards:
		return
	page = Page.FORGE
	chosen.clear()
	refresh()


func close_forge() -> void:
	page = Page.TABLE
	chosen.clear()
	refresh()


func _draw_forge() -> void:
	UiStyle.clear(_stage)
	var view := UiStyle.scroll(_stage, Vector2(_wide(), FateCard.BOX.y + 14))
	if Run.boons.is_empty():
		view.add_child(UiStyle.gap(150))
		view.add_child(UiStyle.label("아직 얻은 증강이 없다", UiStyle.HEAD_FONT, FateCard.font(24), UiStyle.TEXT_DIM))
		return
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 10)
	view.add_child(grid)
	var ids: Array[StringName] = []
	ids.assign(Run.boons.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var one := Database.boon(a)
		var two := Database.boon(b)
		return one.tier > two.tier if one.tier != two.tier else one.display_name < two.display_name)
	for id in ids:
		for i in Run.boons[id]:
			grid.add_child(_tile(id, i))


func _tile(id: StringName, index: int) -> Button:
	var boon := Database.boon(id)
	var on := index < chosen.count(id)
	var locked := chosen.size() > 0 and not on and (boon.tier != Database.boon(chosen[0]).tier or chosen.size() >= _fate.merge)
	var tone := boon.color()
	var tile := UiStyle.button("", toggle.bind(id, index))
	tile.custom_minimum_size = Vector2(380, 104) if Controls.touch else Vector2(300, 92)
	UiStyle.paint(tile, Color(tone.r * 0.1, tone.g * 0.1, tone.b * 0.12, 0.96).lerp(tone, 0.22 if on else 0.0), tone.darkened(0.05 if on else 0.45), 9.0)
	(tile.get_theme_stylebox(&"normal") as OrnateBox).halo = 1.0 if on else 0.0
	tile.modulate.a = 0.45 if locked else 1.0
	var line := UiStyle.row(tile, 10)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(UiStyle.icon(boon.icon, 46, tone.lightened(0.15)))
	var box := UiStyle.column(line, 0, 1)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := UiStyle.label(boon.display_name, UiStyle.HEAD_FONT, FateCard.font(19), tone.lightened(0.3))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(name_label)
	var note := UiStyle.label(FateCard.words(boon).replace("\n", "  "), UiStyle.BODY_FONT, FateCard.font(14), UiStyle.TEXT_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.max_lines_visible = 2
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(note)
	return tile


func toggle(id: StringName, index := 0) -> void:
	if index < chosen.count(id):
		chosen.erase(id)
	elif chosen.size() < _fate.merge and (chosen.is_empty() or Database.boon(chosen[0]).tier == Database.boon(id).tier):
		chosen.append(id)
	else:
		# 다른 등급을 누르면 그것부터 새로 고른다.
		chosen.clear()
		chosen.append(id)
	refresh()


func suggest() -> void:
	chosen = Fate.suggest(Run.boons, _class_data.lines(), FusionData.of(_class_data.id), BoonData.Tier.LEGENDARY, _fate.merge) if _fate.merge else ([] as Array[StringName])
	if chosen.is_empty():
		Events.toast.emit("합칠 수 있는 %s이 없다" % _many(), null, UiStyle.TEXT_DIM)
	refresh()


func _forge_acts() -> void:
	if _fate.crowded():
		_say("칸 %d / %d   넘친 만큼 비워야 뽑을 수 있다" % [_fate.used(), _fate.room], UiStyle.BAD)
	else:
		_say("같은 등급 %s을 합쳐 한 등급 위 하나를 만든다. 재료의 계열을 따라간다   칸 %d / %d" % [_many(), _fate.used(), _fate.room] if _fate.merge else "이 운명에는 합성이 없다. 하나를 골라 녹일 수 있다   칸 %d / %d" % [_fate.used(), _fate.room], UiStyle.TEXT_DIM)
	if _fate.can_forge(chosen):
		var tier := Database.boon(chosen[0]).tier + 1
		if tier < BoonData.Tier.MYTHIC:
			_say("%s   대박 %d%%로 %s" % [BoonData.TIER_NAMES[tier], roundi(_fate.leap_chance() * 100.0), BoonData.TIER_NAMES[tier + 1]], BoonData.TIER_COLORS[tier])
		_act("합친다%s" % _key("Enter"), forge, true)
	else:
		if _fate.merge:
			_act("알아서 고르기%s" % _key("F"), suggest, chosen.is_empty())
	if chosen.size() == 1:
		_act("녹인다  +%d혼" % Fate.WORTH[Database.boon(chosen[0]).tier], melt)
	_act("돌아가기", close_forge)


func forge() -> void:
	if not _fate.can_forge(chosen):
		return
	var before := Run.boons.duplicate()
	var from := Database.boon(chosen[0]).tier
	var made := _fate.forge(chosen, _class_data.id)
	chosen.clear()
	if _fate.spared:
		Events.toast.emit("아껴 쓴 재료:  %s 남았다" % UiStyle.particle(Database.boon(_fate.spared).display_name, "이", "가"), Database.boon(&"f_recycle").icon, UiStyle.GOLD_BRIGHT)
	if made:
		var leap := made.tier > from + 1
		FateBurst.pop(self, made.color(), "대박!" if leap else made.display_name, "%s  %s" % [BoonData.TIER_NAMES[made.tier], made.display_name] if leap else BoonData.TIER_NAMES[made.tier], 0.45 + 0.2 * made.tier)
		Sfx.play(&"jackpot" if leap or made.tier >= BoonData.Tier.LEGENDARY else &"upgrade", -3.0)
		_announce(before)
	refresh()


func melt() -> void:
	if chosen.size() != 1:
		return
	var worth := _fate.melt(chosen[0])
	chosen.clear()
	Sfx.play(&"pickup", -4.0)
	Events.toast.emit("혼 +%d" % worth, SOUL, SOUL_COLOR)
	refresh()


# --- 닫기와 키 ---

func back() -> void:
	if page != Page.TABLE:
		close_forge()
	else:
		close()


## 뽑을 것이 남았어도 나중에 할 수 있다. 다음 싸움이 끝나면 다시 묻는다.
func close() -> void:
	if _dealing:
		hurry()
		return
	_fate.waiting = true
	super()


func _gui_input(event: InputEvent) -> void:
	if _dealing and (event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed):
		accept_event()
		hurry()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo or _guard > 0.0:
		return
	var key: Key = event.physical_keycode
	var index := int(key) - KEY_1
	if key == KEY_U:
		raise_luck()
	elif page == Page.FORGE:
		match key:
			KEY_F: suggest()
			KEY_ENTER: forge()
			_: return
	elif page >= Page.RULES:
		if key in [KEY_ENTER, KEY_H, KEY_J]:
			close_forge()
		else:
			return
	elif index >= 0 and index < 4:
		if cards:
			pick(index)
		elif index == 0:
			draw()
	else:
		match key:
			KEY_R: redraw()
			KEY_G: bet()
			KEY_K: keep()
			KEY_F: open_forge()
			KEY_H: open_rules()
			KEY_J: open_deck()
			_: return
	get_viewport().set_input_as_handled()
