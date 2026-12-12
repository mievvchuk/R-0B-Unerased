extends Node2D
## Головна сцена: стан гри, рахунок, повідомлення, чекпоінти, кінець рівня і зірки.

const PICKUP_SCENE := preload("res://scenes/pickup.tscn")
const Levels := preload("res://scripts/level.gd")
const BgFx := preload("res://scripts/bg_fx.gd")
const HEART_FULL := Rect2(0, 0, 7, 6)
const HEART_EMPTY := Rect2(7, 0, 7, 6)
const STAR_FULL := Rect2(0, 0, 9, 9)
const STAR_EMPTY := Rect2(9, 0, 9, 9)
const BOSS_BOLTS := 6          # скільки гайок випадає з переможеного боса

# play -> ending (пауза) -> story (текст термінала) -> results (зірки й кнопки)
var state := "play"
var time := 0.0
var _type_last := 0            # скільки літер підказки вже «пробіпало»                # скільки секунд триває проходження
var bolts := 0
var bolts_total := 0
var _data: Dictionary          # опис поточного рівня з level.gd (тексти, підказки, карта)
var _triggers_done := {}
var _damaged := false          # чи втрачав робот серця на цьому рівні (для 3-ї зірки)
var _checkpoint := Vector2.ZERO
var _messages: Array[String] = []
var _showing_message := false
var _shake := 0.0
var _boss: Node2D
var _boss_prev_hp := 0
var _terminal: Area2D
var _switches: Array = []
var _boss_bar: PanelContainer
var _boss_fill: ColorRect

@onready var level: TileMapLayer = $Level
@onready var entities: Node2D = $Entities
@onready var player: CharacterBody2D = $Player
@onready var hearts: Array[TextureRect] = [$HUD/Hearts/H1, $HUD/Hearts/H2, $HUD/Hearts/H3]
@onready var bolt_label: Label = $HUD/BoltLabel
@onready var chip_icon: TextureRect = $HUD/ChipIcon
@onready var message_box: PanelContainer = $HUD/MessageBox
@onready var message_label: Label = $HUD/MessageBox/Label
@onready var overlay: ColorRect = $HUD/Overlay
@onready var overlay_label: Label = $HUD/Overlay/Label
@onready var results: PanelContainer = $HUD/Results
@onready var stars: Array[TextureRect] = [$HUD/Results/VBox/Stars/S1, $HUD/Results/VBox/Stars/S2, $HUD/Results/VBox/Stars/S3]
@onready var goals_label: Label = $HUD/Results/VBox/Goals
@onready var best_label: Label = $HUD/Results/VBox/Best
@onready var time_label: Label = $HUD/TimeLabel
@onready var result_time: Label = $HUD/Results/VBox/Time
@onready var pause_menu: PanelContainer = $HUD/Pause
@onready var menu_button: Button = $HUD/Results/VBox/Buttons/Menu
@onready var retry_button: Button = $HUD/Results/VBox/Buttons/Retry
@onready var next_button: Button = $HUD/Results/VBox/Buttons/Next


