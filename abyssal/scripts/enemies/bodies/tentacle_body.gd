extends BlockBody
## 땅에서 솟은 촉수. 마디가 이어져 물결치고, 때릴 때 뒤로 젖혔다 내리꽂는다.

const SEGMENTS := 9
const LENGTH := 0.44

var _links: Array[Node3D] = []


func _build() -> void:
	paint(Color(0.14, 0.26, 0.36), Color(0.45, 0.32, 0.5), Color(0.35, 1.0, 0.85))
	var parent := root
	for i in 7:
		var angle := TAU * i / 7.0
		spike(root, 0.26, 0.6, Vector3(sin(angle) * 0.62, 0.14, cos(angle) * 0.62), Vector3(cos(angle) * 0.7, 0, -sin(angle) * 0.7), _material, 5)
	for i in SEGMENTS:
		var link := Node3D.new()
		link.position.y = LENGTH if i > 0 else 0.0
		parent.add_child(link)
		var width := lerpf(0.5, 0.12, float(i) / (SEGMENTS - 1))
		var mesh := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.bottom_radius = width
		tube.top_radius = lerpf(0.5, 0.12, float(i + 1) / (SEGMENTS - 1)) if i < SEGMENTS - 1 else 0.0
		tube.height = LENGTH * 1.12
		tube.radial_segments = 8
		tube.rings = 1
		tube.material = _material
		mesh.mesh = tube
		mesh.position.y = LENGTH * 0.5
		link.add_child(mesh)
		# 앞면의 빨판
		if i < SEGMENTS - 1:
			for x in [-0.4, 0.4]:
				block(link, Vector3.ONE * width * 0.42, Vector3(x * width, LENGTH * 0.5, width * 0.82), _glow_material if i % 3 == 2 else _light_material, Vector3(0.2, 0, PI * 0.25))
		_links.append(link)
		parent = link


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var back := 0.0
	var slam := 0.0
	if t >= 0.0:
		back = smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(0.82, 1.0, t))
		slam = smoothstep(0.82, 1.0, t) * (1.0 - smoothstep(1.3, 2.0, t))
	for i in SEGMENTS:
		var share := float(i) / SEGMENTS
		var wave := sin(_clock * 2.0 - i * 0.7) * 0.1 * (1.0 - back) * (1.0 - slam)
		_links[i].rotation = Vector3(wave - 0.05 + 0.05 * share * share * 4.0 - back * (0.18 + 0.1 * share) + slam * (0.12 + 0.24 * (1.0 - share)), 0, cos(_clock * 1.6 - i * 0.6) * 0.08)
	if _spin and t >= 0.0:
		root.rotation.y = smoothstep(0.75, 1.35, t) * TAU
	else:
		root.rotation.y = 0.0
	var depth := 1.0 - _rise
	if _dead >= 0.0:
		depth = minf(_dead * 1.1, 1.0)
	root.position.y = -3.4 * root.scale.y * depth
