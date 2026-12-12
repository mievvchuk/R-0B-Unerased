extends Node
## Глобальний вузол (autoload "Game"), доступний з будь-якого скрипта.
## Тут: звуки, налаштування, збереження прогресу, переклади і переходи між сценами.

const Levels := preload("res://scripts/level.gd")
const Texts := preload("res://scripts/texts.gd")
const Achievements := preload("res://scripts/achievements.gd")
const Cutscenes := preload("res://scripts/cutscenes.gd")
const TROPHY := preload("res://assets/trophy.png")

const SOUNDS := ["jump", "djump", "pickup", "hurt", "stomp", "checkpoint", "chip", "win", "explode", "crumble", "click", "achievement",
	"boss_hit", "boss_down", "laser", "bomb", "switch", "gate", "buy", "dash", "error", "secret", "shoot", "boss_zap"]

# Модулі з майстерні Ліри (купуються за гайки). Назви й описи — у texts.gd: MOD_<ID>_NAME / _DESC.
const MODULES := [
	{"id": "magnet", "frame": 1, "cost": 100},   # гайки самі летять до робота
	{"id": "armor", "frame": 0, "cost": 150},    # четверте серце
	{"id": "dash", "frame": 2, "cost": 200},     # ривок на Shift
	{"id": "lucky", "frame": 3, "cost": 250},    # кожна гайка в гаманець рахується за дві
]
# Нагорода за всі деталі R-0A: модуль «Щит R-0A», безкоштовний у майстерні Ліри.
const PART_MODULE := "r0a"
const MENU_SCENE := "res://scenes/menu.tscn"
const LEVEL_SCENE := "res://scenes/main.tscn"
const CUTSCENE_SCENE := "res://scenes/cutscene.tscn"
const PROLOGUE := "prologue"   # сценка при запуску гри
const FINALE := "finale"       # затемнення і «Далі буде...» після останнього рівня
const SECRET_SCENE := "r0a"   # бонусна сценка, коли зібрано всі деталі R-0A
# Складність: серця, швидкість босів, назва
const DIFF_HP := [5, 3, 1]
const DIFF_SPEED := [0.75, 1.0, 1.25]
const DIFF_NAMES := ["DIFF_EASY", "DIFF_NORMAL", "DIFF_HARD"]
const WINDOW_SIZES := [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

# ---------------- поточна гра
var level := 0                 # номер поточного рівня (0 = перший)
var cutscene_id := PROLOGUE    # яку сценку показати (гра починається з прологу)
var cutscene_next := "menu"    # куди після сценок: "level" або "menu"
var cutscene_queue: Array = [] # які сценки показати далі, одна за одною

# ---------------- налаштування (зберігаються у файл)
var settings := {
	"language": 0,        # індекс у Texts.LOCALES (при першому запуску — за регіоном, див. _default_language)
	"fullscreen": false,
	"window_size": 2,     # індекс у WINDOW_SIZES
	"vsync": true,
	"sound": true,
	"volume": 80,         # 0..100
	"music": 60,          # гучність музики 0..100
	"timer": true,
	"difficulty": 1,      # 0 легко, 1 нормально, 2 хардкор
}

# ---------------- прогрес (зберігається у файл)
var best_stars := {}   # номер рівня -> 0..3
var best_time := {}    # номер рівня -> секунди
var seen := {}         # які сценки вже бачили (щоб не показувати їх при повторі рівня)
var stats := {"bugs": 0, "drones": 0, "bolts": 0, "deaths": 0, "parts": 0}   # лічильники для досягнень
var achievements := {} # отримані досягнення: id -> true
var wallet := -1       # гайки, які можна витратити в майстерні (-1 = ще не рахували)
var modules := {}      # куплені модулі: id -> true
var parts := {}        # знайдені деталі R-0A: номер рівня -> true

# Автотести запускають гру з "-- --test", щоб не зачіпати справжнє збереження
var save_path := "user://test_save.cfg" if "--test" in OS.get_cmdline_user_args() else "user://save.cfg"

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _type_player: AudioStreamPlayer
var _toast: PanelContainer
var _toast_name: Label
var _toast_queue: Array = []
var _toast_busy := false
var _music: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # звук і меню працюють навіть на паузі
	_make_music_bus()
	_load_translations()
	_load()
	if wallet < 0:
		wallet = stats.bolts   # старе збереження: усі зібрані раніше гайки йдуть у гаманець
	apply_settings()
	_add_dash_key()
	_add_shoot_key()
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	for sound_name in SOUNDS:
		_streams[sound_name] = load("res://assets/sfx/%s.wav" % sound_name)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_type_player = AudioStreamPlayer.new()
	_type_player.stream = load("res://assets/sfx/type.wav")
	add_child(_type_player)
	_build_toast()


## Програє звук за назвою (файл assets/sfx/<назва>.wav).
func sfx(sound_name: String) -> void:
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound_name]
			p.play()
			return


