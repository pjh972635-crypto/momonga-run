class_name DraftProps
## 초고의 소품: 기억의 패, 패의 무늬 다섯, 먹뱀의 머리, 되돌아오는 붓날.

const PAPER := Color(0.86, 0.82, 0.72, 0.12)
const INK := Color(0.07, 0.065, 0.075, 0.0)
const SEAL := Color(0.86, 0.2, 0.14, 0.7)
## 무늬마다 모양과 색이 모두 다르다. 색을 가리기 어려운 눈도 모양으로 구별한다.
const MARKS: Array[Color] = [Color(1.0, 0.72, 0.2), Color(0.35, 0.65, 1.0), Color(1.0, 0.32, 0.3), Color(0.35, 0.95, 0.5), Color(0.8, 0.5, 1.0)]


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"draft_scroll":
			for y: float in [0.25, 2.45]:
				b.shaft(Vector3(-0.85, y, 0), Vector3(0.85, y, 0), 0.09, 0.09, 6, INK, INK)
				for x: float in [-0.88, 0.88]:
					b.ball(Vector3(x, y, 0), Vector3.ONE * 0.13, SEAL, SEAL, 6, 4)
			b.box(Vector3(0, 1.35, 0), Vector3(1.45, 2.1, 0.05), PAPER)
			for x: float in [-0.68, 0.68]:
				b.box(Vector3(x, 1.35, 0.03), Vector3(0.05, 2.05, 0.03), INK)
			b.box(Vector3(0, 0.1, 0), Vector3(1.1, 0.2, 0.5), INK)
		"draft_serpent":
			b.ball(Vector3(0, 0.2, 0.2), Vector3(0.34, 0.2, 0.5), INK, Color(0.16, 0.14, 0.17, 0.0), 8, 5)
			for x: float in [-0.17, 0.17]:
				b.ball(Vector3(x, 0.32, 0.45), Vector3.ONE * 0.07, Color(1.0, 0.35, 0.2, 2.4), Color(1.0, 0.35, 0.2, 2.4), 6, 4)
			for i in 4:
				b.ball(Vector3(sin(i * 1.3) * 0.16, 0.14, -0.3 - i * 0.36), Vector3(0.27 - i * 0.05, 0.15 - i * 0.025, 0.27), INK, Color(0.14, 0.12, 0.15, 0.0), 7, 4)
		"draft_blade":
			for i in 5:
				var a := -0.9 + i * 0.45
				var c := a + 0.45
				b.shaft(Vector3(sin(a), 0, cos(a) - 0.6) * 0.62, Vector3(sin(c), 0, cos(c) - 0.6) * 0.62, 0.16 - absf(i - 2.0) * 0.045, 0.16 - absf(i - 1.0) * 0.045, 4, Color(0.95, 0.9, 0.8, 0.9), Color(1.0, 0.45, 0.3, 1.4))
		_ when piece.begins_with("draft_mark"):
			_mark(b, piece.right(1).to_int())
		_:
			return false
	return true


## 고리, 물결, 세모, 네 갈래 잎, 별. 정면(+Z)을 본다.
static func _mark(b: RegionProps.Brush, index: int) -> void:
	var tone := Color(MARKS[index], 1.5)
	match index:
		0:
			for i in 12:
				var a := TAU * i / 12.0
				var c := TAU * (i + 1) / 12.0
				b.shaft(Vector3(sin(a), cos(a), 0) * 0.42, Vector3(sin(c), cos(c), 0) * 0.42, 0.09, 0.09, 5, tone, tone)
		1:
			for row in 2:
				for i in 6:
					var x := -0.55 + i * 0.183
					b.shaft(Vector3(x, (0.12 if i % 2 else -0.12) + row * 0.42 - 0.21, 0), Vector3(x + 0.183, (-0.12 if i % 2 else 0.12) + row * 0.42 - 0.21, 0), 0.075, 0.075, 5, tone, tone)
		2:
			var corners: Array[Vector3] = [Vector3(0, 0.5, 0), Vector3(0.5, -0.38, 0), Vector3(-0.5, -0.38, 0)]
			for i in 3:
				b.shaft(corners[i], corners[(i + 1) % 3], 0.09, 0.09, 5, tone, tone)
		3:
			for i in 4:
				var way := Vector3(sin(TAU * i / 4.0 + PI * 0.25), cos(TAU * i / 4.0 + PI * 0.25), 0)
				b.ball(way * 0.3, Vector3(0.2, 0.2, 0.1), tone, tone, 7, 5)
		_:
			for i in 5:
				var a := TAU * i / 5.0
				var c := TAU * ((i + 2) % 5) / 5.0
				b.shaft(Vector3(sin(a), cos(a), 0) * 0.52, Vector3(sin(c), cos(c), 0) * 0.52, 0.07, 0.07, 5, tone, tone)
