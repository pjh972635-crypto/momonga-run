class_name FellowSpot
extends Villager
## 세계의 한곳에 머무는 다른 주인공. 말을 걸면 이야기를 나누고, 함께 가자고 청할 수 있다.

var fellow: FellowData
var stage: HubStage
var station := {}
## 나의 터의 손님상에 와 있는가
var visiting := false


static func stand(hub: HubStage, who: FellowData, pos: Vector2) -> FellowSpot:
	var node := FellowSpot.new()
	node.fellow = who
	node.stage = hub
	node.data = who.guest()
	node.data.facing = rad_to_deg((WorldPlan.PLACES[hub.near_place(WorldPlan.flat(pos))].pos - pos).angle_to(Vector2.DOWN))
	node.position = WorldPlan.flat(pos)
	return node


func _ready() -> void:
	super()
	var friend := Companion.idle(fellow.id)
	friend.position = Vector3(0.8, 1.75, 0.2).rotated(Vector3.UP, PI * 0.25) + Vector3.UP * Ground.height(position)
	friend.rotation.y = PI * 0.25
	add_child(friend)
	tag = stage.tags.add(position + Vector3.UP * 2.8, "")
	station = {"title": UiStyle.particle(data.display_name, "과", "와") + " 이야기한다", "pos": position, "reach": 2.5, "kind": &"fellow", "action": meet}
	stage.stations.append(station)
	refresh()


func has_news() -> bool:
	return fellow.next_scene() != ""


func refresh() -> void:
	tag.text = data.display_name + ("  !" if has_news() else "")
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
	stage.talk(fellow.lines(scene if scene else ("visit" if visiting else "wait")), _after, [["함께 가자고 한다   ·   %s: %s   ·   금화는 열에 둘을 나눈다" % [fellow.aid_name, fellow.aid_note], ask]], data)


func _after() -> void:
	rest()
	var key := "gift_" + String(fellow.id)
	if visiting and Profile.gathered.get(key, -1) < Profile.runs:
		Profile.gathered[key] = Profile.runs
		Profile.shards += Homestead.GIFT
		Profile.save()
		Events.toast.emit("%s 두고 간 선물   조각 +%d" % [UiStyle.particle(data.display_name, "이", "가"), Homestead.GIFT], Homestead.ICON, fellow.color())


func ask() -> void:
	fellow.choose()
	Profile.save()
	stage.gather_fellows()
	stage.ui.hud.subtitles.say(fellow.lines("join"))
	stage._quiet = maxf(stage._quiet, 10.0)
	Sfx.play(&"secret", -6.0)


func leave() -> void:
	stage.stations.erase(station)
	stage.villagers.erase(self)
	tag.text = ""
	queue_free()
