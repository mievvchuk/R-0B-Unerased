extends AnimatableBody2D
## Бос. На карті: B (на підлозі арени). Тип і здоров'я задає рівень у level.gd ("boss": {...}).
##
##   "drone" — Великий дрон-сторож: літає над ареною, кидає бомби, іноді пікірує вниз.
##             Коли він низько — стрибай йому на спину!
##   "mech"  — мех: ходить, стріляє лазером і стрибає з ударною хвилею.
##             Стрибай на кабіну згори.
## Бос вмикається, коли робот заходить на арену (ARENA тайлів ліворуч від B).
## Здоров'я рахується в очках: кожне «серце» з level.gd = HEART очок.
## Заряд бластера знімає 1 очко, стрибок згори — ціле серце.

signal boss_hit(hp: int, max_hp: int)
signal activated
signal defeated(pos: Vector2)

const ProjectileScript := preload("res://scripts/projectile.gd")
const BOMB := preload("res://assets/bomb.png")
const SHOT := preload("res://assets/shot.png")
const ARENA := 11          # тайлів від B ліворуч, де вмикається бій
const HALF := 9            # наскільки далеко від B бос може відходити (тайлів)
const HEART := 8           # очок здоров'я в одному серці боса

var kind := "drone"
var max_hp := 3            # у серцях (з level.gd); у _ready множиться на HEART
var title_key := "BOSS_DRONE"
var achievement := ""

var hp := 3
var active := false
var dead := false

var _home := Vector2.ZERO  # точка B (на підлозі)
var _floor_y := 0.0
var _t := 0.0
var _anim := 0.0
var _invuln := 0.0
var _flash := 0.0          # біле блимання від влучання заряду
var _timer := 2.0
var _dir := -1.0
var _vy := 0.0
var _on_ground := true
var _swoop := 0.0          # дрон: скільки ще висіти внизу
var _bombs := 0
var _sprite: Sprite2D
var _hurtbox: Area2D


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 0
	sync_to_physics = false   # позицію рахуємо самі, крок за кроком
	max_hp *= HEART
	hp = max_hp
	_home = position
	_floor_y = position.y
	_sprite = Sprite2D.new()
	_hurtbox = Area2D.new()
	_hurtbox.collision_layer = 0
	_hurtbox.collision_mask = 2
	var body_shape := CollisionShape2D.new()
	var hurt_shape := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	if kind == "drone":
		_sprite.texture = load("res://assets/boss_drone.png")
		_sprite.hframes = 2
		body_rect.size = Vector2(30, 10)
		body_shape.position = Vector2(0, 0)
		hurt_rect.size = Vector2(34, 8)
		hurt_shape.position = Vector2(0, 4)
		position.y = _floor_y - 72
	else:
		_sprite.texture = load("res://assets/boss_mech.png")
		_sprite.hframes = 3
		_sprite.position = Vector2(0, -16)
		body_rect.size = Vector2(20, 26)
		body_shape.position = Vector2(0, -13)
		hurt_rect.size = Vector2(26, 20)
		hurt_shape.position = Vector2(0, -9)
	body_shape.shape = body_rect
	hurt_shape.shape = hurt_rect
	add_child(_sprite)
	add_child(body_shape)
	_hurtbox.add_child(hurt_shape)
	add_child(_hurtbox)
	_hurtbox.body_entered.connect(_on_touch)


func _physics_process(delta: float) -> void:
	delta *= Game.boss_speed()   # на легкій складності бос повільніший, на хардкорі — швидший
	_t += delta
	_anim += delta
	if dead:
		return
	if not active:
		var p := _player()
		if p and p.global_position.x > global_position.x - ARENA * 16 and p.visible:
			active = true
			activated.emit()
		elif kind == "drone":
			position.y = _floor_y - 72 + roundf(sin(_t * 2.0) * 2.0)
			_sprite.frame = int(_anim * 14.0) % 2
		return
	_flash -= delta
	if _invuln > 0.0:
		_invuln -= delta
		_sprite.modulate = Color(1, 0.4, 0.4) if int(_invuln * 16.0) % 2 == 0 else Color.WHITE
	elif _flash > 0.0:
		_sprite.modulate = Color(2.5, 2.5, 2.5)
	else:
		_sprite.modulate = Color.WHITE
	if kind == "drone":
		_drone(delta)
	else:
		_mech(delta)
	# Робот торкнувся боком — боляче (перевіряємо щокадру, а не лише при вході)
	for body in _hurtbox.get_overlapping_bodies():
		_on_touch(body)


## Наскільки бос розлючений: 0 (повне здоров'я) .. 1 (останнє серце).
func _rage() -> float:
	return 1.0 - float(hp - 1) / maxf(max_hp - 1, 1)


# ---------------------------------------------------------------- Дрон

