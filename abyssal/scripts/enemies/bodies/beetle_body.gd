extends BlockBody
## 불씨 벌레: 부풀어 오르며 달아오르다 터진다.

var _body: Node3D
var _shell: MeshInstance3D


func _build() -> void:
	_body = pivot(root)
	_shell = piece(_body, "beetle_body")
	add_legs(_body, 3, Vector3(0.28, -0.08, 0.26), 0.42, "bug_upper", "bug_lower", 0.72, 0.5)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var swell := smoothstep(0.0, 1.0, t) if t >= 0.0 else 0.0
	_body.position = Vector3(0, 0.42 + absf(sin(_stride * 1.4)) * 0.08 * gait(), 0)
	_body.rotation = Vector3(0, 0, sin(_stride * 1.4) * 0.1 * gait())
	step_legs(gait(), 0.4, 0.45)
	_shell.scale = Vector3.ONE * (1.0 + swell * (0.45 + 0.1 * sin(_clock * 42.0)))
	settle(_body, 0.42, 1.0)
