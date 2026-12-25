class_name FoilGuest
extends NpcData
## 대화 창에 비치는 그늘의 얼굴.

var tone := Color.WHITE


func dress(visual: CharacterVisual) -> void:
	super.dress(visual)
	visual.make_spirit(tone, 0.5, false, 0.75)
