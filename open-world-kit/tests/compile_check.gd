extends Node
## 모든 스크립트, 셰이더, 데이터가 불러와지는지 확인한다.


func _ready() -> void:
	var bad := 0
	var seen := 0
	for path in _walk("res://scripts") + _walk("res://resources") + _walk("res://shaders"):
		var res := load(path)
		seen += 1
		if res == null or (res is GDScript and not res.can_instantiate() and not res.is_abstract()):
			bad += 1
			print("FAIL ", path)
	print("COMPILE %d files, %d failed" % [seen, bad])
	get_tree().quit(1 if bad else 0)


func _walk(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in ResourceLoader.list_directory(dir):
		if file.ends_with("/"):
			out.append_array(_walk(dir + "/" + file.trim_suffix("/")))
		elif file.get_extension() in ["gd", "tres", "gdshader"]:
			out.append(dir + "/" + file)
	return out