## «Голос» тексту: тихий біп на кожну другу літеру, що з'являється.
## Викликайте щокадру; повертає, скільки літер уже видно (передайте це значення наступного разу).
func type_sound(label: Label, last: int, pitch := 1.0) -> int:
	var n := label.visible_characters
	if n < 0:
		n = label.get_total_character_count()
	if n > last and n % 2 == 0 and label.text.substr(n - 1, 1).strip_edges() != "":
		_type_player.pitch_scale = pitch * randf_range(0.92, 1.08)
		_type_player.play()
	return n


# ================================================================ Музика

func _make_music_bus() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Music")
		AudioServer.set_bus_send(i, "Master")


## Увімкнути мелодію (assets/music/<назва>.wav) — плавно, по колу. Та сама мелодія не перезапускається.
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", -40.0, 0.4)
	_music_tween.tween_callback(func():
		var s: AudioStreamWAV = load("res://assets/music/%s.wav" % track)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_music.stream = s
		_music.volume_db = -40.0
		_music.play())
	_music_tween.tween_property(_music, "volume_db", 0.0, 0.6)


func music_for_level(index: int) -> String:
	return Levels.LEVELS[index].get("bg", "junk")


# ================================================================ Майстерня (модулі за гайки)

# ================================================================ Складність і секрети

func difficulty() -> int:
	return settings.difficulty


func is_hardcore() -> bool:
	return settings.difficulty == 2


## Множник швидкості босів (легко — повільніше, хардкор — швидше).
func boss_speed() -> float:
	return DIFF_SPEED[settings.difficulty]


## Деталь R-0A із секретної кімнати рівня.
func collect_part(index: int) -> void:
	unlock("secret")
	if parts.has(index):
		return
	parts[index] = true
	stats.parts = parts.size()
	add_stat("parts", 0)
	_save()


func all_parts_found() -> bool:
	return parts.size() >= level_count()


func has_module(id: String) -> bool:
	return modules.has(id)


## Гайка, підібрана на рівні: іде в гаманець (з «щасливою гайкою» — за дві).
func earn_bolt() -> void:
	wallet += 2 if has_module("lucky") else 1


func buy_module(id: String) -> bool:
	for m in MODULES:
		if m.id == id and not modules.has(id) and wallet >= m.cost:
			wallet -= m.cost
			modules[id] = true
			sfx("buy")
			unlock("shopper")
			if MODULES.all(func(mm): return modules.has(mm.id)):
				unlock("all_modules")
			_save()
			return true
	sfx("error")
	return false


## Забрати «Щит R-0A» у майстерні (лише коли зібрано всі деталі).
func claim_part_module() -> bool:
	if modules.has(PART_MODULE) or not all_parts_found():
		sfx("error")
		return false
	modules[PART_MODULE] = true
	sfx("secret")
	_save()
	return true


## Клавіша ривка (Shift або X) — додаємо в коді, щоб не правити project.godot.
## Постріл з бластера (лише в боях із босами): Z або J.
func _add_shoot_key() -> void:
	if InputMap.has_action("shoot"):
		return
	InputMap.add_action("shoot")
	for code in [KEY_Z, KEY_J]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		InputMap.action_add_event("shoot", e)


func _add_dash_key() -> void:
	if InputMap.has_action("dash"):
		return
	InputMap.add_action("dash")
	for code in [KEY_SHIFT, KEY_X]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		InputMap.action_add_event("dash", e)


# ================================================================ Переходи між сценами

func goto_menu() -> void:
	get_tree().paused = false
	_change_scene(MENU_SCENE)


## Почати рівень. Якщо сценку перед рівнем ще не бачили — спершу показуємо її.
func start_level(index: int, show_cutscene := true) -> void:
	get_tree().paused = false
	level = index
	var ids: Array = []
	if show_cutscene:
		_add_unseen(ids, Levels.LEVELS[index].get("before", ""))
	play_cutscenes(ids, "level")


func restart_level() -> void:
	start_level(level, false)


