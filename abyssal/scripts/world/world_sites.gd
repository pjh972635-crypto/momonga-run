class_name WorldSites
## 마을과 던전 입구에 손으로 놓은 것들: [조각, x, z, 각도]. 자리는 그곳의 한가운데가 기준이다.

## 부딪히는 크기. Vector2면 상자의 반쪽, 실수면 원기둥의 반지름, 없으면 지나간다.
const SOLID: Dictionary[String, Variant] = {
	"house": Vector2(2.9, 2.5), "house_blue": Vector2(2.6, 2.4), "house_snow": Vector2(2.7, 2.5), "house_dust": Vector2(2.8, 2.6),
	"guild_hall": Vector2(4.8, 3.3), "house_stilt": Vector2(2.9, 2.9), "house_root": 2.3, "well": 1.3, "stall": Vector2(1.6, 1.0),
	"stall_blue": Vector2(1.6, 1.0), "stall_green": Vector2(1.6, 1.0), "cart": Vector2(1.1, 1.5), "tent": Vector2(1.7, 1.7), "campfire": 0.75,
	"signpost": 0.25, "waystone": 0.9, "notice": Vector2(1.1, 0.3), "forge": Vector2(1.9, 1.2), "book_stand": Vector2(1.5, 0.9),
	"mirror": Vector2(0.8, 0.4), "altar": 1.4, "boat": Vector2(0.9, 1.9), "net_rack": Vector2(1.4, 0.25), "lighthouse": 2.3,
	"hay": 1.0, "lamp_post": 0.22, "fence": Vector2(1.5, 0.2), "water_wheel": Vector2(1.7, 0.6), "oak_big": 0.6, "oak": 0.45, "oak_gold": 0.45,
	"pine_snow": 0.4, "pine": 0.4, "wind_pine": 0.45, "dead_tree": 0.45, "char_tree": 0.45, "void_tree": 0.45, "grave": Vector2(0.4, 0.2), "grave_cross": 0.25,
	"boulder": 1.1, "boulder_snow": 1.1, "boulder_dark": 1.1, "boulder_warm": 1.1, "crag": 1.9, "crag_dark": 1.9, "crag_snow": 1.9, "crag_warm": 1.9,
	"gate_crypt": Vector2(3.4, 1.4), "gate_frost": Vector2(6.0, 1.2), "gate_sunken": Vector2(3.6, 0.7), "gate_void": Vector2(4.4, 0.4),
	"gate_ash": Vector2(4.6, 1.2), "gate_grove": Vector2(4.4, 0.8), "gate_ink": Vector2(3.2, 0.3),
	"ice_crystal_large": 1.1, "frozen_statue": 0.9, "sunken_statue": 0.9, "statue_head": 0.9, "obelisk": 0.8, "void_crystal": 0.6, "astrolabe": 1.0,
	"ink_pine": 0.6, "ink_stone": 1.0, "war_wreck": 1.2, "ruin_pillar": 0.9, "giant_mushroom": 0.7, "coral": 0.7, "broken_giant": 1.3, "origin_pillar": 0.8,
	"garden": Vector2(1.6, 1.7), "ice_pillar": 0.9, "trilith": Vector2(2.0, 0.6), "telescope": 0.7, "fallen_star": 1.1, "wish_line": Vector2(1.7, 0.2), "spring_rock": Vector2(1.9, 0.9), "flower_cart": Vector2(1.4, 0.9), "snowman": 0.7, "ice_lamp": 0.45, "sail_boat": Vector2(1.2, 2.3), "flag_pole": 0.35,
	"windmill": 1.75, "sunflowers": Vector2(1.0, 0.9), "greenhouse": 1.95, "bell_tower": Vector2(1.4, 1.4), "easel": Vector2(1.0, 0.6), "hero_plinth": 0.95, "name_stone": 1.2, "sunken_pillar": 0.9,
}

