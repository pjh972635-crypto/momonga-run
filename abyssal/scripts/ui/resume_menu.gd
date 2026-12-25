class_name ResumeMenu
extends Modal
## 내려가던 길이 남아 있을 때: 이어서 갈지, 버리고 새로 내려갈지.

signal resumed()
signal renewed()
## 하던 판은 그대로 두고 오늘의 판으로 간다.
signal turned_daily()


func _fill() -> void:
	var page := Bookmark.read()
	column.add_child(UiStyle.label("내려가던 길이 있다", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	column.add_child(UiStyle.label(Bookmark.line(page), UiStyle.BODY_FONT, 23))
	var row := UiStyle.row(column, 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var held: Array = page.boons.keys().map(func(id: StringName) -> BoonData: return Database.boon(id)).filter(func(b: BoonData) -> bool: return not b.relic)
	held.sort_custom(func(a: BoonData, b: BoonData) -> bool: return a.tier > b.tier)
	for boon: BoonData in held.slice(0, 9):
		row.add_child(UiStyle.icon(boon.icon, 44, boon.color()))
	column.add_child(UiStyle.rule())
	add_button("이어서 내려가기", func() -> void:
		close()
		resumed.emit(), true)
	add_button("버리고 새로 내려가기", func() -> void:
		Bookmark.forfeit()
		close()
		renewed.emit())
	add_button("오늘의 판", func() -> void:
		close()
		turned_daily.emit())
	add_button("돌아가기", close)
	column.add_child(UiStyle.label("버리면 쓰러진 것으로 세고, 금화는 절반만 남는다" if not page.won else "이미 끝까지 내려간 판이다. 버려도 이긴 판으로 남는다", UiStyle.BODY_FONT, 18, UiStyle.TEXT_DIM))
