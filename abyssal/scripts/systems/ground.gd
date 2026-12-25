extends Node
## 지형의 높이. 판정과 길찾기는 평면에서 하고, 보이는 것만 높이만큼 들어 올린다.
## 무대나 구역에 놓이는 것은 저절로 그 자리의 높이로 올라간다.

const TEXELS := 8
## 이보다 높이 차이가 나면 칼이 닿지 않고, 높은 쪽이 유리하다.
const HIGH := 1.2
const HIGH_GROUND := 1.15

var layout: DungeonLayout
var _host: Node
var _flat: ImageTexture


func _ready() -> void:
	var image := Image.create(1, 1, false, Image.FORMAT_RH)
	image.fill(Color.BLACK)
	_flat = ImageTexture.create_from_image(image)
	reset()
	get_tree().node_added.connect(_on_node_added)


## 이 무대의 지형을 쓴다.
func use(next: DungeonLayout, host: Node) -> void:
	layout = next
	_host = host
	if layout is WorldLayout:
		RenderingServer.global_shader_parameter_set(&"ground_map", ImageTexture.create_from_image(layout.height_image()))
		RenderingServer.global_shader_parameter_set(&"ground_rect", layout.height_rect())
		return
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for cell in layout.cells:
		low = low.min(cell)
		high = high.max(cell)
	low -= Vector2i.ONE
	high += Vector2i.ONE
	var size := (high - low + Vector2i.ONE) * TEXELS
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RH)
	image.fill(Color.BLACK)
	for cell in layout.cells:
		var from := (cell - low) * TEXELS
		if not layout.ramps.has(cell):
			image.fill_rect(Rect2i(from, Vector2i.ONE * TEXELS), Color(layout.levels.get(cell, 0) * DungeonLayout.STEP, 0, 0))
			continue
		for y in TEXELS:
			for x in TEXELS:
				var at := (Vector2(cell) + (Vector2(x, y) + Vector2(0.5, 0.5)) / TEXELS - Vector2(0.5, 0.5)) * DungeonLayout.CELL
				image.set_pixel(from.x + x, from.y + y, Color(layout.height_at(Vector3(at.x, 0, at.y)), 0, 0))
	for cell in layout.pits:
		image.fill_rect(Rect2i((cell - low) * TEXELS, Vector2i.ONE * TEXELS), Color(layout.base_of(cell), 0, 0))
	var corner := (Vector2(low) - Vector2(0.5, 0.5)) * DungeonLayout.CELL
	RenderingServer.global_shader_parameter_set(&"ground_map", ImageTexture.create_from_image(image))
	RenderingServer.global_shader_parameter_set(&"ground_rect", Vector4(corner.x, corner.y, size.x * DungeonLayout.CELL / TEXELS, size.y * DungeonLayout.CELL / TEXELS))


func reset() -> void:
	layout = null
	_host = null
	RenderingServer.global_shader_parameter_set(&"ground_map", _flat)
	RenderingServer.global_shader_parameter_set(&"ground_rect", Vector4(0, 0, 1, 1))


func height(pos: Vector3) -> float:
	return layout.height_at(pos) if layout else 0.0


## 평면의 자리를 눈에 보이는 자리로.
func lifted(pos: Vector3) -> Vector3:
	return pos + Vector3.UP * height(pos)


## 화면에 보이는 발밑. 움직이는 중에도 부드럽다.
func feet(who: Node3D) -> Vector3:
	var origin := who.get_global_transform_interpolated().origin
	return origin + Vector3.UP * (who.lift if who is Combatant else height(origin))


## 방 안의 2층이나 그 계단 위인가.
func is_raised(pos: Vector3) -> bool:
	return layout != null and layout.raised.has(layout.cell_at(pos))


## 지금 무대의 구덩이에 담긴 것.
func pit_region() -> StringName:
	return layout._region.id if layout and layout._region else &"crypt"


## 구덩이에서 가장 가까운 바닥.
func shore(pos: Vector3) -> Vector3:
	var cell := layout.cell_at(pos)
	var best := pos
	var least := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var other := cell + Vector2i(x, y)
			var away := DungeonLayout.to_world(other).distance_to(pos * Vector3(1, 0, 1))
			if layout.cells.get(other, -1) == layout.pits.get(cell, -2) and away < least:
				least = away
				best = DungeonLayout.to_world(other)
	return best


