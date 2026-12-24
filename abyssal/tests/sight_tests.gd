extends "res://tests/wild_tests.gd"
## 명소의 물과 혼령의 몸.


func _run() -> void:
	Profile.reset(&"knight")
	Profile.coached = true
	Profile.runs = 1
	var hub := await _hub()
	var pools: Array[WorldPool] = []
	for node in hub.get_children():
		if node is WorldPool:
			pools.append(node)
	check("호수와 샘이 있다", pools.size() == 2)
	var bad: PackedStringArray = []
	for pool in pools:
		for i in 60:
			var out := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * pool.radius * 0.9 * sqrt(i / 60.0)
			var pos := Vector3(pool.position.x, 0, pool.position.z) + out
			var gap := pool.position.y - hub.layout.height_at(pos)
			if gap < 0.0 or gap > 0.45:
				bad.append("땅과의 틈 %.2f" % gap)
			if hub.terrain.data.openness(Vector2(pos.x, pos.z)) < 0.5:
				bad.append("막힌 자리 %s" % pos)
	check("물은 땅에 붙어 있고 걸어 들어갈 수 있다", bad.is_empty(), bad)
	var gains := {}
	for pool in pools:
		_put(hub, Vector3(pool.position.x, 0, pool.position.z))
		hub.player.health = hub.player.max_health * 0.4
		var before := hub.player.health
		await _wait(2.0)
		var healed := hub.player.health - before
		gains[pool.frozen] = healed
		await _wait(6.0)
	check("샘물에서는 상처가 훨씬 빨리 아문다", gains[false] > gains[true] * 2.5 and gains[false] > hub.player.max_health * 0.15, gains)
	check("다 아물면 멈춘다", hub.player.health <= hub.player.max_health)

	var plain := 0
	var ghosts := 0
	for enemy: EnemyData in Database.table("enemies").values():
		if enemy.body_script:
			continue
		var visual := CharacterVisual.new()
		hub.add_child(visual)
		visual.setup(enemy.model, enemy.hidden_nodes, enemy.right_hand, enemy.left_hand, enemy.rim_color, enemy.model_scale)
		EnemyLook.apply(visual, enemy, {})
		var spirits := visual.root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.material_override is ShaderMaterial and m.material_override.shader.resource_path.ends_with("spirit.gdshader"))
		if spirits:
			ghosts += 1
			if spirits.any(func(m: MeshInstance3D) -> bool: return m.material_override.get_shader_parameter(&"skin") == null):
				plain += 1
		visual.queue_free()
	check("혼령 넷은 얼굴과 옷의 무늬를 지닌다", ghosts == 4 and plain == 0, [ghosts, plain])
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)