## Кнопка «Далі» на екрані результатів: сценка після рівня, потім сценка перед наступним.
func next_level() -> void:
	var ids: Array = []
	_add_unseen(ids, Levels.LEVELS[level].get("after", ""))
	if all_parts_found():
		_add_unseen(ids, SECRET_SCENE)
	if level + 1 < level_count():
		level += 1
		_add_unseen(ids, Levels.LEVELS[level].get("before", ""))
		play_cutscenes(ids, "level")
	else:
		ids.append(FINALE)   # після останнього рівня — фінал завжди
		play_cutscenes(ids, "menu")


## Кнопка «Меню» на екрані результатів: якщо сценку після рівня ще не бачили — показуємо.
func finish_to_menu() -> void:
	var ids: Array = []
	if is_completed(level):
		_add_unseen(ids, Levels.LEVELS[level].get("after", ""))
	if all_parts_found():
		_add_unseen(ids, SECRET_SCENE)
	play_cutscenes(ids, "menu")


## Показати кілька сценок підряд, потім перейти в рівень ("level") або в меню ("menu").
func play_cutscenes(ids: Array, next: String) -> void:
	get_tree().paused = false
	cutscene_queue = ids.duplicate()
	cutscene_next = next
	cutscene_finished()


func cutscene_finished() -> void:
	if not cutscene_queue.is_empty():
		cutscene_id = cutscene_queue.pop_front()
		seen[cutscene_id] = true
		if Cutscenes.SCENES.keys().all(func(id): return seen.has(id) or id == SECRET_SCENE):
			unlock("story")
		_save()
		_change_scene(CUTSCENE_SCENE)
	elif cutscene_next == "level":
		_change_scene(LEVEL_SCENE)
	else:
		goto_menu()


func _add_unseen(ids: Array, id: String) -> void:
	if id != "" and not seen.has(id):
		ids.append(id)


# ================================================================ Прогрес

func level_count() -> int:
	return Levels.LEVELS.size()


func is_completed(index: int) -> bool:
	return best_stars.get(index, 0) > 0


## Рівень відкритий, якщо це перший рівень або попередній уже пройдено.
func is_unlocked(index: int) -> bool:
	return index == 0 or is_completed(index - 1)


## Зберігає результат рівня. Повертає true, якщо це новий рекорд часу.
func save_result(index: int, stars: int, time_sec: float) -> bool:
	best_stars[index] = maxi(stars, best_stars.get(index, 0))
	var record: bool = not best_time.has(index) or time_sec < best_time[index]
	if record:
		best_time[index] = time_sec
	_check_level_achievements(index, stars, time_sec)
	_save()
	return record


static func format_time(sec: float) -> String:
	var tenths := int(sec * 10.0)
	return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]


# ================================================================ Досягнення

## Додати до лічильника (bugs, drones, bolts, deaths) і перевірити досягнення-лічильники.
func add_stat(stat: String, amount := 1) -> void:
	stats[stat] = stats.get(stat, 0) + amount
	for a in Achievements.LIST:
		if a.get("stat", "") == stat and stats[stat] >= a.goal:
			unlock(a.id)


func is_unlocked_achievement(id: String) -> bool:
	return achievements.has(id)


## Отримати досягнення: зберегти й показати віконце вгорі екрана.
func unlock(id: String) -> void:
	if achievements.has(id):
		return
	achievements[id] = true
	_save()
	for a in Achievements.LIST:
		if a.id == id:
			_toast_queue.append(a.key)
	if not _toast_busy:
		_show_next_toast()


func _check_level_achievements(index: int, stars: int, time_sec: float) -> void:
	if index == 0:
		unlock("first_level")
	if is_hardcore():
		unlock("hardcore")
	if index == 8:
		unlock("halfway")
	if index == 11:
		unlock("part2")
	if stars >= 3:
		unlock("perfect")
	if time_sec < Achievements.SPEED_SECONDS:
		unlock("speed")
	var all_done := true
	var all_stars := true
	for i in level_count():
		all_done = all_done and is_completed(i)
		all_stars = all_stars and best_stars.get(i, 0) >= 3
	if all_done:
		unlock("finale")
	if all_stars:
		unlock("all_stars")


func _build_toast() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_toast = PanelContainer.new()
	_toast.position = Vector2(320, 4)
	layer.add_child(_toast)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_toast.add_child(row)
	var icon := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = TROPHY
	atlas.region = Rect2(12, 0, 12, 12)
	icon.texture = atlas
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var head := Label.new()
	head.text = "ACH_POPUP"
	head.add_theme_color_override("font_color", Color("feae34"))
	col.add_child(head)
	_toast_name = Label.new()
	_toast_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_toast_name)
	_toast.visible = false


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		_toast.visible = false
		return
	_toast_busy = true
	_toast_name.text = tr(_toast_queue.pop_front() + "_NAME")
	_toast.reset_size()
	_toast.visible = true
	sfx("achievement")
	var w := _toast.size.x
	_toast.position = Vector2(320, 4)
	var tw := create_tween()
	tw.tween_property(_toast, "position:x", 316.0 - w, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.5)
	tw.tween_property(_toast, "position:x", 320.0, 0.25)
	tw.tween_callback(_show_next_toast)


