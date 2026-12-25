class_name Daily
## 오늘의 판. 날짜 하나가 시드와 직업과 운명과 밤을 정한다. 그날은 누구나 같은 길, 같은 문, 같은 카드를 만난다.
## 모두 그 직업의 처음 장비로 겨루고, 아직 열지 않은 카드도 나온다. 기록으로 남는 것은 그날의 첫 판뿐이다.
## 서버가 없으므로 순위표는 없다. 결과를 글로 복사해 주고받는다.

const LINK := "https://pjh972635-crypto.github.io/momonga-run/abyssal-web/"
## 요일마다의 밤. 월요일이 가장 얕고 일요일이 가장 깊다.
const NIGHTS: Array[int] = [6, 0, 1, 2, 3, 4, 5]
const WEEKDAYS: Array[String] = ["일", "월", "화", "수", "목", "금", "토"]
## 이만큼의 날만 남긴다.
const KEEP := 60
const DAY := 86400
## 한 걸음에 잃은 체력(%)이 이보다 적으면 그 색이다.
const MARKS := [[15, "🟩", Color(0.45, 0.82, 0.5)], [40, "🟨", Color(0.95, 0.82, 0.4)], [75, "🟧", Color(0.98, 0.58, 0.28)], [1 << 30, "🟥", Color(0.92, 0.3, 0.3)]]

## 이제 내려갈 판이 며칠의 판인가. 무대가 서면서 가져간다. 비어 있으면 여느 판이다.
static var next := ""
## 시험에서 쓰는 날짜
static var forced := ""


static func today() -> String:
	return forced if forced else Time.get_date_string_from_system()


## 1970년부터 며칠째인가.
static func count_of(day: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(day)) / DAY


static func seed_of(day: String) -> int:
	return maxi(1, hash("abyssal " + day) & 0x7fffffff)


## 열흘이면 열 직업을, 열이틀이면 열두 운명을 모두 한 번씩 만난다.
static func class_of(day: String) -> StringName:
	return _turn(ClassMenu.ordered().map(func(c: ClassData) -> StringName: return c.id), day, "class")


static func destiny_of(day: String) -> StringName:
	return _turn(Destiny.TABLE.keys(), day, "fate")


static func _turn(all: Array, day: String, what: String) -> StringName:
	var number := count_of(day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([what, number / all.size()])
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var held: Variant = all[i]
		all[i] = all[j]
		all[j] = held
	return all[number % all.size()]


static func weekday_of(day: String) -> int:
	return Time.get_datetime_dict_from_datetime_string(day, true).weekday


static func night_of(day: String) -> int:
	return NIGHTS[weekday_of(day)]


static func title_of(day: String) -> String:
	var date := Time.get_datetime_dict_from_datetime_string(day, false)
	return "%d월 %d일 (%s)" % [date.month, date.day, WEEKDAYS[weekday_of(day)]]


# --- 떠나기와 돌아오기 ---

## 떠날 채비를 한다. 하던 판이 있으면 그 자리에서 잇는다. 직업은 무대가 서면서 빌려 입는다.
static func start() -> void:
	var page := Bookmark.read(true)
	next = page.daily if page else today()
	DescentStage.resume = not page.is_empty()
	Run.region_id = Run.DESCENT


## 어제까지 끝내지 못한 판은 거기까지 내려간 것으로 적는다.
static func tidy() -> void:
	var page := Bookmark.read(true)
	if page and page.daily != today():
		Bookmark.forfeit(true)


## 그날의 첫 판이면 기록하고 참을 돌려준다.
static func settle(day: String, steps: int, won: bool, time: int, luck: Dictionary, trail: Array) -> bool:
	if Profile.daily.has(day):
		return false
	Profile.daily[day] = {"step": steps, "won": int(won), "time": time, "draws": int(luck.get("draws", 0)), "jackpots": int(luck.get("jackpots", 0)), "best": int(luck.get("best", 0)), "trail": trail.duplicate()}
	Profile.tally("dailies")
	var days := Profile.daily.keys()
	days.sort()
	for old: String in days.slice(0, maxi(0, days.size() - KEEP)):
		Profile.daily.erase(old)
	Profile.totals.day_streak = maxi(Profile.totals.get("day_streak", 0), streak(day))
	return true


static func record(day: String) -> Dictionary:
	return Profile.daily.get(day, {})


## 이날까지 며칠을 이어서 내려갔는가. 아직 내려가지 않은 날은 끊긴 것으로 치지 않는다.
static func streak(day := today()) -> int:
	var number := count_of(day)
	if not Profile.daily.has(day):
		number -= 1
	var days := 0
	while Profile.daily.has(Time.get_date_string_from_unix_time(number * DAY)):
		days += 1
		number -= 1
	return days


# --- 글로 옮기기 ---

static func mark(lost: int) -> Array:
	for one: Array in MARKS:
		if lost < one[0]:
			return one
	return MARKS.back()


## 친구에게 보낼 글. 막마다 한 칸을 띄운다.
static func share(day: String) -> String:
	var mine := record(day)
	if mine.is_empty():
		return ""
	var row := ""
	for i in mine.trail.size():
		if i and i % DescentPlan.PACE == 0 and i <= DescentPlan.LAST:
			row += " "
		row += mark(mine.trail[i])[1]
	if not mine.won:
		row += "💀"
	return "\n".join([
		"ABYSSAL 오늘의 판  %s" % title_of(day),
		"%s · %s · %s" % [Database.player_class(class_of(day)).display_name, Destiny.TABLE[destiny_of(day)].name, Night.title(night_of(day))],
		row,
		"%s   뽑기 %d · 잭팟 %d" % ["끝까지 내려갔다  %d분 %02d초" % [mine.time / 60, mine.time % 60] if mine.won else "%d걸음에서 멈췄다" % mine.step, mine.draws, mine.jackpots],
		LINK])