func _drone(delta: float) -> void:
	_sprite.frame = int(_anim * 14.0) % 2
	var speed := 50.0 + 40.0 * _rage()
	var high := _floor_y - 72
	var low := _floor_y - 22          # так низько, що можна застрибнути зверху
	if _swoop > 0.0:
		_swoop -= delta
		position.y = move_toward(position.y, low, 140.0 * delta)
		if _swoop <= 0.0:
			_timer = 1.2
		return
	position.y = move_toward(position.y, high + roundf(sin(_t * 2.0) * 2.0), 80.0 * delta)
	position.x += _dir * speed * delta
	if position.x < _home.x - HALF * 16:
		_dir = 1.0
	elif position.x > _home.x + HALF * 16:
		_dir = -1.0
	_sprite.flip_h = _dir > 0.0
	_timer -= delta
	if _timer <= 0.0 and absf(position.y - high) < 4.0:
		_bombs += 1
		if _bombs % 3 == 0:
			_swoop = 2.0 - 0.6 * _rage()       # пікірує вниз
		else:
			_fire(BOMB, Vector2(0, 10), Vector2(_dir * 20.0, 0), 500.0, Vector2(6, 6), Color.WHITE)
			if _rage() > 0.5:
				_fire(BOMB, Vector2(0, 10), Vector2(-_dir * 40.0, -40), 500.0, Vector2(6, 6), Color.WHITE)
		_timer = 1.1 - 0.4 * _rage()


# ---------------------------------------------------------------- Мех

func _mech(delta: float) -> void:
	var p := _player()
	var speed := 30.0 + 35.0 * _rage()
	if _on_ground and p:
		_dir = signf(p.global_position.x - global_position.x)
		if _dir == 0.0:
			_dir = 1.0
	_sprite.flip_h = _dir < 0.0
	position.x += _dir * speed * delta * (1.0 if _on_ground else 2.2)
	position.x = clampf(position.x, _home.x - HALF * 16, _home.x + HALF * 16)
	if not _on_ground:
		_vy += 700.0 * delta
		position.y += _vy * delta
		if position.y >= _floor_y:
			position.y = _floor_y
			_on_ground = true
			Game.sfx("bomb")
			# Ударна хвиля в обидва боки — перестрибни!
			for d in [-1.0, 1.0]:
				_fire(SHOT, Vector2(d * 14.0, -4), Vector2(d * 110.0, 0), 0.0, Vector2(8, 4), Color("feae34"))
	if _invuln > 0.0:
		_sprite.frame = 2                     # кадр «удар»
	elif _on_ground:
		_sprite.frame = int(_anim * 4.0) % 2  # крок A / крок B
	else:
		_sprite.frame = 0
	_timer -= delta
	if _timer <= 0.0 and _on_ground:
		if randf() < 0.45:
			_vy = -300.0                      # стрибок
			_on_ground = false
		else:
			Game.sfx("laser")
			_fire(SHOT, Vector2(_dir * 16.0, -12), Vector2(_dir * 150.0, 0), 0.0, Vector2(8, 3), Color.WHITE)
			if _rage() > 0.5:
				_fire(SHOT, Vector2(_dir * 16.0, -26), Vector2(_dir * 150.0, 0), 0.0, Vector2(8, 3), Color.WHITE)
		_timer = 2.0 - 0.8 * _rage()


func _fire(tex: Texture2D, offset: Vector2, vel: Vector2, grav: float, size: Vector2, color: Color) -> void:
	var b: Area2D = ProjectileScript.new()
	b.texture = tex
	b.velocity = vel
	b.gravity_y = grav
	b.size = size
	b.color = color
	b.position = position + offset
	get_parent().add_child(b)


# ---------------------------------------------------------------- Удари

## Влучання заряду бластера: мінус одне очко.
func shot_hit() -> void:
	if dead or not active:
		return
	hp -= 1
	_flash = 0.06
	Game.sfx("boss_zap")
	boss_hit.emit(hp, max_hp)
	if hp <= 0:
		_die()


## Робот стрибнув згори: мінус ціле серце.
func stomp() -> void:
	if dead or _invuln > 0.0 or not active:
		return
	hp -= HEART
	_invuln = 1.2
	Game.sfx("boss_hit")
	boss_hit.emit(hp, max_hp)
	if kind == "drone":
		_swoop = 0.0
		_timer = 0.8
		position.y -= 6.0
	else:
		_timer = 0.6
	if hp <= 0:
		_die()


func _on_touch(body: Node2D) -> void:
	if dead or not body.is_in_group("player"):
		return
	body.hurt(global_position.x)


func _die() -> void:
	dead = true
	Game.sfx("boss_down")
	if achievement != "":
		Game.unlock(achievement)
	collision_layer = 0
	_hurtbox.set_deferred("monitoring", false)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color(3, 3, 3), 0.15)
	tw.tween_property(_sprite, "modulate", Color(1, 1, 1, 0), 0.8)
	tw.parallel().tween_property(self, "position:y", position.y + 6.0, 0.8)
	tw.tween_callback(func():
		defeated.emit(global_position)
		queue_free())


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D
