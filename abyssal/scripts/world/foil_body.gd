class_name FoilBody
extends CharacterVisual
## 그늘의 몸: 지금 직업의 모습과 손에 든 무기를 그대로 베껴 혼령으로 입힌다.


func setup(_model: PackedScene, _hidden: Array[String], _right: PackedScene, _left: PackedScene, rim: Color, model_scale := 1.0, _body: Mesh = null) -> void:
	var wear := Database.player_class(Profile.class_id)
	super.setup(wear.model, wear.hidden_nodes, wear.right_hand, wear.left_hand, rim, wear.height * model_scale, wear.body)
	decorate(wear)
	var weapon := Database.item(wear.start_items[0])
	var worn: Variant = Profile.equipped.get("weapon")
	if worn:
		weapon = ItemFactory.data(worn)
	for part in weapon.show_nodes:
		set_part_visible(part, true)
	hold_weapon(weapon)
	make_spirit(rim, 0.5, false, 0.75)
