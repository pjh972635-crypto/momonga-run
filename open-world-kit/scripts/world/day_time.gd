class_name DayTime
## 세계의 시각. 걸어 다니는 동안 천천히 흐르고, 탐험을 다녀오거나 모닥불에서 쉬면 크게 흐른다.

## 게임 속 한 시간에 걸리는 초. 밤은 어두우므로 더 빨리 지나간다.
const HOUR := 42.0
const NIGHT_HOUR := 28.0
const START := 16.0
const MORNING := 7.5
const EVENING := 20.5
## 탐험 한 번에 흐르는 시간
const RUN := 5.0

## [시각, 해의 빛깔, 해의 세기, 둘레의 빛깔, 둘레의 세기, 안개와 하늘의 빛깔, 해의 높이, 해의 방향]
## 지역의 하늘에 곱한다. 밤에도 적과 길이 보여야 하므로 둘레의 빛은 크게 줄이지 않는다.
const KEYS: Array[Array] = [
	[0.0, Color(0.74, 0.82, 1.03), 0.62, Color(0.76, 0.84, 1.03), 0.74, Color(0.46, 0.52, 0.72), -56.0, 34.0],
	[4.8, Color(0.74, 0.82, 1.03), 0.6, Color(0.76, 0.84, 1.03), 0.74, Color(0.46, 0.52, 0.72), -48.0, 50.0],
	[6.4, Color(1.08, 0.8, 0.7), 0.85, Color(0.98, 0.88, 0.96), 0.9, Color(1.35, 1.02, 1.0), -34.0, 62.0],
	[9.0, Color(1.02, 0.98, 0.92), 1.0, Color(1.0, 1.0, 1.0), 1.0, Color(1.05, 1.05, 1.05), -46.0, 44.0],
	[13.0, Color(1.0, 1.0, 1.0), 1.04, Color(1.0, 1.0, 1.0), 1.0, Color(1.0, 1.0, 1.0), -56.0, 16.0],
	[16.5, Color(1.04, 0.94, 0.8), 1.02, Color(1.02, 0.98, 0.93), 1.0, Color(1.1, 1.0, 0.9), -44.0, -14.0],
	[18.8, Color(1.08, 0.83, 0.64), 0.98, Color(0.97, 0.89, 0.88), 0.92, Color(1.3, 1.0, 0.86), -30.0, -34.0],
	[20.3, Color(0.84, 0.78, 0.94), 0.55, Color(0.82, 0.82, 0.99), 0.8, Color(0.72, 0.66, 0.84), -46.0, 0.0],
	[21.5, Color(0.74, 0.82, 1.03), 0.62, Color(0.76, 0.84, 1.03), 0.74, Color(0.46, 0.52, 0.72), -56.0, 30.0],
	[24.0, Color(0.74, 0.82, 1.03), 0.62, Color(0.76, 0.84, 1.03), 0.74, Color(0.46, 0.52, 0.72), -56.0, 34.0],
]


static func at(hour: float) -> Dictionary:
	var last := KEYS[0]
	for key in KEYS:
		if key[0] >= hour:
			var share := 0.0 if key[0] == last[0] else smoothstep(0.0, 1.0, (hour - last[0]) / (key[0] - last[0]))
			return {"sun": last[1].lerp(key[1], share), "power": lerpf(last[2], key[2], share), "ambient": last[3].lerp(key[3], share), "fill": lerpf(last[4], key[4], share), "air": last[5].lerp(key[5], share), "pitch": lerpf(last[6], key[6], share), "yaw": lerpf(last[7], key[7], share)}
		last = key
	return at(0.0)


static func pass_time(delta: float) -> void:
	Profile.hour = fposmod(Profile.hour + delta / (NIGHT_HOUR if is_night(Profile.hour) else HOUR), 24.0)


static func is_night(hour: float) -> bool:
	return hour >= EVENING or hour < 5.4


## 등불이 필요한 정도. 낮에는 0, 밤에는 1.
static func dark(hour: float) -> float:
	return clampf(maxf((hour - 17.4) / 2.6, (6.8 - hour) / 1.8), 0.0, 1.0)


static func title(hour: float) -> String:
	for entry: Array in [[5.4, "밤"], [8.5, "아침"], [16.8, "낮"], [EVENING, "해 질 녘"]]:
		if hour < entry[0]:
			return entry[1]
	return "밤"
