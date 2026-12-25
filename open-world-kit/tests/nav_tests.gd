extends Node3D
## 던전의 모든 방이 실제 충돌 위에서 걸어서 이어지는지 본다.
## 실행: REGION=ash FROM=1 COUNT=20 godot --headless res://tests/nav_tests.tscn


func _ready() -> void:
	var region: RegionData = Database.table("regions")[StringName(OS.get_environment("REGION"))]
	var from := int(OS.get_environment("FROM")) if OS.has_environment("FROM") else 1
	var count := int(OS.get_environment("COUNT")) if OS.has_environment("COUNT") else 20
	var bad := 0
	for seed_value in range(from, from + count):
		var layout := DungeonLayout.generate(seed_value, region)
		var dungeon := DungeonBuilder.new()
		add_child(dungeon)
		dungeon.build(layout, seed_value, region)
		dungeon.bake()
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		var map := get_world_3d().navigation_map
		var start := layout.room_of_type(DungeonLayout.RoomType.START).center()
		# 그물이 지도에 올라올 때까지 기다린다.
		for i in 1500:
			if not NavigationServer3D.map_get_path(map, start, start + Vector3(1, 0, 0), true).is_empty():
				break
			await get_tree().physics_frame
		for cell in layout.cells:
			var goal := DungeonLayout.to_world(cell)
			var path := NavigationServer3D.map_get_path(map, start, goal, true)
			var reach := path[-1] * Vector3(1, 0, 1) if path else Vector3.INF
			if reach.distance_to(goal) > 5.0:
				bad += 1
				print("  FAIL  seed %d 셀 %s(%s) 까지 못 감: %s 에서 끊김 (셀 %s) 계단 %s 2층 %s" % [seed_value, cell, layout.cells[cell], reach, layout.cell_at(reach), layout.ramps.get(layout.cell_at(reach)), layout.raised.has(layout.cell_at(reach))])
				if OS.has_environment("SHOW"):
					_show(layout, layout.cell_at(reach))
					print("    목표 둘레")
					_show(layout, cell)
				break
		dungeon.queue_free()
		await get_tree().physics_frame
	print("%s NAV TESTS passed=%d failed=%d" % [region.id, count - bad, bad])
	get_tree().quit(1 if bad else 0)


## 끊긴 곳 둘레. 숫자는 층, #기둥, ^v<> 계단(오르는 쪽), +2층.
func _show(layout: DungeonLayout, at: Vector2i) -> void:
	for y in range(at.y - 5, at.y + 6):
		var line := "    "
		for x in range(at.x - 9, at.x + 10):
			var cell := Vector2i(x, y)
			if not layout.cells.has(cell):
				line += " . "
				continue
			var room := layout.rooms.filter(func(r: DungeonLayout.Room) -> bool: return r.pillars.has(cell))
			var mark := "+" if layout.raised.has(cell) else " "
			if layout.ramps.has(cell):
				line += mark + {Vector2i.UP: "^", Vector2i.DOWN: "v", Vector2i.LEFT: "<", Vector2i.RIGHT: ">"}[layout.ramps[cell]] + " "
			elif room:
				line += mark + "# "
			else:
				line += mark + str(layout.levels[cell] % 10) + ("*" if cell == at else " ")
		print(line)
