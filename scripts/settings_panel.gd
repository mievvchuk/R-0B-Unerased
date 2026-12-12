extends PanelContainer
## Вікно налаштувань. Використовується і в головному меню, і в паузі.
## Кожен рядок: назва  <  значення  >. Зміни застосовуються й зберігаються одразу.

signal closed

const Texts := preload("res://scripts/texts.gd")

var _value_labels := {}
var _first_button: Button
var _size_row: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(230, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	add_child(box)

	var title := Label.new()
	title.text = "SETTINGS_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("feae34"))
	box.add_child(title)

	_add_row(box, "difficulty", "SET_DIFFICULTY")
	_add_row(box, "language", "SET_LANGUAGE")
	_add_row(box, "fullscreen", "SET_DISPLAY")
	_size_row = _add_row(box, "window_size", "SET_WINDOW_SIZE")
	_add_row(box, "vsync", "SET_VSYNC")
	_add_row(box, "sound", "SET_SOUND")
	_add_row(box, "volume", "SET_VOLUME")
	_add_row(box, "music", "SET_MUSIC")
	_add_row(box, "timer", "SET_TIMER")

	var back := Button.new()
	back.text = "MENU_BACK"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	box.add_child(back)
	_refresh()


func open() -> void:
	visible = true
	_refresh()
	_first_button.grab_focus()


func close() -> void:
	Game.sfx("click")
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _add_row(box: VBoxContainer, key: String, title_key: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var name_label := Label.new()
	name_label.text = title_key
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var left := Button.new()
	left.text = "<"
	left.pressed.connect(_change.bind(key, -1))
	row.add_child(left)

	var value := Label.new()
	value.custom_minimum_size = Vector2(70, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(value)
	_value_labels[key] = value

	var right := Button.new()
	right.text = ">"
	right.pressed.connect(_change.bind(key, 1))
	row.add_child(right)

	if _first_button == null:
		_first_button = right
	box.add_child(row)
	return row


## Зміна значення кнопками < і >.
func _change(key: String, step: int) -> void:
	Game.sfx("click")
	var v = Game.settings[key]
	match key:
		"language":
			v = wrapi(v + step, 0, Texts.LOCALES.size())
		"difficulty":
			v = wrapi(v + step, 0, Game.DIFF_NAMES.size())
		"window_size":
			v = wrapi(v + step, 0, Game.WINDOW_SIZES.size())
		"volume", "music":
			v = clampi(v + step * 10, 0, 100)
		_:
			v = not v   # усі інші — увімк./вимк.
	Game.set_setting(key, v)
	_refresh()


func _refresh() -> void:
	var s := Game.settings
	_value_labels.language.text = Texts.LANGUAGE_NAMES[s.language]
	_value_labels.difficulty.text = tr(Game.DIFF_NAMES[s.difficulty])
	_value_labels.fullscreen.text = tr("DISPLAY_FULL") if s.fullscreen else tr("DISPLAY_WINDOW")
	var size: Vector2i = Game.WINDOW_SIZES[s.window_size]
	_value_labels.window_size.text = "%dx%d" % [size.x, size.y]
	_value_labels.vsync.text = tr("ON") if s.vsync else tr("OFF")
	_value_labels.sound.text = tr("ON") if s.sound else tr("OFF")
	_value_labels.volume.text = "%d%%" % s.volume
	_value_labels.music.text = "%d%%" % s.music
	_value_labels.timer.text = tr("ON") if s.timer else tr("OFF")
	_size_row.modulate.a = 0.4 if s.fullscreen else 1.0
