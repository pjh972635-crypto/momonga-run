class_name WandererData
extends NpcData
## 길 위에서 만나는 사람. talk는 처음 만났을 때, again은 다시 만났을 때, thanks는 일이 끝난 뒤의 말이다.

const KINDS: Dictionary[StringName, String] = {&"save": "습격당한 이", &"lost": "길 잃은 이", &"trade": "떠돌이 장수"}

@export var kind: StringName
@export_multiline var thanks := ""
@export_multiline var again := ""


static func of_kind(which: StringName) -> Array:
	var out := Database.table("wanderers").values().filter(func(w: WandererData) -> bool: return w.kind == which)
	out.sort_custom(func(a: WandererData, b: WandererData) -> bool: return a.id < b.id)
	return out
