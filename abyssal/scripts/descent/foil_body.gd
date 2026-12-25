class_name FoilBody
extends CharacterVisual
## 그늘의 몸: 그 직업의 모습을 그대로 베껴 혼령으로 입힌다. 나의 그늘이면 지금 손에 든 무기까지 베낀다.

static var whose: StringName = &"knight"


func setup(_model: PackedScene, _hidden: Array[String], _right: PackedScene, _left: PackedScene, rim: Color, model_scale := 1.0, _body: Mesh = null) -> void:
	var wear := Database.player_class(whose)
	super.setup(wear.model, wear.hidden_nodes, wear.right_hand, wear.left_hand, rim, wear.height * model_scale, wear.body)
	decorate(wear)
	var weapon := Database.item(wear.start_items[0])
	var worn: Variant = Profile.equipped.get("weapon") if whose == Profile.class_id else null
	if worn:
		weapon = ItemFactory.data(worn)
	for part in weapon.show_nodes:
		set_part_visible(part, true)
	hold_weapon(weapon)
	make_spirit(rim, 0.5, false, 0.75)
