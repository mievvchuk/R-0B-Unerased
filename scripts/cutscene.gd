extends Node2D
## Програвач мінісценок. Дані сценок — у scripts/cutscenes.gd.
## Enter / Пробіл / клік — наступний рядок, Esc — пропустити сценку.

const Cutscenes := preload("res://scripts/cutscenes.gd")
const TILESET := preload("res://tiles/tileset.tres")
const BgFx := preload("res://scripts/bg_fx.gd")
# «Голос» тексту: висота біпу залежить від того, хто говорить
const VOICE_PITCH := {"lira": 1.3, "kron": 0.7, "robot": 1.7, "": 1.0}
const OUTDOOR := {
	"junk": ["sky", "junk_far", "junk_near"],
	"city": ["sky", "city_far", "city_near"],
	"tech": ["tech_back", "tech_far", "tech_near"],
}

var _shots: Array = []
var _shot := -1
var _line := -1
var _typing := false
var _busy := false
var _done := false
var _t := 0.0
var _actors := {}
var _speaker := ""
var _text_tween: Tween
var _type_last := 0
var _pitch := 1.0

@onready var stage: Node2D = $Stage
@onready var caption_box: PanelContainer = $UI/Caption
@onready var caption: Label = $UI/Caption/Label
@onready var title: Label = $UI/Title
@onready var hint: Label = $UI/Hint
@onready var fade: ColorRect = $UI/Fade


func _ready() -> void:
	_shots = Cutscenes.SCENES.get(Game.cutscene_id, [])
	caption_box.visible = false
	title.visible = false
	fade.modulate.a = 1.0
	Game.play_music("menu")
	_next_shot()


func _process(delta: float) -> void:
	_t += delta
	if _typing:
		_type_last = Game.type_sound(caption, _type_last, _pitch)
	for id in _actors:
		var a: Sprite2D = _actors[id]
		var data: Dictionary = a.get_meta("data")
		if data.tex in ["lira", "kron"]:
			a.frame = int(_t * 8.0) % 2 if (_typing and _speaker == id) else 0
		if data.get("walk", false) and a.get_meta("moving", false):
			a.frame = 1 + int(_t * 10.0) % 2 if data.tex == "robot" else int(_t * 10.0) % 2
		if data.get("blink", false):
			a.self_modulate.a = 1.0 if fmod(_t, 0.8) < 0.5 else 0.0
		if data.get("bob", false):
			a.offset.y = round(sin(_t * 3.0 + a.position.x) * 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_finish()
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed)
	if not pressed or _busy:
		return
	if _typing:
		# Показати рядок одразу повністю
		_text_tween.kill()
		caption.visible_ratio = 1.0
		_typing = false
	else:
		_next_line()


func _next_shot() -> void:
	_shot += 1
	if _shot >= _shots.size():
		_finish()
		return
	_busy = true
	caption_box.visible = false
	if fade.modulate.a < 1.0:
		await create_tween().tween_property(fade, "modulate:a", 1.0, 0.35).finished
	title.visible = false
	hint.visible = true
	_build(_shots[_shot])
	await create_tween().tween_property(fade, "modulate:a", 0.0, 0.35).finished
	_busy = false
	_line = -1
	_next_line()


