class_name DemoGate
## 던전 문의 자리 채움. HubStage.gate_opened에 아무것도 잇지 않았을 때만 나온다.
## 돌파한 셈 치면 마을이 되살아나고, 새 사람과 탈것이 나타나는 것을 볼 수 있다.


static func open(stage: HubStage, region: StringName) -> void:
	var place := Database.region(region)
	var lines: Array[Dictionary] = [{"kind": StoryData.TELL, "who": "", "text": "%s. 이 문 너머는 비어 있다. HubStage.gate_opened 신호에 게임의 던전을 이어라." % place.display_name, "color": UiStyle.TEXT_DIM}]
	var extras: Array[Array] = []
	if place.is_open():
		extras.append(["돌파한 셈 친다", clear.bind(region)])
	stage.talk(lines, Callable(), extras)


## 던전을 돌파하고 돌아온 것으로 적고 세계를 다시 연다.
static func clear(region: StringName) -> void:
	Profile.runs += 1
	Profile.wins += 1
	Profile.record_clear(region)
	Profile.see("%s.won" % region)
	Profile.hour = fposmod(Profile.hour + DayTime.RUN, 24.0)
	Profile.save()
	Router.go(Router.HUB)
