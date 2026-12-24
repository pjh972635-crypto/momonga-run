extends SceneTree
## 동작을 구워 assets/characters/motions/motions.res에 저장한다.


func _init() -> void:
	var model: Node = load("res://tools/source/Knight.glb").instantiate()
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	Proportions.reshape(skeleton)
	var baker := MotionBaker.new(skeleton)
	var library := AnimationLibrary.new()
	var table := Motions.all()
	for name: String in table:
		var entry: Dictionary = table[name]
		var clip := baker.bake(entry.keys, entry.spin, entry.loop)
		clip.set_meta(&"hit", entry.hit)
		if name in ["ranger_shot", "ranger_aimed", "ranger_explosive", "ranger_rain"]:
			clip.set_meta(&"draw", true)
		library.add_animation(name, clip)
	var error := ResourceSaver.save(library, "res://assets/characters/motions/motions.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKED ", table.size(), " error=", error)
	model.free()
	quit()
