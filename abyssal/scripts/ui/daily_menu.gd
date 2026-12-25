class_name DailyMenu
extends Modal
## 오늘의 판: 오늘은 어떤 직업, 어떤 운명, 어떤 밤인지 보여 주고, 지난 이레의 기록과 결과 복사를 둔다.

signal chosen()

const CARD := Vector2(380, 470)
const WEEK := 7

var day := ""
var _share: Button


func _init() -> void:
	dim = 0.88


func _fill() -> void:
	Daily.tidy()
	day = Daily.today()
	var big := Controls.touch
	var mine := Daily.record(day)
	var page := Bookmark.read(true)
	var head := UiStyle.row(column, 22)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiStyle.label("오늘의 판", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	head.add_child(UiStyle.label(Daily.title_of(day), UiStyle.HEAD_FONT, 30, UiStyle.TEXT))
	column.add_child(UiStyle.label("오늘은 누구나 같은 길, 같은 문, 같은 카드를 만난다. 모두 처음 장비로 겨룬다", UiStyle.BODY_FONT, 24 if big else 20, UiStyle.TEXT_DIM.lightened(0.15)))
	var three := UiStyle.row(column, 20)
	three.alignment = BoxContainer.ALIGNMENT_CENTER
	_who(three)
	var fate := DestinyMenu.face(Daily.destiny_of(day), Callable())
	fate.custom_minimum_size = CARD
	fate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fate.focus_mode = Control.FOCUS_NONE
	three.add_child(fate)
	_night(three)
	_week(column)
	if mine:
		var done := UiStyle.row(column, 24)
		done.alignment = BoxContainer.ALIGNMENT_CENTER
		done.add_child(UiStyle.label("오늘의 기록   " + ("끝까지  %d분 %02d초" % [mine.time / 60, mine.time % 60] if mine.won else "%d걸음" % mine.step), UiStyle.HEAD_FONT, 25, UiStyle.GOLD_BRIGHT))
		done.add_child(TrailStrip.create(mine.trail, not mine.won, 620.0, 26.0))
	var buttons := UiStyle.row(column, 18)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := UiStyle.button("이어서 내려간다  (%d걸음)" % (page.wave + int(not page.at_doors)) if page else "한 번 더 내려간다" if mine else "내려간다", leave)
	go.name = "Go"
	if mine:
		_share = UiStyle.primary(UiStyle.button("결과 복사", _copy))
		buttons.add_child(_share)
	buttons.add_child(go if mine else UiStyle.primary(go))
	buttons.add_child(UiStyle.button("돌아가기", close))
	(_share if mine else go).grab_focus.call_deferred()
	column.add_child(UiStyle.label("기록은 그날의 첫 판만 남는다" if mine else "아직 열지 않은 카드도 나온다. 기록은 첫 판만 남는다", UiStyle.BODY_FONT, 23 if big else 18, UiStyle.TEXT_DIM))


func _who(row: Control) -> void:
	var data := Database.player_class(Daily.class_of(day))
	var card := UiStyle.card(row, CARD, data.power_color.darkened(0.35))
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	var model := ModelPreview.create(Vector2(CARD.x - 60, CARD.y - 218))
	card.add_child(model)
	model.present(data, Profile.loadouts.get(String(data.id), Profile.start_kit(data.id)), Profile.looks_of(data.id))
	model.stand_near()
	card.add_child(UiStyle.label(data.display_name, UiStyle.HEAD_FONT, 36, data.power_color.lightened(0.35)))
	card.add_child(UiStyle.rule(180, data.power_color))
	# 처음 잡아 보는 직업일 수 있다. 무엇을 쓰는지는 알고 내려간다.
	var kit := UiStyle.row(card, 6)
	kit.alignment = BoxContainer.ALIGNMENT_CENTER
	for skill in data.skills:
		var cell := UiStyle.column(kit, 84, 2)
		cell.add_child(UiStyle.icon(skill.icon, 42, data.power_color.lightened(0.3)))
		var title := UiStyle.label(skill.display_name, UiStyle.BODY_FONT, FateCard.font(14), UiStyle.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size.x = 84
		cell.add_child(title)


func _night(row: Control) -> void:
	var on := Daily.night_of(day)
	var tone := NightMoon.tone(on)
	var card := UiStyle.card(row, CARD, tone.darkened(0.45))
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	var moon := NightMoon.create(on, 150)
	moon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(moon)
	card.add_child(UiStyle.label(Night.title(on), UiStyle.HEAD_FONT, 36, tone.lightened(0.2)))
	card.add_child(UiStyle.rule(180, tone))
	if on == 0:
		card.add_child(UiStyle.label("더해지는 것이 없다", UiStyle.BODY_FONT, FateCard.font(20), UiStyle.TEXT))
	for i in on:
		var one: Dictionary = Night.TABLE[i]
		card.add_child(UiStyle.label(one.name, UiStyle.BODY_FONT, FateCard.font(19), UiStyle.GOLD_BRIGHT if Night.is_rule(i + 1) else UiStyle.TEXT))


## 지난 이레. 하루도 거르지 않으면 이어진 날이 는다.
func _week(board: Control) -> void:
	var row := UiStyle.row(board, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var number := Daily.count_of(day)
	for back in range(WEEK - 1, -1, -1):
		var date := Time.get_date_string_from_unix_time((number - back) * Daily.DAY)
		var one := Daily.record(date)
		var now := back == 0
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(96, 62)
		cell.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.16, 0.13, 0.05, 0.95) if one.get("won", 0) else Color(0.09, 0.09, 0.13, 0.95) if one else Color(0.04, 0.04, 0.06, 0.8), UiStyle.GOLD_BRIGHT if now else UiStyle.GOLD_DIM if one else Color(0.2, 0.19, 0.25)))
		row.add_child(cell)
		var box := UiStyle.column(cell, 0, 0)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(UiStyle.label("오늘" if now else Daily.WEEKDAYS[Daily.weekday_of(date)], UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM.lightened(0.1)))
		box.add_child(UiStyle.label("끝" if one.get("won", 0) else str(one.step) if one else "·", UiStyle.HEAD_FONT, 23, UiStyle.GOLD_BRIGHT if one.get("won", 0) else UiStyle.TEXT))
	var days := Daily.streak()
	var note := UiStyle.label("%d일째 이어짐" % days if days > 1 else "", UiStyle.HEAD_FONT, 22, UiStyle.GOLD)
	if days > 1:
		row.add_child(note)


func _copy() -> void:
	copy(day)
	_share.text = "복사했다"


## 결과를 글로 옮긴다. 휴대폰의 웹에서는 보내기 창을 띄우고, 복사가 막힌 곳에서는 글을 펴 보인다.
static func copy(of: String) -> void:
	var text := Daily.share(of)
	Sfx.play(&"upgrade", -6.0)
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return
	JavaScriptBridge.eval("(function(){const t=%s;if(navigator.share&&/Android|iPhone|iPad/i.test(navigator.userAgent)){navigator.share({text:t}).catch(()=>{});}else if(navigator.clipboard){navigator.clipboard.writeText(t).catch(()=>prompt('오늘의 판',t));}else{prompt('오늘의 판',t);}})()" % JSON.stringify(text), true)


func leave() -> void:
	Daily.start()
	close()
	chosen.emit()
