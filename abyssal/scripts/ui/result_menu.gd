class_name ResultMenu
extends Modal
## 탐험 정산 화면. 승리/사망 모두 거점으로 돌아간다.

var result: Dictionary


func _init() -> void:
	dismissible = false
	pauses = false
	dim = 0.78


func _fill() -> void:
	var victory: bool = result.victory
	column.add_child(UiStyle.label(Database.region(result.region).result_title if victory else "심연에 삼켜졌다", UiStyle.HEAD_FONT, 66, UiStyle.GOLD if victory else Color(0.8, 0.17, 0.16)))
	var lost: int = result.gold_found - result.gold_kept
	column.add_child(UiStyle.label("모든 전리품을 가지고 돌아간다." if victory else "금화 %d을 잃었지만 장비는 남았다." % lost, UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(12))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 60)
	grid.add_theme_constant_override(&"v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var stats: Dictionary = result.stats
	var rows := {
		"탐험 시간": "%d분 %02d초" % [int(stats.time) / 60, int(stats.time) % 60],
		"도달 레벨": str(result.level),
		"돌파한 방": "%d / %d" % [stats.rooms, stats.rooms_total],
		"처치": str(stats.kills),
		("완벽 방어" if Database.player_class(Profile.class_id).guards else "흘려낸 공격"): str(stats.parries),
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
	column.add_child(grid)
	if result.loot:
		column.add_child(UiStyle.gap(8))
		var items := HFlowContainer.new()
		items.custom_minimum_size.x = 640
		items.alignment = FlowContainer.ALIGNMENT_CENTER
		for item: Dictionary in result.loot:
			var button := ItemButton.create(item)
			button.tooltip_text = "%s (%s)\n%s" % [ItemFactory.title(item), ItemFactory.RARITY_NAMES[item.rarity], "\n".join(ItemFactory.describe(item))]
			items.add_child(button)
		column.add_child(items)
	_news()
	column.add_child(UiStyle.gap(20))
	add_button("거점으로 귀환", Router.go.bind(Router.HUB), true)



## 이번 탐험으로 새로 열린 외형과 끝낸 의뢰.
func _news() -> void:
	result.merge({"looks": [], "goals": []})
	var lines: PackedStringArray = []
	if result.looks:
		lines.append("새 외형:  " + ", ".join(result.looks.map(func(id: StringName) -> String: return Database.table("cosmetics")[id].display_name)))
	if result.goals:
		lines.append("의뢰 완료:  " + ", ".join(result.goals.map(func(id: StringName) -> String: return Database.table("achievements")[id].display_name)))
	for line in lines:
		var node := UiStyle.label(line, UiStyle.BODY_FONT, 20, Color(0.6, 0.9, 1.0))
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.custom_minimum_size.x = 820
		column.add_child(node)
