extends "res://tests/run_tests.gd"
## 직업별 전투 장면을 차례로 찍는다: 기본 공격, 우클릭, 스킬 4종.
## CLASS=mage DIR=/tmp/out xvfb-run godot --fixed-fps 30 res://tests/showcase.tscn

const DELAY := {&"meteor": 0.98, &"divine_wrath": 1.15, &"fireball": 0.42, &"explosive_arrow": 0.44, &"spirit_wolf": 1.4, &"arrow_rain": 1.3, &"phantom": 0.7, &"sanctuary": 0.8, &"snare_trap": 0.75, &"savage_leap": 0.3, &"blade_fan": 0.27, &"judgement_spear": 0.34, &"death_dance": 0.4, &"rampage": 0.5}


func _ready() -> void:
	seed(7)
	Profile.path = "user://test_show_%s.json" % OS.get_environment("CLASS")
	Profile.reset(StringName(OS.get_environment("CLASS")))
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _open_stage()
	_use_stub()
	Run.level = 5
	_player.refresh_stats()
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.ELITE)
	var home := room.center() + Vector3(2, 0, 2)
	var only := OS.get_environment("ONLY")
	for i in 6:
		if only and not only.contains(str(i)):
			continue
		await _clear_enemies()
		_reset_player()
		_player.global_position = home
		_player.reset_physics_interpolation()
		_player.face_direction(Vector3(-1, 0, -0.3))
		_player.kit.value = _player.kit.maximum
		_player.cooldowns.fill(0.0)
		_player._secondary_wait = 0.0
		var far := 2.0 if _player.class_data.combo[0].kind == AttackData.Kind.MELEE else 4.2
		var dir := Vector3(-1, 0, -0.3).normalized()
		for k in 3:
			_spawn(&"skeleton_warrior" if k == 0 else &"skeleton_minion", dir * far + dir.cross(Vector3.UP) * (k - 1) * 1.7 + dir * absf(k - 1) * 0.8)
		_player.input.aim_point = home + dir * far
		RenderingServer.render_loop_enabled = false
		await ticks(74)
		_player.health = _player.max_health * 0.7
		_player.input.aim_point = home + dir * far
		var delay := 0.0
		if i == 0:
			_player.input.attack_pressed = true
			delay = _player.class_data.combo[0].windup + 0.1
		elif i == 1:
			_player.input.guard_held = true
			delay = _player.class_data.secondary.windup + 0.12
			if _player.class_data.guards:
				await ticks(8)
				_player.input.attack_pressed = true
		else:
			var skill := _player.class_data.skills[i - 2]
			_player.input.skill_pressed = i - 2
			delay = DELAY.get(skill.id, skill.attack.windup + 0.1)
		print(i, " start ", Time.get_ticks_msec())
		await ticks(1)
		_player.input.attack_pressed = false
		_player.input.skill_pressed = -1
		_player.input.guard_held = false
		await ticks(maxi(1, int(delay * 60.0) - 8))
		RenderingServer.render_loop_enabled = true
		await ticks(8)
		await RenderingServer.frame_post_draw
		print(i, " shot ", Time.get_ticks_msec())
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [OS.get_environment("DIR"), OS.get_environment("CLASS"), i], 0.92)
	print("SHOWN")
	get_tree().quit()
