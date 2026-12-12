extends PanelContainer
## Меню паузи: Esc під час гри. Працює, навіть коли гра на паузі (PROCESS_MODE_ALWAYS).

const SettingsPanel := preload("res://scripts/settings_panel.gd")

var enabled := true   # main.gd вимикає паузу, коли рівень уже завершено

var _settings: PanelContainer
var _resume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(110, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var title := Label.new()
	title.text = "PAUSE_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("feae34"))
	box.add_child(title)
	_resume = _button(box, "PAUSE_RESUME", resume)
	_button(box, "PAUSE_RESTART", func(): Game.restart_level())
	_button(box, "MENU_SETTINGS", _open_settings)
	_button(box, "PAUSE_MENU", func(): Game.goto_menu())

	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(_on_settings_closed)
	get_parent().add_child.call_deferred(_settings)


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func():
		Game.sfx("click")
		action.call())
	box.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _settings.visible:
		return
	if visible:
		resume()
	elif enabled:
		pause()
	get_viewport().set_input_as_handled()


func pause() -> void:
	get_tree().paused = true
	visible = true
	_resume.grab_focus()


func resume() -> void:
	get_tree().paused = false
	visible = false


func _open_settings() -> void:
	visible = false
	_settings.open()


func _on_settings_closed() -> void:
	visible = true
	_resume.grab_focus()
