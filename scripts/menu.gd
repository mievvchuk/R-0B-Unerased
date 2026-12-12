extends Control
## Головне меню: Грати (вибір рівня), Досягнення, Майстерня, Налаштування, Вийти.

const SettingsPanel := preload("res://scripts/settings_panel.gd")
const AchievementsPanel := preload("res://scripts/achievements_panel.gd")
const BgFx := preload("res://scripts/bg_fx.gd")
const ShopPanel := preload("res://scripts/shop_panel.gd")
const PART_ICON := preload("res://assets/part.png")
const PER_PAGE := 12          # рівнів на сторінці вибору (сторінка = частина історії)

var _settings: PanelContainer
var _achievements: PanelContainer
var _shop: PanelContainer
var _page := 0
var _part_buttons: Array[Button] = []
var _t := 0.0

@onready var main_buttons: VBoxContainer = $UI/MainButtons
@onready var play_button: Button = $UI/MainButtons/Play
@onready var settings_button: Button = $UI/MainButtons/Settings
@onready var quit_button: Button = $UI/MainButtons/Quit
@onready var levels_panel: PanelContainer = $UI/Levels
@onready var levels_grid: GridContainer = $UI/Levels/VBox/Grid
@onready var levels_back: Button = $UI/Levels/VBox/Back
@onready var robot: Sprite2D = $Scene/Robot
@onready var title: Label = $UI/Title


func _ready() -> void:
	get_tree().paused = false
	play_button.pressed.connect(_show_levels)
	settings_button.pressed.connect(_show_settings)
	quit_button.pressed.connect(func(): get_tree().quit())
	levels_back.pressed.connect(_show_main)

	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(_show_main)
	$UI.add_child(_settings)

	# Кнопка й вікно досягнень
	var ach_button := Button.new()
	ach_button.text = "MENU_ACHIEVEMENTS"
	ach_button.pressed.connect(_show_achievements)
	main_buttons.add_child(ach_button)
	main_buttons.move_child(ach_button, 1)
	_achievements = AchievementsPanel.new()
	_achievements.visible = false
	_achievements.closed.connect(_show_main)
	$UI.add_child(_achievements)

	# Майстерня Ліри
	var shop_button := Button.new()
	shop_button.text = "MENU_SHOP"
	shop_button.pressed.connect(_show_shop)
	main_buttons.add_child(shop_button)
	main_buttons.move_child(shop_button, 2)
	_shop = ShopPanel.new()
	_shop.visible = false
	_shop.closed.connect(_show_main)
	$UI.add_child(_shop)

	# Вибір рівнів: дві сторінки — частина 1 і частина 2
	var parts := HBoxContainer.new()
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.add_theme_constant_override("separation", 4)
	for i in 2:
		var b := Button.new()
		b.text = "PART_%d" % (i + 1)
		b.pressed.connect(_set_page.bind(i))
		parts.add_child(b)
		_part_buttons.append(b)
	$UI/Levels/VBox.add_child(parts)
	$UI/Levels/VBox.move_child(parts, 1)

	Game.play_music("menu")

	# Живий фон: зірки мерехтять, вогник на крані блимає
	BgFx.attach($Sky/Sprite2D)
	BgFx.attach($FarJunk/Sprite2D)
	BgFx.attach($NearJunk/Sprite2D)

	# Земля під роботом
	var ground: TileMapLayer = $Scene/Ground
	for x in 21:
		ground.set_cell(Vector2i(x, 10), 0, Vector2i(0, 0))
		ground.set_cell(Vector2i(x, 11), 0, Vector2i(1, 0))

	_show_main()


func _process(delta: float) -> void:
	_t += delta
	# Робот моргає, а заголовок трохи «пливе»
	robot.frame = 4 if fmod(_t, 3.0) < 0.12 else 0
	title.position.y = 16.0 + roundf(sin(_t * 2.0) * 1.0)


func _show_main() -> void:
	main_buttons.visible = true
	title.visible = true
	levels_panel.visible = false
	_settings.visible = false
	_achievements.visible = false
	_shop.visible = false
	play_button.grab_focus()


func _show_shop() -> void:
	Game.sfx("click")
	main_buttons.visible = false
	title.visible = false
	_shop.open()


func _set_page(page: int) -> void:
	Game.sfx("click")
	_page = page
	_fill_levels()
	_part_buttons[page].grab_focus()


func _show_achievements() -> void:
	Game.sfx("click")
	main_buttons.visible = false
	title.visible = false
	_achievements.open()


func _show_settings() -> void:
	Game.sfx("click")
	main_buttons.visible = false
	title.visible = false
	_settings.open()


func _show_levels() -> void:
	Game.sfx("click")
	main_buttons.visible = false
	title.visible = false
	levels_panel.visible = true
	# Відкриваємо ту частину, де перший ще не пройдений рівень
	_page = 0
	for i in Game.level_count():
		if Game.is_unlocked(i):
			_page = i / PER_PAGE
	_fill_levels()


func _fill_levels() -> void:
	for child in levels_grid.get_children():
		levels_grid.remove_child(child)
		child.queue_free()
	for i in _part_buttons.size():
		_part_buttons[i].modulate = Color.WHITE if i == _page else Color(1, 1, 1, 0.5)
		_part_buttons[i].visible = Game.level_count() > PER_PAGE

	var focus_button: Button = null
	var last := mini((_page + 1) * PER_PAGE, Game.level_count())
	for i in range(_page * PER_PAGE, last):
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 28)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var text := tr("LEVEL_N") % (i + 1) + "\n"
		if not Game.is_unlocked(i):
			text += tr("LEVEL_LOCKED")
			b.disabled = true
		elif Game.is_completed(i):
			var stars: int = Game.best_stars[i]
			text += "★".repeat(stars) + "-".repeat(3 - stars) + " " + (Game.format_time(Game.best_time[i]) if Game.best_time.has(i) else "-:--.-")
		else:
			text += tr("LEVEL_NEW")
			if focus_button == null:
				focus_button = b   # фокус на першому ще не пройденому рівні
		b.text = text
		b.pressed.connect(_on_level_pressed.bind(i))
		levels_grid.add_child(b)
		if Game.is_completed(i):
			_add_part_mark(b, Game.parts.has(i))
		if focus_button == null and i == last - 1:
			focus_button = b
	if focus_button:
		focus_button.grab_focus.call_deferred()


## Значок деталі R-0A у правому верхньому куті кнопки рівня:
## яскравий — деталь знайдено, ледь видимий силует — на рівні ще є секрет.
func _add_part_mark(button: Button, found: bool) -> void:
	var mark := TextureRect.new()
	mark.texture = PART_ICON
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.position = Vector2(-14, 2)
	mark.modulate = Color.WHITE if found else Color(0.1, 0.12, 0.2, 0.45)
	button.add_child(mark)


func _on_level_pressed(index: int) -> void:
	Game.sfx("click")
	Game.start_level(index)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and levels_panel.visible:
		_show_main()