func is_pit(pos: Vector3) -> bool:
	return layout != null and layout.pits.has(layout.cell_at(pos))


## 낭떠러지를 만나지 않고 곧장 걸어갈 수 있는가.
func walkable(from: Vector3, to: Vector3) -> bool:
	if layout == null or layout.raised.is_empty() and layout.pits.is_empty():
		return true
	var way := (to - from) * Vector3(1, 0, 1)
	var steps := ceili(way.length() / 0.5)
	var cell := layout.cell_at(from)
	for i in steps:
		var next := layout.cell_at(from + way * float(i + 1) / steps)
		if next == cell:
			continue
		var dir := next - cell
		if absi(dir.x) + absi(dir.y) == 1:
			if not layout.passable(cell, dir):
				return false
		# 모서리를 스치면 두 길 가운데 하나는 이어져야 한다.
		elif absi(dir.x) == 1 and absi(dir.y) == 1:
			var x := Vector2i(dir.x, 0)
			var y := Vector2i(0, dir.y)
			if not (layout.passable(cell, x) and layout.passable(cell + x, y)) and not (layout.passable(cell, y) and layout.passable(cell + y, x)):
				return false
		cell = next
	return true


## 몸의 폭까지 생각해 곧장 걸어갈 수 있는가. 계단 어귀의 모서리에 걸리지 않게 한다.
func strolls(from: Vector3, to: Vector3, radius: float) -> bool:
	if layout == null or layout.raised.is_empty() and layout.pits.is_empty():
		return true
	var side := ((to - from) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * (radius + 0.15)
	return walkable(from, to) and walkable(from + side, to + side) and walkable(from - side, to - side)


## a가 b보다 한 층 위에 있는가.
func above(a: Combatant, b: Combatant) -> bool:
	return layout != null and height(a.global_position) - height(b.global_position) > HIGH


func apart(a: Vector3, b: Vector3) -> bool:
	return layout != null and absf(height(a) - height(b)) > HIGH


## 화면의 광선이 닿는 땅을 평면의 자리로 돌려준다.
func pick(origin: Vector3, ray: Vector3, guess: float, over := 0.8) -> Vector3:
	var level := guess
	var hit := Vector3.INF
	for i in 4:
		var found: Variant = Plane(Vector3.UP, level + over).intersects_ray(origin, ray)
		if found == null:
			return hit
		hit = found
		var real := height(hit)
		if absf(real - level) < 0.05:
			break
		level = lerpf(level, real, 0.8)
	hit.y = 0.0
	return hit


# --- 저절로 들어 올리기 ---

func _on_node_added(node: Node) -> void:
	if layout == null or node is not Node3D or node is Combatant or node is Projectile or not is_instance_valid(_host):
		return
	var parent := node.get_parent()
	if parent == _host or parent.has_meta(&"ground") or parent is CombatRoom:
		if node is Camera3D or node is CameraRig or node is DungeonBuilder or node is CombatRoom or node is RegionWeather or node.has_meta(&"grounded"):
			return
		_lift.call_deferred(node.get_instance_id())


## 붙자마자 사라지는 것도 있어 번호로 찾는다.
func _lift(id: int) -> void:
	var node := instance_from_id(id) as Node3D
	if node == null or not node.is_inside_tree() or node.has_meta(&"grounded"):
		return
	node.set_meta(&"grounded", true)
	raise(node, height(node.global_position))


## 보이는 것만 올린다. 판정하는 몸은 평면에 그대로 둔다.
func raise(node: Node3D, by: float) -> void:
	if is_zero_approx(by):
		return
	if node is VisualInstance3D:
		node.position.y += by
		node.reset_physics_interpolation()
		return
	for child in node.get_children():
		if child is Node3D and child is not CollisionShape3D and child is not CollisionObject3D:
			child.position.y += by / maxf(node.global_basis.y.length(), 0.001)
			child.reset_physics_interpolation()