const SITES: Dictionary[StringName, Array] = {
	&"guild": [
		["guild_hall", -5, -14.5, 0], ["house", -18, -4.5, 80], ["house_blue", -19, 14, 105], ["house", 15.5, -15.5, 0], ["house_blue", 19, 14.5, -120],
		["well", 0, 0, 0], ["campfire", -5.4, 8.8, 0], ["forge", -11.5, 1.6, 55], ["book_stand", 5.8, -12.2, 0], ["mirror", 11.5, -3.8, -20], ["altar", 6.5, 7, 0],
		["stall", -3.5, 12.5, 170], ["stall_blue", 13, 3.5, -90], ["notice", 1.4, -8.4, 0], ["hay", -15, 9.2, 0], ["cart", -14.3, -10.2, 50],
		["lamp_post", -3.6, -6.2, 200], ["lamp_post", 4.6, -4.8, 0], ["lamp_post", -6.5, 5.5, 160], ["lamp_post", 3.4, 9.6, 0], ["lamp_post", 15.5, 0.8, 0], ["lamp_post", -13.6, 6, 180], ["lamp_post", 9.6, -10.5, 180],
		["oak_big", -10.5, -7, 0], ["oak_gold", 16.5, 7.6, 0], ["oak", -8, 16.5, 0], ["oak_gold", 9.8, -18, 0], ["garden", -14.6, 17, 20],
		["fence", 17, -9.8, 8], ["fence", 13.7, -10.4, 12], ["fence", -21, 9.4, 0], ["fence", 15.6, 18.4, 60], ["flowers", 1.9, 1.6, 0], ["flowers_red", -2, -1.8, 0], ["flowers", 7.4, -9.6, 40], ["flowers_blue", -8, -10.2, 0], ["signpost", 4.2, 14.4, 30],
	],
	&"frost_village": [
		["house_snow", -8.5, -7, 35], ["house_snow", -1, -11.5, 0], ["house_snow", -12, 3, 85], ["house_snow", 10.5, -1.5, -60], ["campfire", 0, 0, 0],
		["stall_blue", 4.4, -7.4, -10], ["lamp_post", -3.8, -4.8, 180], ["lamp_post", 5.4, 1.6, 0], ["lamp_post", -5.8, 5.4, 180], ["pine_snow", -5, -13, 0], ["pine_snow", 12, 4.2, 0], ["pine_snow", -12, 8.4, 0],
		["snow_pile", 3.4, -10.4, 0], ["snow_pile", -10.4, -1.6, 60], ["signpost", 2.4, 8.2, 0], ["fence", -7.6, 10.6, 20], ["boulder_snow", 8.6, 8.4, 0],
	],
	&"harbour": [
		["house_stilt", -9.5, -6.5, 55], ["house_stilt", 0.5, -10.5, 5], ["house_stilt", -11, 7.5, 100], ["boat", -4.8, 9.4, 40], ["boat", -6.6, 11.6, 60], ["net_rack", 5.2, -6.6, -20], ["net_rack", 2.4, 9.8, 160],
		["stall_blue", 6.8, -2.8, -80], ["campfire", 0, 1.2, 0], ["lamp_post", -4.4, -5, 180], ["lamp_post", 4.4, 3.4, 0], ["lamp_post", -6, 3.6, 180], ["barrel_large", 3.6, -8.6, 0], ["barrel_small_stack", -6.2, -9, 30], ["crates_stacked", 9.6, -6, 20],
		["wind_pine", 10.4, -9.4, 0], ["wind_pine", 9, 11.2, 40], ["reed", -10.8, 2.2, 0], ["reed", -8.8, 12.6, 0], ["signpost", 1.6, -4.2, 90],
	],
	&"ash_inn": [
		["house_dust", -3.6, -9.4, 5], ["house_dust", -11, -1, 88], ["house_dust", 8.6, -7.6, -25], ["stall", 3.4, -6.6, 0], ["campfire", 0.6, 0.4, 0], ["cart", 8.4, 2.6, -40], ["hay", 10.6, -1.8, 0], ["well", -4.2, 6.8, 0],
		["lamp_post", -6.4, -5.4, 180], ["lamp_post", 4.6, 2.8, 0], ["lamp_post", -7.6, 3.6, 180], ["crates_stacked", 1.4, -8.6, 10], ["barrel_large", 0.2, -7.8, 0], ["keg", 5.8, -8.8, 40],
		["dead_tree", 11, 6.6, 0], ["boulder_warm", -9.6, 7.8, 0], ["signpost", 3.2, 6.6, 0], ["tent", 6.6, 8.6, 40],
	],
	&"moss": [
		["house_root", -6.4, -9, 15], ["house_root", -11, 1.6, 80], ["house_root", 10.2, -3.6, -50], ["giant_mushroom", 3.8, -10.6, 0], ["giant_mushroom", -9.6, 8.6, 0], ["garden", 6.4, 3.4, 15], ["garden", -4.4, 7.8, 95], ["stall_green", -0.6, -6.6, 0],
		["campfire", 0.6, 0.8, 0], ["lamp_post", -4.2, -2.8, 180], ["lamp_post", 3.4, -3.8, 0], ["mushrooms", -7.6, -4.8, 0], ["mushrooms", 6, -8.2, 0], ["fern", 8.4, 7.8, 0], ["fern", -3, -10.8, 0], ["water_wheel", 11.4, 4.4, 80], ["oak", 9.4, 9.6, 0], ["signpost", 1.8, 9.4, 0],
	],
	&"crypt": [
		["gate_crypt", 0, -5, 0], ["grave", -6, 1.5, 10], ["grave_cross", -7.8, -0.6, 0], ["grave_broken", -4.8, 4.2, -14], ["grave", -8, 4.4, 6], ["grave_cross", 5.4, 1.4, 0], ["grave", 7.6, -0.4, -8], ["grave_broken", 8.2, 2.8, 20], ["dead_tree", -8.6, -4, 0], ["dead_tree", 9, -3.4, 90], ["lamp_post", -2.4, 4.4, 180], ["fence", -6.4, 7.4, 20], ["grave", -5.4, -1.2, 0],
	],
	&"frost": [
		["gate_frost", 0, -4.5, 0], ["frozen_statue", -4.6, 1, 20], ["frozen_statue", 4.8, 0.6, -20], ["ice_crystal_large", 7.6, 3, 0], ["ice_crystal", -7.6, 3.8, 0], ["snow_pile", 2.8, 6.8, 0], ["snow_pile", -4.4, 6.6, 30], ["ice_shards", 2.4, 1.8, 0],
	],
	&"sunken": [
		["gate_sunken", 0, -4.5, 0], ["sunken_statue", -5.6, 0.6, 15], ["statue_head", 5.4, 3, -30], ["coral", 6.4, -2.4, 0], ["coral_tube", -6.6, 3.8, 0], ["sunken_pillar", 7.6, 0.6, 0], ["seaweed", -4, -2.6, 0], ["seaweed", 4, -3.8, 0], ["sea_grass", 2, 5.4, 0], ["amphora", -2.8, 4.4, 0], ["reed", 8.4, 5.4, 0],
	],
	&"void": [
		["gate_void", 0, -4.5, 0], ["void_crystal", -5.6, 1.4, 0], ["void_crystal", 6.2, -0.6, 0], ["obelisk", -6.6, -3.4, 0], ["obelisk", 6.6, -4.2, 0], ["void_shards", 2.6, 2.4, 0], ["void_shards", -2.8, 4.6, 60], ["void_tree", 8.4, 3.2, 0], ["void_tree", -8.8, 4.2, 40],
	],
	&"ash": [
		["gate_ash", 0, -5.5, 0], ["war_wreck", -7, 1.2, 30], ["ruin_pillar", 6.8, 0, 0], ["fallen_column", 5.4, 5, 20], ["brazier", -2.8, 1.2, 0], ["brazier", 2.8, 1.2, 0], ["magma_rock", 8.4, 3.8, 0], ["char_tree", -8.4, 5, 0], ["ash_drift", 2.4, 6.8, 0], ["broken_tablet", -4.4, 5.6, 0],
	],
	&"grove": [
		["gate_grove", 0, -4.5, 0], ["giant_mushroom", -6.4, 0.8, 0], ["giant_mushroom", 7, -1.4, 40], ["mushrooms", 4.2, 2.8, 0], ["mushrooms", -3.6, 4.4, 0], ["fern", 6.4, 4.4, 0], ["fern", -6.6, 4.8, 0], ["flesh_bulb", -4.4, -1.6, 0], ["root_knot", 5, 7, 0],
	],
	&"origin": [
		["gate_origin", 0, -4.5, 0], ["broken_giant", -8, 1.6, 40], ["astrolabe", 7.6, 1.8, 0], ["star_shards", -4.2, 5.4, 0], ["star_shards", 5.6, 5.8, 80], ["origin_pillar", -9, -4.6, 0], ["origin_pillar", 9, -4.6, 0],
	],
	&"ink": [
		["gate_ink", 0, -4, 0], ["ink_pine", -6, -1.6, 0], ["ink_pine", 7.6, -3.4, 70], ["ink_stone", 5.6, 2.2, 0], ["bamboo", -7.8, 3.4, 0], ["bamboo", -9, 0.6, 60], ["ink_scrolls", 3.2, -2, 0], ["ink_blot", -2.6, 3.6, 0], ["ink_blot", 2.4, 5.6, 50], ["ink_lamp", -3.6, 0.6, 0],
	],
	&"pit": [
		["gate_pit", 0, -4.5, 0], ["dead_tree", -8, 2.4, 0], ["boulder_dark", 7.6, 2.6, 0], ["grave_broken", 5.2, 5, 0], ["grave_cross", -5.4, 5.4, 0], ["sword_shield_broken", -2.8, 3.2, 30], ["sword_shield_broken", 3.4, 2.6, 100],
	],
	&"star_hill": [
		["oak_big", -5.4, -4.6, 0], ["trilith", 5.4, -5.2, -30], ["fallen_star", 0.4, -4.6, 0], ["telescope", 5.8, -1.2, -35], ["wish_line", -6.6, -1.4, 70], ["wish_line", 3.2, -7, 10], ["star_shards", -2, -6.4, 50], ["flowers_blue", 0.8, -1.8, 0], ["flowers_blue", -4.4, 1.2, 30], ["flowers", 2.6, 1.4, 0], ["tent", -5.8, 1.8, 60], ["campfire", -2.2, 1.6, 0], ["star_shards", 2.6, -3.4, 0],
	],
	&"heroes": [
		["name_stone", 0, -0.6, 45], ["hero_plinth", -4.6, 5.1, 138], ["hero_plinth", -6.1, 3.2, 118], ["hero_plinth", -6.8, 0.8, 97], ["hero_plinth", -6.7, -1.6, 77], ["hero_plinth", -5.7, -3.9, 56],
		["hero_plinth", -4.0, -5.6, 36], ["hero_plinth", -1.8, -6.7, 15], ["hero_plinth", 0.7, -6.9, -6], ["hero_plinth", 3.0, -6.2, -26], ["hero_plinth", 5.0, -4.7, -46],
		["oak_gold", -9, -4.4, 0], ["oak_gold", -3.2, -9.6, 60], ["lamp_post", -2, 7.8, 180], ["lamp_post", 7.4, 1.8, 0], ["flowers", -3, -3, 0], ["flowers_blue", 1.8, -4, 40], ["flowers", 3.4, 2.6, 0], ["flowers_blue", -4.2, 1.2, 70],
	],
	&"home": [
		["house", -1.6, -6.4, 14], ["oak_big", -8.4, -5.4, 0], ["oak_gold", -9.4, 3.4, 40], ["lamp_post", 3.6, -4.6, 0], ["lamp_post", -6.8, 8.2, 180], ["fence", 4.6, -8.6, 24], ["fence", -9.6, -1.2, 92], ["hay", 2.6, -7.6, 0],
		["flowers", -4.2, -3.4, 0], ["flowers_red", 0.9, -3.6, 40], ["flowers_blue", -8.6, 0.8, 0], ["flowers", 7.4, 7.0, 0], ["flowers_blue", -1.4, 9.2, 60],
	],
	&"three_stones": [
		["trilith", 0, -4.6, 0], ["trilith", -5.2, -0.8, 65], ["trilith", 5, -1.4, -60], ["plinth", 0, 0.4, 0], ["flowers", 1.6, 1.8, 0], ["grave_broken", -3.4, 4.2, 0],
	],
	&"wreck": [
		["cart", -3.4, -3, 70], ["cart", 3.4, -4.4, -30], ["tent", -5.4, 1.4, 90], ["campfire", 0, 0.4, 0], ["crates_stacked", 5.6, -1.4, 0], ["trunk_large_A", 0.8, -4.6, 0], ["barrel_large", 5.2, 1.4, 0], ["dead_tree", -6.4, -4.4, 0], ["sword_shield_broken", 2.4, 2.2, 0],
	],
	&"cape": [
		["lighthouse", -1, -4.6, 20], ["boat", -6, 2.4, 100], ["wind_pine", 6, -3.6, 0], ["net_rack", 5, 1.8, -60], ["reed", -6.8, -1.4, 0], ["flowers_blue", 1.8, 1, 0],
	],
	&"frozen_lake": [
		["frozen_statue", -0.6, -7.6, 0], ["ice_crystal_large", -8, -2.4, 0], ["ice_crystal", 6.8, -3.6, 0], ["pine_snow", -7.4, 5, 0], ["snow_pile", 1.6, 7.2, 0], ["ice_shards", -5.6, -5.6, 0], ["ice_crystal", -4.4, 6.6, 40], ["boulder_snow", 5.8, -6.4, 0], ["ice_shards", 7, 1.8, 70],
	],
	&"spring": [
		["spring_rock", 0.2, -5.9, 0], ["oak_gold", -5.8, -5, 0], ["oak_big", 6, -5.4, 0], ["lotus", -1.7, -2.5, 0], ["lotus", 2, -1.2, 80], ["lotus", 1.2, -3.4, 200], ["flowers", -4.2, -2.6, 0], ["flowers_blue", -4.4, -0.8, 40], ["flowers_red", -3.6, 1.0, 0], ["flowers", -2.4, 2.6, 90], ["flowers_blue", 2.6, 2.6, 0], ["flowers_red", 4.0, 0.8, 30], ["flowers", 4.6, -1.0, 0], ["flowers_blue", 4.4, -3.0, 70], ["flowers_red", -5.6, 1.6, 20], ["flowers", 5.8, 2.4, 0], ["flowers_blue", -4.6, 3.6, 0], ["flowers", 0.6, 4.6, 10], ["flowers_red", -6.2, -1.8, 50], ["flowers_red", 6.2, -2.2, 0], ["reed", -3.2, -4.4, 0], ["reed", 3.4, -4.6, 50],
	],
}

