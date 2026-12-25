class_name FellowSpot
extends Villager
## 불가에 앉은 다른 주인공. 말을 걸면 이야기를 나누고, 옛길에 함께 가자고 청할 수 있다.

var fellow: FellowData
var stage: CampStage
var station := {}


static func sit(camp: CampStage, who: FellowData, seat: Vector2) -> FellowSpot:
	var node := FellowSpot.new()
	node.fellow = who
	node.stage = camp
	node.data = who.guest()
	node.data.idle = &"m/sit_ground"
	node.position = Vector3(seat.x, 0, seat.y)
	var way := CampStage.FIRE - node.position
	# 불을 보되 얼굴이 이쪽으로도 보이게 조금 돌려 앉는다.
	node.data.facing = rad_to_deg(lerp_angle(atan2(way.x, way.z), PI * 0.25, 0.4))
	return node


func _ready() -> void:
	super()
	var friend := Companion.idle(fellow.id)
	friend.position = Vector3(0.8, 1.45, 0.2).rotated(Vector3.UP, PI * 0.25)
	friend.rotation.y = PI * 0.25
	add_child(friend)
	tag = stage.tags.add(position + Vector3.UP * 2.2, "")
	station = {"title": UiStyle.particle(data.display_name, "과", "와") + " 이야기한다", "pos": position, "reach": 2.5, "kind": &"fellow", "action": meet}
	stage.stations.append(station)
	refresh()


## 다음 옛길에 함께 가기로 한 이인가.
func is_chosen() -> bool:
	return FellowData.chosen() == fellow.id


func has_news() -> bool:
	return fellow.next_scene() != ""


func refresh() -> void:
	tag.text = data.display_name + ("  !" if has_news() else "   ·   함께 간다" if is_chosen() else "")
	tag.color = Color(1.0, 0.86, 0.5) if has_news() else fellow.color().lightened(0.25)


func meet() -> void:
	face(stage.player.global_position)
	stage.player.face_direction((global_position - stage.player.global_position) * Vector3(1, 0, 1))
	var scene := fellow.next_scene()
	if scene:
		Profile.see(fellow.key(scene))
		Profile.tally("fellow_" + scene)
		if scene == "bond":
			Events.toast.emit("%s 더 자주 돕는다: %s" % [UiStyle.particle(data.display_name, "이", "가"), fellow.aid_name], preload("res://assets/icons/campfire.svg"), fellow.color())
		Profile.save()
		refresh()
	var offer: Array = ["이번에는 혼자 걷겠다고 한다", part] if is_chosen() else ["옛길에 함께 가자고 한다   ·   %s: %s   ·   금화는 열에 둘을 나눈다" % [fellow.aid_name, fellow.aid_note], ask]
	stage.talk(fellow.lines(scene if scene else ("visit" if Profile.runs % 2 else "wait")), rest, [offer], data)


func ask() -> void:
	fellow.choose()
	Profile.save()
	stage.gather_fellows()
	stage.ui.hud.subtitles.say(fellow.lines("join"))
	stage._quiet = maxf(stage._quiet, 10.0)
	Sfx.play(&"secret", -6.0)


func part() -> void:
	FellowData.part()
	Profile.save()
	refresh()


func leave() -> void:
	stage.stations.erase(station)
	stage.villagers.erase(self)
	tag.text = ""
	queue_free()
