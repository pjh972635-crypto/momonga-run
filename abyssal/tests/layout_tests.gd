extends Node
## 높낮이가 있는 배치: 계단과 2층이 막힘없이 이어지는지 지역마다 많은 시드로 본다.
## SHOW=1이면 방의 모양을 글자로 보여 준다.

const SEEDS := 80
var _failed := 0
var _passed := 0


func check(title: String, ok: bool, detail: Variant = "") -> void:
	_passed += 1 if ok else 0
	_failed += 0 if ok else 1
	print("  %s  %s  %s" % ["ok   " if ok else "FAIL ", title, "" if ok else str(detail)])


func _ready() -> void:
	for region in RegionData.ordered():
		var rooms := 0
		var tall := 0
		var stairs := 0
		var span := 0
		var broken := 0
		var cut := 0
		var fights := 0
		var steep := 0
		var doors := 0
		for number in SEEDS:
			var layout := DungeonLayout.generate(number + 1, region)
			broken += layout.validate().size()
			stairs += layout.ramps.size()
			var levels := layout.levels.values()
			span += levels.max() - levels.min()
			for room in layout.rooms:
				cut += 1 if room.cut and room.type == DungeonLayout.RoomType.COMBAT else 0
				fights += 1 if room.type == DungeonLayout.RoomType.COMBAT else 0
				if room.type in [DungeonLayout.RoomType.COMBAT, DungeonLayout.RoomType.ELITE]:
					rooms += 1
					tall += 1 if layout.cells_of(room, true).any(func(c: Vector2i) -> bool: return layout.raised.has(c)) else 0
			# 계단의 양 끝은 두 바닥과 높이가 정확히 이어진다.
			for ramp in layout.ramps:
				var up := layout.ramps[ramp]
				var at := DungeonLayout.to_world(ramp)
				var half := Vector3(up.x, 0, up.y) * DungeonLayout.CELL * 0.5
				for side in [-1.0, 1.0]:
					if absf(layout.height_at(at + half * side * 0.999) - layout.height_at(at + half * side * 1.001)) > 0.01:
						steep += 1
			for edge in layout.edges:
				if edge.kind != DungeonLayout.EdgeKind.WALL and not layout.passable(edge.cell, edge.dir):
					doors += 1
			if number == 2 and OS.has_environment("SHOW"):
				_show(layout)
		check("%s: 2층 방 %d%%, 계단 평균 %.1f개, 높낮이 평균 %.1f층" % [region.display_name, tall * 100 / rooms, stairs / float(SEEDS), span / float(SEEDS)], tall * 2 > rooms and stairs > SEEDS * 2)
		check("  네모가 아닌 전투방 %d%%" % (cut * 100 / fights), cut * 2 > fights)
		check("  모든 칸에 걸어서 닿음", broken == 0, broken)
		check("  계단 끝이 바닥과 이어짐, 문턱에 턱이 없음", steep == 0 and doors == 0, [steep, doors])
	print("LAYOUT TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _show(layout: DungeonLayout) -> void:
	for room in layout.rooms:
		if room.type != DungeonLayout.RoomType.COMBAT:
			continue
		for y in room.rect.size.y:
			var line := "     "
			for x in room.rect.size.x:
				var cell := room.rect.position + Vector2i(x, y)
				if room.cut.has(cell):
					line += " "
					continue
				line += {Vector2i.UP: "^", Vector2i.DOWN: "v", Vector2i.LEFT: "<", Vector2i.RIGHT: ">"}[layout.ramps[cell]] if layout.ramps.has(cell) else "P" if room.pillars.has(cell) else "#" if layout.raised.has(cell) else "."
			print(line, "   %d층" % layout.levels[room.macro * DungeonLayout.PITCH] if y == 0 else "")
		print()