## 던전을 돌파하면 그 곁에 돌아오는 것들. 자리는 세계를 구울 때 함께 비워 둔다.
## text는 돌아온 날의 알림이다.
const GROWTH: Dictionary[StringName, Dictionary] = {
	&"crypt": {"place": &"guild", "text": "등불마을에 꽃시장이 섰다", "pieces": [["flower_cart", -1.4, 17.2, 170], ["flowers", 1.2, 18, 0], ["flowers_red", -3.8, 16.4, 30], ["flowers_blue", 0.6, 15.6, 60], ["lamp_post", 2.4, 17, 0]]},
	&"frost": {"place": &"frost_village", "text": "서리목에 해빙 잔치가 열렸다", "pieces": [["snowman", -3.4, 9.2, 30], ["ice_lamp", 5, 11, 0], ["ice_lamp", -8.4, -0.6, 0], ["wish_line", 7.6, 4.6, -40], ["ice_lamp", -0.8, 6.4, 0]]},
	&"sunken": {"place": &"harbour", "text": "소금나루에 고깃배가 돌아왔다", "pieces": [["sail_boat", 11.4, 1.6, -55], ["net_rack", 7.4, 6.4, -30], ["crates_stacked", 8.4, -10.4, 0], ["barrel_large", 7.2, -11.2, 0], ["wish_line", -8.8, 1, 60]]},
	&"void": {"place": &"three_stones", "text": "세 문지기의 돌에 순례자가 돌아왔다", "pieces": [["flag_pole", -6.6, 4.6, 0], ["flag_pole", 1.6, 6.4, 20], ["flag_pole", 4.4, -7.6, 0], ["campfire", -4.6, 1.9, 0], ["tent", -7.4, 1.4, 90]]},
	&"ash": {"place": &"ash_inn", "text": "재의 여관에 풍차가 다시 돈다", "pieces": [["windmill", -3.4, 11.2, 25], ["sunflowers", 2.8, 10.6, 0], ["sunflowers", -9.2, -9, 40], ["hay", 0.6, 11.4, 0]]},
	&"grove": {"place": &"moss", "text": "이끼골에 온실이 숨을 쉰다", "pieces": [["greenhouse", -1.2, 12.2, 0], ["sunflowers", 5, 11, 0], ["flowers_red", -3.6, 10.6, 0], ["flowers", 2.2, 12.6, 30], ["lamp_post", 2.4, 9.8, 0]]},
	&"origin": {"place": &"guild", "text": "등불마을에 별의 종탑이 섰다", "pieces": [["bell_tower", -17, 2, 60], ["star_shards", -15.4, 4.6, 0], ["flowers_blue", -18.8, 4, 0], ["flowers", -14.8, 0.2, 40]]},
	&"ink": {"place": &"wreck", "text": "멈춘 수레에 화공들이 자리를 폈다", "pieces": [["easel", -1.4, 5.6, 20], ["tent", -6, 5.8, 110], ["ink_lamp", 1.8, 6.4, 0], ["ink_scrolls", 6.6, -0.4, -60], ["flowers_red", -3.4, 6.6, 0]]},
}


static func mesh_name(piece: String) -> String:
	return piece if ResourceLoader.exists("res://assets/dungeon/%s.glb" % piece) else "gen_" + piece


static func is_grass(mesh: String) -> bool:
	return mesh.begins_with("gen_tuft") or mesh.begins_with("gen_flowers") or mesh in ["gen_reed", "gen_sea_grass", "gen_seaweed"]
