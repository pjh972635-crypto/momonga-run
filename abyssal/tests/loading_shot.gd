extends Node
## 불러오는 화면을 찍는다. 환경 변수 OUT=파일.


func _ready() -> void:
	Profile.path = "user://test_loading.json"
	Profile.reset(&"knight")
	Run.region_id = &"ash"
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		get_tree().change_scene_to_file(Router.HUB)
		await get_tree().scene_changed
		Router.go(Router.DUNGEON)
		while Router._card.modulate.a < 1.0:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"))
		while Router.busy:
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		print("CARD 남은 글 %.2f" % Router._card.modulate.a)
		get_tree().quit()).call_deferred()
