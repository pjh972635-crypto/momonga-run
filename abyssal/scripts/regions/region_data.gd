class_name RegionData
extends Resource
## 지역 하나의 환경, 규칙, 소리. 새 지역은 이 리소스와 같은 region을 가진 조우로 추가한다.

enum Glow { NONE, CAUSTIC, RIFT, ICE, LAVA, BIO, ORIGIN, INK, TOMB }
enum Weather { NONE, SNOW, BUBBLES, MOTES, ASH, SPORES, STARS, PETALS }
enum Seal { RUBBLE, ICE, FLOODGATE, ILLUSION, SUNSTONE, VINES }

@export var id: StringName
@export var order := 0
@export var display_name := ""
@export var subtitle := ""
@export_multiline var description := ""
## 이 지역의 보스를 쓰러뜨려야 열린다. 비어 있으면 처음부터 열려 있다.
@export var unlock_after: StringName
@export var icon: Texture2D
@export var accent := Color(0.83, 0.69, 0.42)
@export var room_names: Dictionary[DungeonLayout.RoomType, String] = {}
@export var boss_title := ""
@export var clear_title := ""
@export var result_title := ""

@export_group("Palette")
@export var tint := Color(0.636, 0.636, 0.651)
@export_range(0, 1) var saturation := 1.0
## 위를 향한 면을 덮는 눈, 이끼, 재.
@export var cover_color := Color.WHITE
@export_range(0, 1) var cover_amount := 0.0
@export var glow := Glow.NONE
@export var glow_color := Color.BLACK
@export var glow_amount := 0.0
@export var light_color := Color(1, 0.758, 0.582)
@export var light_energy := 1.0
@export var flame_inner := Color(1.0, 0.85, 0.45)
@export var flame_outer := Color(1, 0.422, 0.193)
@export var ambient_color := Color(0.566, 0.575, 0.62)
@export var ambient_energy := 0.4
## 웹의 호환 렌더러에서만 쓰는 노출. 어두운 지역이 까맣게 뭉개지지 않게 올린다.
@export var web_exposure := 0.74
@export var background := Color(0.01, 0.011, 0.014)
@export var fog_color := Color(0.047, 0.05, 0.065)
@export var fog_density := 0.007
@export var moon_color := Color(0.84, 0.88, 1)
@export var moon_energy := 0.6
@export var weather := Weather.NONE

@export_group("Pieces")
@export var floors: Dictionary[String, float] = {"floor_tile_large": 14.0, "floor_tile_large_rocks": 0.4, "floor_tile_big_grate": 0.45}
@export var corridor_floor := "floor_dirt_large_rocky"
## 비어 있으면 벽 없이 떠 있는 바닥이 된다.
@export var walls: Dictionary[String, float] = {"wall": 6.0, "wall_cracked": 1.2, "wall_arched": 2.0}
@export var doorway := "wall_doorway"
@export var corner_pillar := "pillar"
@export var pillar := "pillar_decorated"
## 벽에 다는 광원. torch_mounted만 불꽃이 붙는다.
@export var lamp := "torch_mounted"
@export var wall_decor: Dictionary[String, float] = {"banner_red": 1.0}
## 이름 -> 충돌 반경. 방 구석에 놓인다.
@export var corner_props: Dictionary[String, float] = {}
## 바닥에 흩뿌리는 충돌 없는 장식과 칸당 확률.
@export var scatter: Dictionary[String, float] = {}
## 바닥 아래에 매다는 조각. 떠 있는 지역에서 쓴다.
@export var under_piece := ""
## 계단과 낭떠러지를 쌓는 돌, 디딤돌, 계단 양옆의 기둥, 2층 가장자리의 테.
@export var stair_piece := "wall"
@export var stair_step := "gen_step_crypt"
@export var stair_post := ""
@export var ledge_trim := ""

@export_group("Layout")
@export var combat_rooms := Vector2i(2, 3)
@export var combat_size_min := Vector2i(5, 5)
@export var combat_size_max := Vector2i(7, 6)
## 방의 윤곽: 네모, 팔각, 십자, ㄱ자, 엇갈린 두 방, ㅗ자.
@export var shapes: Dictionary[String, float] = {"box": 1.0, "octagon": 0.7, "cross": 0.6, "ell": 0.8, "zed": 0.7, "tee": 0.6}
## 기둥 배치 이름과 가중치.
@export var pillar_styles: Dictionary[String, float] = {"four": 0.75, "none": 0.25}
@export var secret_seal := Seal.RUBBLE
## 여러 막으로 된 던전. 막마다 전투방, 정예, 쉼터가 한 벌씩 놓인다.
@export var stages := 1
@export var stage_names: Array[String] = []
@export var stage_lights: Array[Color] = []
## 막마다 다른 환경 장치. 비어 있으면 gimmicks를 쓴다.
@export var stage_gimmicks: Array[Dictionary] = []

## 다음 방으로 갈수록 내려가는가(-1), 올라가는가(1), 들쭉날쭉한가(0).
@export var climb := -1
@export var climb_chance := 0.6
## 방 안에 2층이 있을 확률과 모양.
@export var terrace_chance := 0.75
@export var terrace_styles: Dictionary[String, float] = {"north": 1.0, "corner": 1.0}
## 전투방에 구덩이가 뚫릴 확률.
@export var pit_chance := 0.55
@export_group("Rules")
## 전투방에 놓이는 환경 장치와 확률. 한 방에 최대 두 개.
@export var gimmicks: Dictionary[StringName, float] = {}
## 적의 체력과 공격력 배율.
@export var enemy_health := 1.0
@export var enemy_attack := 1.0
## 보스의 체력에만 더 얹는 배율. 뒤 지역의 보스가 시련을 다 보이기 전에 쓰러지지 않게.
@export var boss_health := 1.0
@export var luck := 0.0
@export var gold_mult := 1.0
@export var xp_mult := 1.0

@export_group("Sound")
@export var music_ambient: StringName = &"music_ambient"
@export var music_combat: StringName = &"music_combat"
@export var music_boss: StringName = &"music_boss"


static func ordered() -> Array[RegionData]:
	var all: Array[RegionData] = []
	all.assign(Database.table("regions").values())
	all.sort_custom(func(a: RegionData, b: RegionData) -> bool: return a.order < b.order)
	return all


func room_name(type: DungeonLayout.RoomType) -> String:
	return room_names.get(type, DungeonLayout.TYPE_NAMES[type])


func gimmicks_of(stage: int) -> Dictionary:
	return stage_gimmicks[stage] if stage < stage_gimmicks.size() else gimmicks


func light_of(stage: int) -> Color:
	return stage_lights[stage] if stage < stage_lights.size() else light_color


func is_open() -> bool:
	return not unlock_after or Profile.region_clears.get(String(unlock_after), 0) > 0 or Profile.region_clears.get(String(id), 0) > 0


func matches(other: StringName) -> bool:
	return id == other
