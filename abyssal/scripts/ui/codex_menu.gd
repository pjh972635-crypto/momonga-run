class_name CodexMenu
extends Modal
## 도감: 처치한 몬스터와 탐험 기록.


func _fill() -> void:
	column.add_child(UiStyle.label("도감", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	column.add_child(UiStyle.label("탐험 %d회   왕의 묘 돌파 %d회" % [Profile.runs, Profile.wins], UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(10))
	var enemies := Database.table("enemies").values()
	enemies.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.xp < b.xp)
	for data: EnemyData in enemies:
		var kills: int = Profile.codex.get(String(data.id), 0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 30)
		var title := UiStyle.label(data.display_name if kills else "???", UiStyle.HEAD_FONT, 24, UiStyle.TEXT if kills else UiStyle.TEXT_DIM)
		title.custom_minimum_size.x = 260
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(title)
		var note := UiStyle.label(data.lore if kills else "아직 만나지 못했다.", UiStyle.BODY_FONT, 18, UiStyle.TEXT_DIM)
		note.custom_minimum_size.x = 560
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(note)
		row.add_child(UiStyle.label("%d 처치" % kills, UiStyle.BODY_FONT, 20))
		column.add_child(row)
	column.add_child(UiStyle.gap(16))
	add_button("닫기", close, true)
