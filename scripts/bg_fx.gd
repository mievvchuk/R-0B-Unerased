extends Node2D
## «Живий» фон. Додається дочірнім вузлом до картинки фону (BgFx.attach(sprite)).
## Сам знаходить на картинці:
##   - зірки (білі й блакитні точки на темному небі) — мерехтять, інколи спалахують;
##   - вікна (жовті й фіолетові прямокутники до 3x3) — у кімнатах вмикають і вимикають світло;
##   - червоні вогники (антени, кран) — блимають.
## На небі з зірками інколи пролітає падаюча зірка.

const STAR_COLORS := [Color("ffffff"), Color("94b0c2")]
const WINDOW_COLORS := [Color("feae34"), Color("4a3b63")]
const LIGHT_COLOR := Color("e43b44")

static var _cache := {}   # шлях картинки -> знайдені зірки, вікна, вогники

var _stars: Array = []    # [позиція, колір, колір фону, фаза, швидкість]
var _windows: Array = []  # [прямокутник, колір фону, увімкнено]
var _lights: Array = []   # [позиція, колір фону, фаза]
var _t := 0.0
var _next_switch := 0.5
var _meteor_time := 4.0
var _meteor := {}


## Додати ефекти до картинки фону (Sprite2D з centered = false).
static func attach(sprite: Sprite2D) -> void:
	if sprite.texture == null:
		return
	for child in sprite.get_children():
		if child.get_script() == load("res://scripts/bg_fx.gd"):
			child.queue_free()   # картинку змінили — шукаємо заново
	var fx = load("res://scripts/bg_fx.gd").new()
	fx.setup(sprite.texture)
	sprite.add_child(fx)


func setup(tex: Texture2D) -> void:
	var key := tex.resource_path
	if not _cache.has(key):
		_cache[key] = _scan(tex.get_image())
	var data: Dictionary = _cache[key]
	for s in data.stars:
		_stars.append([s[0], s[1], s[2], randf() * TAU, randf_range(1.5, 4.0)])
	for w in data.windows:
		_windows.append([w[0], w[1], randf() > 0.12])
	for l in data.lights:
		_lights.append([l[0], l[1], randf() * 1.6])
	_meteor_time = randf_range(3.0, 8.0)
	set_process(not (_stars.is_empty() and _windows.is_empty() and _lights.is_empty()))


func _process(delta: float) -> void:
	_t += delta
	# Хтось у будинку вмикає або вимикає світло
	_next_switch -= delta
	if _next_switch <= 0.0 and not _windows.is_empty():
		_next_switch = randf_range(0.15, 0.6)
		var w: Array = _windows.pick_random()
		if not w[2]:
			w[2] = true            # світло ввімкнули
		elif randf() < 0.5:
			w[2] = false           # вимкнули
	# Падаюча зірка
	if _stars.size() > 20:
		_meteor_time -= delta
		if _meteor_time <= 0.0:
			_meteor_time = randf_range(6.0, 14.0)
			_meteor = {"pos": Vector2(randf_range(60, 300), randf_range(5, 40)), "age": 0.0}
		if not _meteor.is_empty():
			_meteor.age += delta
			if _meteor.age > 0.7:
				_meteor = {}
	queue_redraw()


func _draw() -> void:
	for s in _stars:
		var a: float = 0.5 + 0.5 * sin(_t * s[4] + s[3])
		var c: Color = s[2].lerp(s[1], a * a)
		draw_rect(Rect2(s[0], Vector2.ONE), c)
		if a > 0.985 and s[1] == STAR_COLORS[0]:
			# спалах: маленький хрестик
			var glow := Color(s[1], 0.5)
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_rect(Rect2(s[0] + d, Vector2.ONE), glow)
	for w in _windows:
		if not w[2]:
			draw_rect(w[0], w[1])
	for l in _lights:
		if fmod(_t + l[2], 1.6) > 0.8:
			if l[1].a > 0.5:
				draw_rect(Rect2(l[0], Vector2.ONE), l[1])   # вогник згас
		else:
			draw_rect(Rect2(l[0] - Vector2.ONE, Vector2(3, 3)), Color(LIGHT_COLOR, 0.35))   # світиться
	if not _meteor.is_empty():
		var head: Vector2 = _meteor.pos + Vector2(-90, 45) * _meteor.age
		var fade: float = 1.0 - _meteor.age / 0.7
		for i in 8:
			var p := (head + Vector2(i, -i * 0.5)).round()
			draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, fade * (1.0 - i / 8.0)))


static func _scan(img: Image) -> Dictionary:
	var result := {"stars": [], "windows": [], "lights": []}
	if img == null:
		return result
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()

	var is_color := func(x: int, y: int, colors: Array) -> bool:
		if x < 0 or y < 0 or x >= w or y >= h:
			return false
		var c := img.get_pixel(x, y)
		for k in colors:
			if c.is_equal_approx(k):
				return true
		return false

	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if is_color.call(x, y, STAR_COLORS):
				# одна світла точка на темному тлі (не плями на місяці)
				var bg := img.get_pixel(maxi(x - 1, 0), y)
				if bg.a > 0.5 and bg.v < 0.45 and not is_color.call(x + 1, y, STAR_COLORS) \
						and not is_color.call(x, y + 1, STAR_COLORS):
					result.stars.append([Vector2(x, y), c, bg])
			elif is_color.call(x, y, WINDOW_COLORS) and not is_color.call(x - 1, y, [c]) and not is_color.call(x, y - 1, [c]):
				# лівий верхній кут вікна: міряємо розмір
				var ww := 1
				while ww < 5 and is_color.call(x + ww, y, [c]):
					ww += 1
				var hh := 1
				while hh < 5 and is_color.call(x, y + hh, [c]):
					hh += 1
				var bg := img.get_pixel(maxi(x - 1, 0), y)
				if ww <= 3 and hh <= 3 and bg.a > 0.5:
					result.windows.append([Rect2(x, y, ww, hh), bg])
			elif c.is_equal_approx(LIGHT_COLOR):
				result.lights.append([Vector2(x, y), img.get_pixel(maxi(x - 1, 0), y)])
	return result
