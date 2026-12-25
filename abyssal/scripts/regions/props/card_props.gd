class_name CardProps
## 증강이 불러내는 물건의 모양. 이름은 c_이름.

const IRON := Color(0.2, 0.18, 0.2)
const BRASS := Color(0.5, 0.37, 0.2)
const FLAME := Color(1.0, 0.74, 0.38)
const STAR := Color(0.72, 0.8, 1.0)
const BONE := Color(0.78, 0.74, 0.62)
const DEBT := Color(0.95, 0.36, 0.3)
const DOOR := Color(0.55, 0.74, 1.0)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"c_lantern":
			# 쇠 갓과 받침 사이에 불이 든 작은 등
			b.shaft(Vector3(0, 0.14, 0), Vector3(0, 0.26, 0), 0.15, 0.03, 6, _g(BRASS), _g(BRASS.lightened(0.15)))
			b.shaft(Vector3(0, -0.13, 0), Vector3(0, 0.14, 0), 0.12, 0.15, 6, _g(FLAME, 2.6), _g(FLAME.lightened(0.25), 3.6))
			b.shaft(Vector3(0, -0.19, 0), Vector3(0, -0.13, 0), 0.13, 0.13, 6, _g(IRON), _g(IRON))
			for i in 3:
				var turn := TAU * i / 3.0
				var out := Vector3(cos(turn), 0, sin(turn)) * 0.135
				b.shaft(out + Vector3(0, -0.15, 0), out + Vector3(0, 0.16, 0), 0.016, 0.016, 3, _g(IRON), _g(IRON))
			b.shaft(Vector3(0, 0.26, 0), Vector3(0, 0.34, 0), 0.02, 0.02, 4, _g(IRON), _g(IRON))
		"c_star":
			# 앞은 둥글고 뒤로 꼬리가 긴 별. 꼬리는 +Y
			b.ball(Vector3.ZERO, Vector3.ONE * 0.34, _g(STAR.lightened(0.4), 2.6), _g(STAR, 2.0), 8, 6)
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(cos(turn), 0, sin(turn))
				b.crystal(out * 0.12, out + Vector3.UP * 0.35, 0.44, 0.09, _g(STAR, 0.8), _g(STAR.lightened(0.3), 2.0))
			for i in 4:
				var side := Vector3(cos(i * 1.9), 0, sin(i * 1.9)) * 0.13
				b.shaft(side, side * 0.3 + Vector3.UP * (1.5 + 0.35 * i), 0.13, 0.0, 5, _g(STAR, 1.6), _g(STAR.darkened(0.3), 0.3))
		"c_bone":
			b.shaft(Vector3(0, -0.2, 0), Vector3(0, 0.12, 0), 0.05, 0.045, 5, _g(BONE.darkened(0.15)), _g(BONE, 0.1))
			b.shaft(Vector3(0, 0.12, 0), Vector3(0.03, 0.36, 0), 0.045, 0.0, 5, _g(BONE, 0.1), _g(BONE.lightened(0.2), 0.5))
			for side: float in [-0.05, 0.05]:
				b.ball(Vector3(side, -0.22, 0), Vector3.ONE * 0.06, _g(BONE), _g(BONE.lightened(0.1)), 5, 4)
		"c_debt":
			# 기울어진 저울추: 마름모 둘과 그것을 두른 고리
			b.crystal(Vector3.ZERO, Vector3.UP, 0.3, 0.13, _g(DEBT, 1.2), _g(DEBT.lightened(0.3), 2.2))
			b.crystal(Vector3.ZERO, Vector3.DOWN, 0.3, 0.13, _g(DEBT, 1.2), _g(DEBT.lightened(0.3), 2.2))
			for i in 12:
				var from := TAU * i / 12.0
				var to := TAU * (i + 1) / 12.0
				b.shaft(Vector3(cos(from), 0.12 * sin(from), sin(from)) * 0.34, Vector3(cos(to), 0.12 * sin(to), sin(to)) * 0.34, 0.022, 0.022, 4, _g(DEBT, 0.9), _g(DEBT, 0.9))
		"c_door":
			# 몸을 두르고 도는 쇠판 넷
			b.float_amount = 0.05
			for i in 4:
				var turn := TAU * i / 4.0
				var way := Basis(Vector3.UP, turn)
				b.box(way * Vector3(0, 0, 0.92), Vector3(0.46, 0.64, 0.05), _g(IRON.lightened(0.3), 0.1), way)
				b.box(way * Vector3(0, 0, 0.96), Vector3(0.34, 0.5, 0.04), _g(DOOR, 1.5), way)
				b.box(way * Vector3(0, 0.0, 0.99), Vector3(0.06, 0.16, 0.04), _g(IRON), way)
		_:
			return false
	return true
