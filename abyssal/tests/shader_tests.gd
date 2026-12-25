extends Node
## 셰이더가 웹의 호환 렌더러와 색을 맞춰 주고받는지 글을 읽어 확인한다 (tone.gdshaderinc).
## 받은 색(source_color)은 take를, 내보내는 ALBEDO와 EMISSION은 give를 거쳐야 한다.

## 받은 색을 곱하기만 하거나 그대로 내보내서 거치지 않아도 같은 것.
const PLAIN := {"dungeon": ["base"], "ink": ["ink_color"], "character_overlay": []}

var _passed := 0
var _failed := 0


func _ready() -> void:
	var seen := 0
	for file in DirAccess.get_files_at("res://shaders"):
		if not file.ends_with(".gdshader"):
			continue
		var code := FileAccess.get_file_as_string("res://shaders/" + file)
		if not code.contains("shader_type spatial"):
			continue
		seen += 1
		var id := file.get_basename()
		var wrong: PackedStringArray = []
		for line in code.split("\n"):
			for slot: String in ["ALBEDO", "EMISSION"]:
				if not line.strip_edges().begins_with(slot + " ") or id == "character_overlay":
					continue
				var value := line.get_slice("=", 1).strip_edges().trim_suffix(";")
				if not value.begins_with("give(") and not PLAIN.get(id, []).has(value):
					wrong.append(line.strip_edges().left(60))
		check("%s: 내보내는 색이 give를 거친다" % id, wrong.is_empty(), wrong)
		var raw := RegEx.create_from_string("(?m)^uniform vec[34] (\\w+)(?:\\[\\d+\\])?\\s*:\\s*source_color")
		var bare: PackedStringArray = []
		for found in raw.search_all(code):
			var color := found.get_string(1)
			if id in ["dungeon", "ink", "character_overlay", "sketch"]:
				continue
			for line in code.split("\n"):
				if line.begins_with("uniform") or line.begins_with("#") or line.strip_edges().begins_with("//"):
					continue
				if RegEx.create_from_string("(?<![\\w.(])%s(?:\\.rgb)?\\b(?!\\.a|\\w|\\s*\\()" % color).search(line.replace("take(" + color, "")):
					bare.append(line.strip_edges().left(60))
		check("%s: 받은 색이 take를 거친다" % id, bare.is_empty(), bare)
	check("셰이더를 읽었다", seen > 20, seen)
	print("SHADER TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(mini(_failed, 1))


func check(what: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL  %s  %s" % [what, detail])