func _ready() -> void:
	_data = Levels.LEVELS[Game.level]
	_checkpoint = level.build(Game.level, entities)
	player.global_position = _checkpoint
	player.reset_physics_interpolation()
	# Чип подвійного стрибка знайдено на рівні 1, далі він уже є
	player.has_double_jump = Game.level > 0

	# Колір освітлення рівня
	var tint := Color(_data.tint)
	var canvas_modulate := CanvasModulate.new()
	canvas_modulate.color = tint
	add_child(canvas_modulate)
	$Sky/Sprite2D.modulate = tint
	# Фон: звалище або місто
	match _data.get("bg", "junk"):
		"city":
			$FarJunk/Sprite2D.texture = load("res://assets/city_far.png")
			$NearJunk/Sprite2D.texture = load("res://assets/city_near.png")
		"tech":   # частина 2: усередині Вежі, Ядро
			$Sky/Sprite2D.texture = load("res://assets/tech_back.png")
			$FarJunk/Sprite2D.texture = load("res://assets/tech_far.png")
			$NearJunk/Sprite2D.texture = load("res://assets/tech_near.png")
	# Живий фон: зірки мерехтять, у вікнах вмикається світло, вогники блимають
	for path in ["Sky/Sprite2D", "FarJunk/Sprite2D", "NearJunk/Sprite2D"]:
		BgFx.attach(get_node(path))

	var size: Vector2 = level.size_px()
	var cam: Camera2D = player.camera
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)

	for e in entities.get_children():
		if e.has_signal("defeated"):
			_boss = e
			e.activated.connect(_on_boss_activated)
			e.boss_hit.connect(_on_boss_hit)
			e.defeated.connect(_on_boss_defeated)
			bolts_total += BOSS_BOLTS
		elif e.has_signal("pressed_switch"):
			_switches.append(e)
			e.pressed_switch.connect(_on_switch)
		elif e.has_signal("collected"):
			e.collected.connect(_on_collected)
			if e.kind == "bolt":
				bolts_total += 1
		elif e.has_signal("stomped"):
			# для досягнень рахуємо окремо жуків і дронів
			e.stomped.connect(_on_enemy_stomped.bind("drones" if "drone" in e.scene_file_path else "bugs"))
			bolts_total += 1   # кожен жук і дрон випускає гайку
		elif e.has_signal("reached"):
			if Game.is_hardcore():
				e.modulate = Color(1, 1, 1, 0.3)   # хардкор: чекпоінти не працюють
				e.monitoring = false
			else:
				e.reached.connect(func(pos: Vector2):
					_checkpoint = pos
					player.recharge_shield())
		elif e.has_signal("activated"):
			_terminal = e
			e.activated.connect(_on_terminal)
	# На рівні з босом термінал з'являється лише після перемоги
	if _boss and _terminal:
		_terminal.visible = false
		_terminal._used = true
	_switches.sort_custom(func(a, b): return a.position.x < b.position.x)

	# Сердець стільки, скільки дає складність і «Броня»
	while player.max_hp > hearts.size():
		var extra: TextureRect = hearts[-1].duplicate()
		extra.texture = hearts[-1].texture.duplicate()
		hearts[-1].get_parent().add_child(extra)
		hearts.append(extra)
	while player.max_hp < hearts.size():
		hearts.pop_back().queue_free()
	# Деталь R-0A, знайдена раніше, — напівпрозора
	for e in entities.get_children():
		if e.has_signal("collected") and e.kind == "part" and Game.parts.has(Game.level):
			e.modulate.a = 0.4
	Game.play_music(Game.music_for_level(Game.level))

	player.hp_changed.connect(_on_hp_changed)
	player.shield_broken.connect(func():
		_burst(player.global_position + Vector2(0, -9), Color("2ce8f5"), 12)
		_say(tr("MSG_SHIELD")))
	player.died.connect(_on_player_died)
	retry_button.pressed.connect(func(): _click(); Game.restart_level())
	next_button.pressed.connect(func(): _click(); Game.next_level())
	menu_button.pressed.connect(func(): _click(); Game.finish_to_menu())
	time_label.visible = Game.settings.timer
	message_box.visible = false
	results.visible = false
	_update_hud()

	overlay.visible = false
	_start()


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		return
	if event.is_action("ui_cancel"):
		return   # Esc обробляє меню паузи
	match state:
		"story":
			_show_results()
		"play", "results":
			if event.is_action("restart"):
				Game.restart_level()


func _start() -> void:
	state = "play"
	player.can_control = true
	_say(tr(_data.name))
	for key in _data.get("intro", []):
		_say(tr(key))


func _physics_process(_delta: float) -> void:
	if state != "play" or not player.visible:
		return
	# Шипи, кислота та падіння за межі рівня
	var p := player.global_position
	for offset in [Vector2(-4, -2), Vector2(4, -2), Vector2(0, -8)]:
		if level.is_hazard(p + offset):
			_lose_life()
			return
	if p.y > level.size_px().y + 16:
		_lose_life()
		return
	# Підказки
	for t in _data.get("triggers", []):
		if not _triggers_done.has(t.x) and p.x > t.x * 16:
			_triggers_done[t.x] = true
			if t.get("need_chip", false) and not player.has_double_jump:
				continue
			_say(tr(t.text))


func _process(delta: float) -> void:
	if message_box.visible:
		_type_last = Game.type_sound(message_label, _type_last)
	if state == "play":
		time += delta
		time_label.text = Game.format_time(time)
	if _shake > 0.0:
		_shake -= delta
		player.camera.offset = Vector2(randf_range(-2, 2), randf_range(-2, 2)).round()
	else:
		player.camera.offset = Vector2.ZERO


