extends PanelContainer
## Вікно досягнень у головному меню: кубок, назва, опис (і прогрес для лічильників).

signal closed

const Achievements := preload("res://scripts/achievements.gd")
const TROPHY := preload("res://assets/trophy.png")

var _header: Label
var _grid: GridContainer
var _back: Button
var _prev: Button
var _next: Button
var _page := 0
const PER_PAGE := 12


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)

	_header = Label.new()
	_header.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_color_override("font_color", Color("feae34"))
	box.add_child(_header)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 2)
	box.add_child(_grid)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 6)
	box.add_child(nav)
	_prev = Button.new()
	_prev.text = "<"
	_prev.pressed.connect(_turn.bind(-1))
	nav.add_child(_prev)
	_back = Button.new()
	_back.text = "MENU_BACK"
	_back.pressed.connect(close)
	nav.add_child(_back)
	_next = Button.new()
	_next.text = ">"
	_next.pressed.connect(_turn.bind(1))
	nav.add_child(_next)


func open() -> void:
	_page = 0
	_fill()
	visible = true
	_back.grab_focus()


## Гортання сторінок (по 12 досягнень).
func _turn(step: int) -> void:
	Game.sfx("click")
	var pages := ceili(Achievements.LIST.size() / float(PER_PAGE))
	_page = wrapi(_page + step, 0, pages)
	_fill()


func _fill() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var got := 0
	for a in Achievements.LIST:
		if Game.is_unlocked_achievement(a.id):
			got += 1
	var list := Achievements.LIST.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE)
	for a in list:
		_grid.add_child(_item(a, Game.is_unlocked_achievement(a.id)))
	var pages := ceili(Achievements.LIST.size() / float(PER_PAGE))
	_header.text = tr("ACH_HEADER") % [got, Achievements.LIST.size()] + "   %d/%d" % [_page + 1, pages]
	_prev.visible = pages > 1
	_next.visible = pages > 1
	_recenter.call_deferred()


func close() -> void:
	Game.sfx("click")
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _item(a: Dictionary, done: bool) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(140, 0)
	row.add_theme_constant_override("separation", 4)

	var icon := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = TROPHY
	atlas.region = Rect2(12 if done else 0, 0, 12, 12)
	icon.texture = atlas
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)

	var name_label := Label.new()
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text = tr(a.key + "_NAME")
	name_label.add_theme_color_override("font_color", Color("feae34") if done else Color("8b9bb4"))
	col.add_child(name_label)

	var desc := Label.new()
	desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	desc.text = tr(a.key + "_DESC")
	if a.has("stat") and not done:
		desc.text += " (%d/%d)" % [mini(Game.stats.get(a.stat, 0), a.goal), a.goal]
	desc.add_theme_color_override("font_color", Color("c0cbdc") if done else Color("5a6988"))
	col.add_child(desc)
	return row


## Після зміни вмісту вікно знову ставимо по центру екрана.
func _recenter() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