# ================================================================ Налаштування

func set_setting(key: String, value) -> void:
	settings[key] = value
	apply_settings()
	_save()


func apply_settings() -> void:
	TranslationServer.set_locale(Texts.LOCALES[settings.language])
	# Звук
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, not settings.sound)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(settings.volume / 100.0, 0.001)))
	var music_bus := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_mute(music_bus, settings.music <= 0)
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(settings.music / 100.0, 0.001)) - 4.0)
	# Вертикальна синхронізація
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	# Вікно (не чіпаємо, коли гра працює без вікна — наприклад, в автотестах)
	if DisplayServer.get_name() == "headless" or "--keep-window" in OS.get_cmdline_user_args():
		return
	if settings.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size: Vector2i = WINDOW_SIZES[settings.window_size]
		var screen := DisplayServer.screen_get_usable_rect()
		size = size.min(screen.size)
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


# ================================================================ Переклади і збереження

func _load_translations() -> void:
	for i in Texts.LOCALES.size():
		var tr_res := Translation.new()
		tr_res.locale = Texts.LOCALES[i]
		for key in Texts.T:
			tr_res.add_message(key, Texts.T[key][i])
		TranslationServer.add_translation(tr_res)


## Мова за замовчуванням — за регіоном Windows (як і в установнику):
## Україна (uk_UA) → українська, будь-який інший регіон → англійська.
func _default_language() -> int:
	return Texts.LOCALES.find("uk" if OS.get_locale_language() == "uk" else "en")


## Гра раніше звалася «Робот на звалищі» і зберігалася в іншій папці.
## Якщо нового збереження ще немає, а старе є — переносимо його.
func _migrate_old_save() -> void:
	if FileAccess.file_exists(save_path):
		return
	var old_path := OS.get_data_dir().path_join("Godot/app_userdata/Робот на звалищі").path_join(save_path.get_file())
	if FileAccess.file_exists(old_path):
		DirAccess.copy_absolute(old_path, ProjectSettings.globalize_path(save_path))


func _load() -> void:
	# Перший запуск (немає збереження чи мови в ньому) — мова за регіоном; інакше — та, що обрав гравець
	settings.language = _default_language()
	_migrate_old_save()
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for key in settings:
		settings[key] = cfg.get_value("settings", key, settings[key])
	if cfg.has_section("stars"):
		for key in cfg.get_section_keys("stars"):
			best_stars[int(key)] = int(cfg.get_value("stars", key))
	for key in stats:
		stats[key] = int(cfg.get_value("stats", key, 0))
	if cfg.has_section("achievements"):
		for key in cfg.get_section_keys("achievements"):
			achievements[key] = true
	if cfg.has_section("parts"):
		for key in cfg.get_section_keys("parts"):
			parts[int(key)] = true
	if cfg.has_section("modules"):
		for key in cfg.get_section_keys("modules"):
			modules[key] = true
	wallet = int(cfg.get_value("shop", "wallet", -1))
	if cfg.has_section("seen"):
		for key in cfg.get_section_keys("seen"):
			seen[key] = true
	if cfg.has_section("time"):
		for key in cfg.get_section_keys("time"):
			best_time[int(key)] = float(cfg.get_value("time", key))


func _save() -> void:
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("settings", key, settings[key])
	for key in best_stars:
		cfg.set_value("stars", str(key), best_stars[key])
	for key in best_time:
		cfg.set_value("time", str(key), best_time[key])
	for key in seen:
		cfg.set_value("seen", key, true)
	for key in stats:
		cfg.set_value("stats", key, stats[key])
	for key in achievements:
		cfg.set_value("achievements", key, true)
	for key in modules:
		cfg.set_value("modules", key, true)
	for key in parts:
		cfg.set_value("parts", str(key), true)
	cfg.set_value("shop", "wallet", wallet)
	cfg.save(save_path)


## Зміна сцени «відкладено» — безпечно викликати з будь-якого місця (навіть із _ready).
func _change_scene(path: String) -> void:
	_save()   # заодно зберігаємо лічильники (гайки, жуки...)
	get_tree().change_scene_to_file.call_deferred(path)
