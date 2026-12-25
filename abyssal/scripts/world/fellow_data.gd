class_name FellowData
extends Resource
## 동행: 다른 직업의 주인공도 이 세계를 걷고 있다. 만나서 청하면 던전에 함께 내려간다.
## 대사는 tools/fellows.txt(저마다의 말)와 tools/pairs.txt(두 사람의 장면)에 적는다.

## 함께 가면 금화를 나눈다.
const SHARE := 0.8
## 함께 이만큼 돌파하면 속마음을 나누고, 그 뒤로 더 자주 돕는다.
const BOND_AFTER := 2

@export var id: StringName
@export var place: StringName
## 지금 직업으로 이만큼 돌파해야 나타난다.
@export var after := 1
@export var aid_name := ""
@export_multiline var aid_note := ""
@export_multiline var script_text := ""

var _scenes: Dictionary[String, PackedStringArray] = {}


static func of(who: StringName) -> FellowData:
	return Database.table("fellows").get(who)


## 지금 직업의 여정에 함께하는 이. 없으면 빈 이름.
static func chosen() -> StringName:
	var who := StringName(Profile.fellows.get(String(Profile.class_id), ""))
	return who if who and of(who) and of(who).is_around() else &""


static func all() -> Array[FellowData]:
	var out: Array[FellowData] = []
	out.assign(Database.table("fellows").values())
	out.sort_custom(func(a: FellowData, b: FellowData) -> bool: return a.after < b.after or (a.after == b.after and String(a.id) < String(b.id)))
	return out


func is_around() -> bool:
	return id != Profile.class_id and StoryData.won() >= after


func story() -> StoryData:
	return StoryData.of(id)


func wear() -> ClassData:
	return Database.player_class(id)


func color() -> Color:
	return story().partner_color


func choose() -> void:
	Profile.fellows[String(Profile.class_id)] = String(id)


static func part() -> void:
	Profile.fellows.erase(String(Profile.class_id))


# --- 사이 ---

func key(what: String) -> String:
	return "with.%s.%s" % [id, what]


func has_met() -> bool:
	return Profile.has_seen(key("meet"))


## 함께 돌파한 횟수.
func together() -> int:
	return Profile.story.get(String(Profile.class_id), {}).get(key("wins"), 0)


func add_win() -> void:
	Profile.story.get_or_add(String(Profile.class_id), {})[key("wins")] = together() + 1


func is_bonded() -> bool:
	return Profile.has_seen(key("bond"))


## 지금 나눌 이야기. 없으면 빈 글.
func next_scene() -> String:
	if not has_met():
		return "meet"
	return "bond" if together() >= BOND_AFTER and not is_bonded() else ""


# --- 대사 ---

## 저마다의 말은 "crypt"처럼, 두 사람의 장면은 "meet", "bond"로 부른다.
func lines(scene: String, me: StringName = Profile.class_id) -> Array[Dictionary]:
	_read()
	var name := "%s.%s" % [me, scene] if scene in ["meet", "bond"] else scene
	var mine := StoryData.of(me)
	var theirs := story()
	var out: Array[Dictionary] = []
	for text: String in _scenes.get(name, PackedStringArray()):
		var entry := StoryData.parse_say(text, mine.hero)
		match entry.who:
			mine.hero: entry.color = StoryData.MINE
			mine.partner: entry.color = mine.partner_color
			theirs.partner: entry.color = theirs.partner_color
			_: entry.color = Color(0.75, 0.9, 0.7)
		# "카일"이라 적어도 이름표에는 이야기의 이름 그대로 나온다.
		for hero: String in [mine.hero, theirs.hero]:
			if hero.begins_with(entry.who):
				entry.who = hero
				entry.color = StoryData.MINE if hero == mine.hero else Color(0.75, 0.9, 0.7)
		out.append(entry)
	return out


func has_scene(scene: String) -> bool:
	_read()
	return _scenes.has(scene)


func _read() -> void:
	if _scenes:
		return
	var name := ""
	for line in script_text.split("\n", false):
		if line.begins_with("["):
			name = line.substr(1, line.length() - 2)
			_scenes[name] = PackedStringArray()
		else:
			_scenes[name].append(line)


## 대화 창에 비칠 얼굴.
func guest() -> NpcData:
	var face := NpcData.new()
	face.id = StringName("fellow_" + id)
	face.display_name = story().hero
	face.body = id
	face.show_weapon = true
	face.height = 1.0
	face.idle = wear().idle_anim
	return face