# ---------------------------------------------------------------- Події

func _on_collected(kind: String, pos: Vector2) -> void:
	if kind == "part":
		var first := not Game.parts.has(Game.level)
		Game.collect_part(Game.level)
		Game.sfx("secret")
		_burst(pos, Color("2ce8f5"), 24)
		_say(tr("MSG_PART") % [Game.parts.size(), Game.level_count()] if first else tr("MSG_PART_AGAIN"))
		if first and Game.all_parts_found():
			_say(tr("MSG_PART_ALL"))
		return
	if kind == "bolt":
		bolts += 1
		Game.add_stat("bolts")
		Game.earn_bolt()
		Game.sfx("pickup")
		_burst(pos, Color("feae34"), 6)
	else:
		player.has_double_jump = true
		Game.sfx("chip")
		Game.unlock("double_jump")
		_burst(pos, Color("3ec94a"), 20)
		_say(tr("MSG_CHIP_1"))
		_say(tr("MSG_CHIP_2"))
	_update_hud()


func _on_enemy_stomped(pos: Vector2, stat: String) -> void:
	Game.add_stat(stat)
	_burst(pos + Vector2(0, -3), Color("e4793a"), 12)
	# Ворог розсипається, і з нього випадає гайка
	var bolt := PICKUP_SCENE.instantiate()
	bolt.kind = "bolt"
	bolt.position = pos + Vector2(0, -12)
	bolt.collected.connect(_on_collected)
	entities.call_deferred("add_child", bolt)


# ---------------------------------------------------------------- Механізми й боси

## Кнопка відчиняє ворота праворуч від себе (до наступної кнопки).
func _on_switch(sw: Node2D) -> void:
	var i := _switches.find(sw)
	var right: float = INF if i == _switches.size() - 1 else _switches[i + 1].position.x
	var n := 0
	for g in get_tree().get_nodes_in_group("gate"):
		if g.position.x > sw.position.x and g.position.x < right:
			g.open(n * 0.06)
			n += 1
	if n > 0:
		Game.sfx("gate")
		_shake = 0.15


func _on_boss_activated() -> void:
	Game.play_music("boss")
	_say(tr(_boss.title_key))
	_say(tr("BLASTER_HINT"))
	player.set_armed(true)
	_boss_prev_hp = _boss.hp
	_build_boss_bar()


func _on_boss_hit(hp: int, max_hp: int) -> void:
	_boss_fill.size.x = 96.0 * maxi(hp, 0) / max_hp
	var big := _boss_prev_hp - hp > 1   # стрибок згори, а не дрібне влучання заряду
	_boss_prev_hp = hp
	if not big:
		return
	_shake = 0.2
	_burst(_boss.global_position + Vector2(0, -10), Color("e43b44"), 14)


func _on_boss_defeated(pos: Vector2) -> void:
	_shake = 0.5
	_burst(pos + Vector2(0, -12), Color("feae34"), 40)
	Game.play_music(Game.music_for_level(Game.level))
	_boss_bar.visible = false
	_boss = null
	player.set_armed(false)
	# Гайки з боса
	for i in BOSS_BOLTS:
		var bolt := PICKUP_SCENE.instantiate()
		bolt.kind = "bolt"
		bolt.position = Vector2(pos.x + (i - BOSS_BOLTS / 2.0) * 14.0, level.size_px().y - 2.5 * 16)
		bolt.collected.connect(_on_collected)
		entities.call_deferred("add_child", bolt)
	# Термінал з'являється
	if _terminal:
		_terminal.visible = true
		_terminal._used = false
		_terminal.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(_terminal, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_say(tr("BOSS_DOWN"))


func _build_boss_bar() -> void:
	if _boss_bar:
		_boss_bar.visible = true
		return
	_boss_bar = PanelContainer.new()
	_boss_bar.position = Vector2(110, 160)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	_boss_bar.add_child(box)
	var name_label := Label.new()
	name_label.text = _boss.title_key
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color("e43b44"))
	box.add_child(name_label)
	var back := ColorRect.new()
	back.color = Color("262b44")
	back.custom_minimum_size = Vector2(96, 3)
	box.add_child(back)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color("e43b44")
	_boss_fill.size = Vector2(96, 3)
	back.add_child(_boss_fill)
	$HUD.add_child(_boss_bar)


