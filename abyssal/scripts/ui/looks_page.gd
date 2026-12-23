class_name LooksPage
extends HBoxContainer
## 외형 쪽: 능력치와 무관한 의상, 머리, 등, 무기 빛, 기운을 고른다.

const LOCK := preload("res://assets/icons/padlock.svg")
const SLOT_ICONS := {"outfit": preload("res://assets/icons/robe.svg"), "head": preload("res://assets/icons/crown.svg"), "back": preload("res://assets/icons/angel-wings.svg"),
	"weapon": preload("res://assets/icons/rune-sword.svg"), "aura": preload("res://assets/icons/aura.svg")}

static var slot := "outfit"

var player: Player

var _menu: TabMenu
var _model: ModelPreview
var _note: VBoxContainer


static func create(menu: TabMenu, target: Player) -> LooksPage:
	var node := LooksPage.new()
	node.name = "Row"
	node._menu = menu
	node.player = target
	node.add_theme_constant_override(&"separation", 20)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node


func _ready() -> void:
	var owner_class := player.class_data.id
	var left := UiStyle.card(self, Vector2(480, 0))
	_model = ModelPreview.create(Vector2(440, 620))
	left.add_child(_model)
	_wear({})
	left.add_child(UiStyle.label("끌어서 돌려 볼 수 있다", UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
	var right := UiStyle.card(self, Vector2(1040, 0))
	var tabs := UiStyle.row(right, 8)
	for key: String in CosmeticData.SLOTS:
		var options := CosmeticData.options(key, owner_class)
		var open := options.filter(func(c: CosmeticData) -> bool: return c.is_unlocked()).size()
		var chip := UiStyle.chip("%s  %d/%d" % [CosmeticData.SLOTS[key], open, options.size()], func() -> void:
			slot = key
			_menu.refresh(), 170)
		if key == slot:
			chip.add_theme_color_override(&"font_color", UiStyle.GOLD)
		tabs.add_child(chip)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	right.add_child(grid)
	var worn: String = Profile.looks_of(owner_class).get(slot, "")
	grid.add_child(_tile(null, worn == ""))
	for pick in CosmeticData.options(slot, owner_class):
		grid.add_child(_tile(pick, worn == String(pick.id)))
	_note = UiStyle.column(right)
	_note.add_child(UiStyle.text("외형은 능력치에 영향을 주지 않는다. 머리 외형을 고르면 투구 대신 보인다.", UiStyle.TEXT_DIM, 17))


func _tile(pick: CosmeticData, chosen: bool) -> Button:
	var open := pick == null or pick.is_unlocked()
	var tone := ItemFactory.RARITY_COLORS[pick.rarity] if pick else UiStyle.TEXT_DIM
	var tile := UiStyle.button("", _choose.bind(pick))
	tile.custom_minimum_size = Vector2(190, 176)
	tile.add_theme_stylebox_override(&"normal", UiStyle.panel(Color(tone.r * 0.1, tone.g * 0.1, tone.b * 0.1, 0.9), UiStyle.GOLD if chosen else tone.darkened(0.5)))
	var box := UiStyle.column(tile, 0, 4)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pick and slot != "outfit" and pick.base != Color.WHITE:
		tone = pick.base.lerp(pick.trim if pick.trim != Color.WHITE else pick.base, 0.5).clamp(Color(0.25, 0.25, 0.25), Color.WHITE)
	box.add_child(UiStyle.icon(SLOT_ICONS[slot] if open else LOCK, 56, tone if open else UiStyle.TEXT_DIM))
	box.add_child(UiStyle.label(pick.display_name if pick else "기본", UiStyle.HEAD_FONT, 18, ItemFactory.RARITY_COLORS[pick.rarity] if pick and open else UiStyle.TEXT_DIM))
	var note := UiStyle.label("입는 중" if chosen else "" if open else "%s (%d/%d)" % [pick.condition(), mini(pick.current(), pick.goal_amount), pick.goal_amount], UiStyle.BODY_FONT, 14, UiStyle.GOLD if chosen else UiStyle.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	tile.mouse_entered.connect(func() -> void: _try_on(pick))
	tile.mouse_exited.connect(func() -> void: _wear({}))
	return tile


## 잠긴 외형도 미리 입어 볼 수 있다.
func _try_on(pick: CosmeticData) -> void:
	_wear({slot: String(pick.id) if pick else ""})
	UiStyle.clear(_note)
	if pick:
		_note.add_child(UiStyle.heading(pick.display_name, ItemFactory.RARITY_COLORS[pick.rarity]))
		_note.add_child(UiStyle.text(pick.note, UiStyle.TEXT_DIM))
		if not pick.is_unlocked():
			_note.add_child(UiStyle.text("해금 조건:  %s  (%d/%d)" % [pick.condition(), mini(pick.current(), pick.goal_amount), pick.goal_amount], Color(1.0, 0.75, 0.45)))


func _wear(over: Dictionary) -> void:
	var looks := Profile.looks_of(player.class_data.id).duplicate()
	looks.merge(over, true)
	_model.present(player.class_data, Profile.equipped, looks)


func _choose(pick: CosmeticData) -> void:
	if not Profile.set_look(player.class_data.id, slot, pick):
		Sfx.play(&"deny", -10.0)
		_try_on(pick)
		return
	Sfx.play(&"equip", -5.0)
	Profile.save()
	_menu.refresh.call_deferred()
