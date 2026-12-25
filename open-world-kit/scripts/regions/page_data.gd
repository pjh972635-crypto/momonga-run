class_name PageData
extends Resource
## 지역마다 숨어 있는 기록 조각.

@export var id: StringName
@export var region: StringName
@export var order := 0
@export var title := ""
@export_multiline var text := ""


## 아직 찾지 못한 조각을 순서대로 하나 준다.
static func next_missing(place: StringName) -> PageData:
	var all: Array[PageData] = of_region(place)
	for page in all:
		if not Profile.pages.has(String(page.id)):
			return page
	return null


static func of_region(place: StringName) -> Array[PageData]:
	var all: Array[PageData] = []
	for page: PageData in Database.table("pages").values():
		if page.region == place:
			all.append(page)
	all.sort_custom(func(a: PageData, b: PageData) -> bool: return a.order < b.order)
	return all
