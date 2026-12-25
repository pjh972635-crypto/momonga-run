class_name ModelPreview
extends SubViewportContainer
## 창 안에서 캐릭터를 입체로 보여준다. 끌어서 돌린다.

const TURN := 0.012

var visual: CharacterVisual
var look: PlayerLook

var _data: ClassData
var _stage := Node3D.new()
var _angle := deg_to_rad(18)
var _swing := 0
var _camera: Camera3D
var _close := false


static func create(box: Vector2) -> ModelPreview:
	var node := ModelPreview.new()
	node.custom_minimum_size = box
	node.stretch = true
	node.mouse_default_cursor_shape = Control.CURSOR_MOVE
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X if Controls.touch else Viewport.MSAA_4X
	node.add_child(viewport)
	viewport.add_child(node._stage)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.75, 6.2)
	camera.rotation_degrees.x = -5.0
	camera.fov = 34.0
	node._stage.add_child(camera)
	Ink.add_to(camera)
	node._camera = camera
	node._light(Vector3(-38, 32, 0), Color(1.0, 0.9, 0.76), 1.5)
	node._light(Vector3(-20, -150, 0), Color(0.5, 0.62, 1.0), 1.2)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.55, 0.58, 0.72)
	world.environment.ambient_light_energy = 0.55
	node._stage.add_child(world)
	return node


func _light(angle: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angle
	light.light_color = color
	light.light_energy = energy
	_stage.add_child(light)


## 직업이 바뀌면 모델을 새로 만들고, 같으면 옷만 갈아입힌다.
func present(data: ClassData, kit: Dictionary, looks: Dictionary) -> void:
	if data != _data:
		_data = data
		if visual:
			visual.queue_free()
		visual = CharacterVisual.new()
		_stage.add_child(visual)
		visual.rotation.y = _angle
		visual.dress(data, null)
		look = PlayerLook.new(visual, data)
		visual.loop(&"Unarmed_Idle" if _close else data.idle_anim)
		_aim()
	look.refresh(kit, looks)
	if _close:
		visual.empty_hands()


## 얼굴이 보이게 다가간다. 대화 창의 초상에 쓴다.
func close_up(angle := 14.0) -> void:
	_close = true
	_camera.rotation_degrees.x = -3.0
	_camera.fov = 23.0
	_angle = deg_to_rad(angle)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 낮은 칸에 온몸이 가득 차게 다가간다.
func stand_near() -> void:
	_camera.position = Vector3(0, 1.12, 6.2)
	_camera.rotation_degrees.x = -1.0
	_camera.fov = 22.0


## 키가 저마다 다르므로 눈높이를 재서 맞춘다.
func _aim() -> void:
	if _close:
		_camera.position = Vector3(0, visual.eye_height() + 0.02, 3.1)


## 야영지 사람을 세운다.
func present_villager(npc: NpcData) -> void:
	visual = CharacterVisual.new()
	_stage.add_child(visual)
	visual.rotation.y = _angle
	npc.dress(visual)
	_aim()


## 이야기의 짝처럼 뼈대가 없는 작은 모습을 띄운다.
func present_shape(mesh: Mesh, tilt := 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = RegionProps.material(0.45, true)
	node.rotation = Vector3(tilt, _angle, 0)
	_stage.add_child(node)
	_camera.position = Vector3(0, 0.14, 2.2)
	_camera.rotation_degrees.x = -2.0
	_camera.fov = 25.0
	var bob := node.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(node, "position:y", 0.03, 0.9)
	bob.tween_property(node, "position:y", -0.03, 0.9)


func swing() -> void:
	_swing += 1
	var ticket := _swing
	visual.attack(_data.secondary if not _data.guards else _data.combo.back())
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if is_instance_valid(self) and ticket == _swing and is_instance_valid(visual):
			visual.loop(_data.idle_anim, 1.0, 0.25))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and visual:
		_angle += event.relative.x * TURN
		visual.rotation.y = _angle