func _on_hp_changed(hp: int) -> void:
	if hp < player.max_hp:
		_damaged = true
	_update_hud()


func _on_player_died() -> void:
	_explode_and_respawn(true)
	_say(tr("MSG_DIED"))


func _lose_life() -> void:
	_damaged = true
	player.hp -= 1
	if player.hp <= 0:
		_on_player_died()
	else:
		_explode_and_respawn(false)


func _explode_and_respawn(full_hp: bool) -> void:
	Game.add_stat("deaths")
	Game.sfx("explode")
	_shake = 0.25
	_burst(player.global_position + Vector2(0, -9), Color("8b9bb4"), 24)
	player.disable()
	await get_tree().create_timer(0.8).timeout
	if state == "play":
		player.respawn_at(_checkpoint, full_hp)


func _on_terminal() -> void:
	state = "ending"   # коротка пауза, поки грає мелодія
	pause_menu.enabled = false
	player.can_control = false
	Game.sfx("win")
	_messages.clear()
	message_box.visible = false
	await get_tree().create_timer(0.6).timeout
	if not _data.has("ending"):
		_show_results()   # у рівня немає тексту термінала — одразу результати
		return
	state = "story"
	_show_overlay(tr(_data.ending) + "\n\n" + tr("PRESS_ANY"))


# ---------------------------------------------------------------- Кінець рівня: зірки та кнопки

func _show_results() -> void:
	state = "results"
	var got := [true, bolts >= bolts_total, not _damaged]
	var count := got.count(true)
	var new_record := Game.save_result(Game.level, count, time)

	for i in 3:
		var atlas: AtlasTexture = stars[i].texture
		atlas.region = STAR_FULL if i < count else STAR_EMPTY
	var lines := [tr("GOAL_DONE"), tr("GOAL_BOLTS") % [bolts, bolts_total], tr("GOAL_NOHIT")]
	var text := ""
	for i in 3:
		text += ("✓ " if got[i] else "- ") + lines[i] + "\n"
	goals_label.text = text.strip_edges()

	result_time.text = tr("RESULT_TIME") % Game.format_time(time) + "  " + tr(Game.DIFF_NAMES[Game.difficulty()])
	if new_record:
		best_label.text = tr("RESULT_NEW_RECORD")
		best_label.add_theme_color_override("font_color", Color("3ec94a"))
	else:
		var best: int = Game.best_stars[Game.level]
		best_label.text = tr("RESULT_RECORD") % [Game.format_time(Game.best_time[Game.level]), _stars_text(best)]

	overlay.visible = false
	results.visible = true
	# Зірки «вискакують» по черзі
	for i in 3:
		stars[i].pivot_offset = Vector2(4.5, 4.5)
		stars[i].scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_interval(0.15 + i * 0.2)
		tw.tween_property(stars[i], "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	next_button.grab_focus()


func _stars_text(n: int) -> String:
	return "★".repeat(n) + "-".repeat(3 - n)


func _click() -> void:
	Game.sfx("click")


# ---------------------------------------------------------------- Інтерфейс

func _update_hud() -> void:
	for i in hearts.size():
		var atlas: AtlasTexture = hearts[i].texture
		atlas.region = HEART_FULL if i < player.hp else HEART_EMPTY
	bolt_label.text = "%d/%d" % [bolts, bolts_total]
	chip_icon.visible = player.has_double_jump


func _show_overlay(text: String) -> void:
	overlay_label.text = text
	overlay.visible = true


## Додає повідомлення в чергу; вони показуються по одному з ефектом друкарської машинки.
func _say(text: String) -> void:
	_messages.append(text)
	if not _showing_message:
		_next_message()


func _next_message() -> void:
	if _messages.is_empty() or state != "play":
		_showing_message = false
		message_box.visible = false
		return
	_showing_message = true
	var text: String = _messages.pop_front()
	message_label.text = text
	message_label.visible_ratio = 0.0
	_type_last = 0
	message_box.visible = true
	message_box.reset_size()
	var tw := create_tween()
	tw.tween_property(message_label, "visible_ratio", 1.0, text.length() * 0.025)
	tw.tween_interval(2.0)
	tw.tween_callback(_next_message)


func _burst(pos: Vector2, color: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	p.position = pos
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