func _next_line() -> void:
	var shot: Dictionary = _shots[_shot]
	_line += 1

	# Кадр-заголовок (фінал): великий напис, який повільно з'являється
	if shot.has("title"):
		if _line > 0:
			_next_shot()
			return
		_busy = true
		hint.visible = false
		title.text = tr(shot.title)
		title.modulate.a = 0.0
		title.visible = true
		await create_tween().tween_property(title, "modulate:a", 1.0, 1.5).finished
		await get_tree().create_timer(1.0).timeout
		_busy = false
		return

	var lines: Array = shot.get("lines", [])
	if _line >= lines.size():
		_next_shot()
		return
	var speakers: Array = shot.get("speakers", [])
	_speaker = speakers[_line] if _line < speakers.size() else ""

	var events: Dictionary = shot.get("on_line", {}).get(_line, {})
	for key in events:
		match key:
			"sfx":
				Game.sfx(events.sfx)
			"shake":
				_shake()
			"dark":
				create_tween().tween_property(stage, "modulate", Color(0.05, 0.05, 0.1), 1.2)
			_:
				var actor: Sprite2D = _actors[key]
				for prop in events[key]:
					if prop == "moves":
						_move(actor, events[key].moves)
					elif prop == "flip":
						actor.flip_h = events[key].flip
					elif prop == "modulate":
						actor.modulate = Color(events[key].modulate)
					else:
						actor.set(prop, events[key][prop])

	var text := tr(lines[_line])
	# Робот говорить вищим «голосом», Ліра — трохи вищим, Крон — низьким
	_pitch = VOICE_PITCH.get(_speaker, 1.0)
	if text.begins_with("R-0"):
		_pitch = VOICE_PITCH.robot
	_type_last = 0
	caption.text = text
	caption.visible_ratio = 0.0
	caption_box.visible = true
	_typing = true
	_text_tween = create_tween()
	_text_tween.tween_property(caption, "visible_ratio", 1.0, text.length() * 0.03)
	_text_tween.tween_callback(func(): _typing = false)


func _build(shot: Dictionary) -> void:
	for child in stage.get_children():
		child.queue_free()
	_actors.clear()
	stage.modulate = Color.WHITE

	var bg: String = shot.get("bg", "black")
	if OUTDOOR.has(bg):
		for tex in OUTDOOR[bg]:
			BgFx.attach(_sprite("res://assets/%s.png" % tex, Vector2.ZERO, false))
		var ground := TileMapLayer.new()
		ground.tile_set = TILESET
		ground.z_index = 1
		for x in 21:
			ground.set_cell(Vector2i(x, 10), 0, Vector2i(0, 0))
			ground.set_cell(Vector2i(x, 11), 0, Vector2i(1, 0))
		stage.add_child(ground)
	elif bg == "black":
		var rect := ColorRect.new()
		rect.color = Color.BLACK
		rect.size = Vector2(320, 180)
		stage.add_child(rect)
	else:
		BgFx.attach(_sprite("res://assets/%s.png" % bg, Vector2.ZERO, false))

	for data in shot.get("actors", []):
		var s := _sprite("res://assets/%s.png" % data.tex, Vector2(data.pos[0], data.pos[1]), true)
		s.hframes = data.get("hframes", 1)
		s.frame = data.get("frame", 0)
		s.flip_h = data.get("flip", false)
		s.visible = data.get("visible", true)
		if data.has("modulate"):
			s.modulate = Color(data.modulate)
		s.z_index = 2 if data.get("front", false) else 0
		s.set_meta("data", data)
		_actors[data.id] = s
		if data.has("moves"):
			_move(s, data.moves)


## Рух персонажа по точках. Ходьба рівномірна, падіння — з прискоренням.
func _move(s: Sprite2D, moves: Array) -> void:
	var data: Dictionary = s.get_meta("data")
	var walk: bool = data.get("walk", false)
	s.set_meta("moving", true)
	var tw := s.create_tween()   # рух зупиняється разом із персонажем, коли кадр змінюється
	for m in moves:
		var step := tw.tween_property(s, "position", Vector2(m[0], m[1]), m[2])
		if walk:
			step.set_trans(Tween.TRANS_LINEAR)
		else:
			step.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_arrived.bind(s, data))


func _on_arrived(s: Sprite2D, data: Dictionary) -> void:
	s.set_meta("moving", false)
	if data.get("walk", false):
		s.frame = 0
	if data.has("land_sfx"):
		Game.sfx(data.land_sfx)
	if data.get("land_shake", false):
		_shake()


func _sprite(path: String, pos: Vector2, centered: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = centered
	s.position = pos
	stage.add_child(s)
	return s


func _shake() -> void:
	var tw := create_tween()
	for i in 6:
		tw.tween_property(stage, "position", Vector2(randf_range(-3, 3), randf_range(-3, 3)).round(), 0.04)
	tw.tween_property(stage, "position", Vector2.ZERO, 0.04)


func _finish() -> void:
	if _done:
		return
	_done = true
	Game.cutscene_finished()
