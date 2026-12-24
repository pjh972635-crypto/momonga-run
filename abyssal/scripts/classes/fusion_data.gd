class_name FusionData
extends Resource
## 두 계열의 능력을 섞으면 깨어나는 융합 시너지. 실제 효과는 직업의 kit이 fused(id)로 묻는다.

## 두 계열 저마다 이만큼 모아야 한다.
const NEED := 2

@export var id: StringName
@export var class_id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var color := Color.WHITE
@export var first: BuildData
@export var second: BuildData


## 이 직업의 융합. 이름 차례로 늘 같은 순서다.
static func of(class_id: StringName) -> Array[FusionData]:
	var found: Array[FusionData] = []
	for fusion: FusionData in Database.table("fusions").values():
		if fusion.class_id == class_id:
			found.append(fusion)
	found.sort_custom(func(a: FusionData, b: FusionData) -> bool: return String(a.id) < String(b.id))
	return found


## 채운 칸 수. NEED * 2가 되면 깨어난다.
func progress(boons: Dictionary) -> int:
	return mini(first.count(boons), NEED) + mini(second.count(boons), NEED)


func is_awake(boons: Dictionary) -> bool:
	return progress(boons) >= NEED * 2


func recipe() -> String:
	return "%s %d + %s %d" % [first.display_name, NEED, second.display_name, NEED]
