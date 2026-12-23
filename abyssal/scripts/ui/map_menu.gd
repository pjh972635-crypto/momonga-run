class_name MapMenu
extends Modal
## 탐험 중 여는 큰 지도. 할 일, 방 표시 설명, 이번 탐험의 획득품과 금화 내역을 함께 보여준다.

const LEGEND := {"보스": DungeonLayout.RoomType.BOSS, "정예": DungeonLayout.RoomType.ELITE, "보물": DungeonLayout.RoomType.TREASURE, "휴식": DungeonLayout.RoomType.REST, "사건": DungeonLayout.RoomType.EVENT, "숨겨진 방": DungeonLayout.RoomType.SECRET}

var stage: DungeonStage


func _init() -> void:
	dim = 0.85


func _fill() -> void:
	var region := stage.region
	column.add_child(UiStyle.label(region.display_name, UiStyle.HEAD_FONT, UiStyle.SIZE_TITLE, UiStyle.GOLD))
	column.add_child(UiStyle.label("◆ " + stage.objective(), UiStyle.BODY_FONT, 21))
	column.add_child(UiStyle.rule())
	var row := UiStyle.row(column, 20)
	var frame := UiStyle.card(row, Vector2(960, 680))
	var map := Minimap.new()
	map.custom_minimum_size = Vector2(920, 640)
	map.whole = true
	frame.add_child(map)
	map.setup(stage)
	map.process_mode = Node.PROCESS_MODE_ALWAYS
	var side := UiStyle.card(row, Vector2(480, 680))
	side.add_child(UiStyle.heading("표시"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 14)
	side.add_child(grid)
	for text: String in LEGEND:
		var cell := UiStyle.row(grid, 6)
		cell.add_child(UiStyle.icon(Minimap.ICONS[LEGEND[text]], 24))
		cell.add_child(UiStyle.label(text, UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
	side.add_child(UiStyle.text("붉은 방은 적이 남은 방, 초록 방은 정리한 방, 흐린 그림은 이미 들른 곳이다. 금빛 고리는 다음 목적지, 마름모는 떨어진 장비와 장치다.", UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))
	side.add_child(UiStyle.heading("이번 탐험"))
	side.add_child(UiStyle.text("돌파한 방 %d / %d    처치 %d\n숨겨진 방 %d    사건 %d" % [Run.stats.rooms, Run.stats.rooms_total, Run.stats.kills, Run.stats.secrets, Run.stats.events], UiStyle.TEXT, 18))
	side.add_child(UiStyle.heading("금화  %d" % Run.gold))
	var parts: PackedStringArray = []
	for source: String in Run.income:
		parts.append("%s %+d" % [source, Run.income[source]])
	side.add_child(UiStyle.text("    ".join(parts) if parts else "아직 얻지 못했다.", UiStyle.TEXT_DIM, 17))
	side.add_child(UiStyle.heading("획득한 장비  %d" % Run.loot.size()))
	var list := UiStyle.scroll(side, Vector2(440, 190))
	for i in range(Run.loot.size() - 1, -1, -1):
		var item := Run.loot[i]
		var line := UiStyle.row(list, 10)
		line.add_child(UiStyle.icon(ItemFactory.data(item).icon, 30, ItemFactory.color(item)))
		line.add_child(UiStyle.text("%s  %s" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.title(item)], ItemFactory.color(item), 17))
	add_button("닫기", close, true)
