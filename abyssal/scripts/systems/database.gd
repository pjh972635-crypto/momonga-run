class_name Database
## resources/ 폴더의 콘텐츠를 자동 수집한다. .tres 파일을 추가하면 바로 게임에 등장한다.

static var _cache: Dictionary[String, Dictionary] = {}


static func table(folder: String) -> Dictionary:
	if not _cache.has(folder):
		var entries := {}
		var path := "res://resources/%s/" % folder
		for file in ResourceLoader.list_directory(path):
			if file.ends_with(".tres"):
				var resource := load(path + file)
				entries[resource.id] = resource
		_cache[folder] = entries
	return _cache[folder]


static func item(id: StringName) -> ItemData:
	return table("items").get(id)


static func region(id: StringName) -> RegionData:
	return table("regions").get(id, table("arenas").get(id))


static func boon(id: StringName) -> BoonData:
	return table("boons").get(id)


static func enemy(id: StringName) -> EnemyData:
	return table("enemies").get(id)


static func player_class(id: StringName) -> ClassData:
	return table("classes").get(id)
