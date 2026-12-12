extends CharacterBody2D
## Робот R-0B — персонаж гравця.

signal hp_changed(hp: int)
signal shield_broken
signal died

# Налаштування руху (пікселі за секунду). Пограйтеся з цими числами!
const SPEED := 100.0
const ACCEL := 900.0
const FRICTION := 1100.0
const AIR_FRICTION := 300.0
const GRAVITY := 900.0
const MAX_FALL := 300.0
const JUMP_VELOCITY := -276.0         # ~2.5 тайли у висоту
const DOUBLE_JUMP_VELOCITY := -250.0
const COYOTE_TIME := 0.1              # можна стрибнути трохи після краю платформи
const JUMP_BUFFER := 0.1              # натискання трохи до приземлення теж рахується
const DASH_SPEED := 270.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45
const SHOT_COOLDOWN := 0.22           # бластер: пауза між пострілами
const AIM_LIMIT := deg_to_rad(65.0)   # наскільки круто заряд доводиться на боса

const ShotScript := preload("res://scripts/player_shot.gd")
const BLASTER_TEX := preload("res://assets/blaster.png")

var max_hp := 3                       # з модулем «Броня» — 4
var hp := 3
var has_double_jump := false
var can_control := false

var _coyote := 0.0
var _buffer := 0.0
var _double_used := false
var _invuln := 0.0
var shield := false                   # «Щит R-0A»: поглинає один удар, заряджається на чекпоінтах
var _shield_t := 0.0
var _anim_t := 0.0
var _blink_t := 2.0
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_used := false               # у повітрі ривок можна зробити один раз
var armed := false                    # бластер Ліри: видається на арені боса
var _shot_cd := 0.0
var _blaster: Sprite2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	# Серця залежать від складності; «Броня» додає одне (окрім хардкору)
	max_hp = Game.DIFF_HP[Game.difficulty()]
	if Game.has_module("armor") and not Game.is_hardcore():
		max_hp += 1
	hp = max_hp
	shield = Game.has_module(Game.PART_MODULE)


## Заряджає «Щит R-0A» (на чекпоінті та після відродження).
func recharge_shield() -> void:
	if Game.has_module(Game.PART_MODULE) and not shield:
		shield = true
		queue_redraw()


func _draw() -> void:
	if not shield:
		return
	# блакитне мерехтливе коло навколо робота
	var a := 0.35 + 0.2 * sin(_shield_t * 5.0)
	draw_arc(Vector2(0, -8), 11.0, 0.0, TAU, 20, Color(0.17, 0.91, 0.96, a), 1.0)


func _physics_process(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right") if can_control else 0.0

	# Горизонтальний рух з розгоном і гальмуванням
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
		sprite.flip_h = dir < 0.0
	else:
		var f := FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, f * delta)

	# Гравітація. Якщо відпустити стрибок раніше — стрибок нижчий.
	var g := GRAVITY
	if velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		g *= 2.2
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)

	if is_on_floor():
		_coyote = COYOTE_TIME
		_double_used = false
	else:
		_coyote -= delta

	if can_control and Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER
	else:
		_buffer -= delta

	if _buffer > 0.0:
		if _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote = 0.0
			_buffer = 0.0
			Game.sfx("jump")
		elif has_double_jump and not _double_used:
			velocity.y = DOUBLE_JUMP_VELOCITY
			_double_used = true
			_buffer = 0.0
			Game.sfx("djump")
			_puff()

	_dash(delta)
	_shoot(delta)
	move_and_slide()
	_check_stomp()
	_animate(delta)

	if shield:
		_shield_t += delta
		queue_redraw()
	if _invuln > 0.0:
		_invuln -= delta
		sprite.visible = int(_invuln * 20.0) % 2 == 0
	else:
		sprite.visible = true


## Бластер у руки (на початку бою з босом) або геть (після перемоги).
func set_armed(value: bool) -> void:
	armed = value
	if armed and _blaster == null:
		_blaster = Sprite2D.new()
		_blaster.texture = BLASTER_TEX
		add_child(_blaster)
	if _blaster:
		_blaster.visible = armed
		_place_blaster()


func _place_blaster() -> void:
	var side := -1.0 if sprite.flip_h else 1.0
	_blaster.position = Vector2(side * 6.0, -7.0)
	_blaster.flip_h = sprite.flip_h


## Постріл: Z або J. Заряд летить уперед, а якщо бос попереду — трохи доводиться на нього.
func _shoot(delta: float) -> void:
	_shot_cd -= delta
	if not armed:
		return
	_place_blaster()
	if not can_control or _shot_cd > 0.0 or not Input.is_action_pressed("shoot"):
		return
	_shot_cd = SHOT_COOLDOWN
	var side := -1.0 if sprite.flip_h else 1.0
	var muzzle := global_position + Vector2(side * 11.0, -8.0)
	var aim := Vector2(side, 0.0)
	var boss := _boss_target()
	if boss:
		var to_boss := boss.global_position + Vector2(0, -8) - muzzle
		# доводимо лише на боса попереду і не крутіше ніж AIM_LIMIT від горизонталі
		if signf(to_boss.x) == side:
			aim = aim.rotated(clampf(aim.angle_to(to_boss), -AIM_LIMIT, AIM_LIMIT))
	var shot: Area2D = ShotScript.new()
	shot.direction = aim
	shot.global_position = muzzle
	get_parent().add_child(shot)
	_blaster.position.x -= side * 1.0     # віддача
	Game.sfx("shoot")


func _boss_target() -> Node2D:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.has_method("shot_hit") and not e.dead:
			return e
	return null


## Ривок (модуль із майстерні): Shift або X — швидкий кидок уперед, навіть у повітрі.
func _dash(delta: float) -> void:
	_dash_cd -= delta
	if is_on_floor():
		_dash_used = false
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = Vector2((-1.0 if sprite.flip_h else 1.0) * DASH_SPEED, 0.0)
		if int(_dash_t * 60.0) % 2 == 0:
			_afterimage()
		return
	if can_control and Game.has_module("dash") and Input.is_action_just_pressed("dash") \
			and _dash_cd <= 0.0 and not _dash_used:
		_dash_t = DASH_TIME
		_dash_cd = DASH_COOLDOWN
		_dash_used = not is_on_floor()
		Game.sfx("dash")


func _afterimage() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(0.17, 0.91, 0.96, 0.5)
	get_parent().add_child(ghost)
	ghost.global_position = sprite.global_position
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.2)
	tw.tween_callback(ghost.queue_free)


func _animate(delta: float) -> void:
	if not is_on_floor():
		sprite.frame = 3
	elif absf(velocity.x) > 10.0:
		_anim_t += delta
		sprite.frame = 1 + int(_anim_t * 10.0) % 2
	else:
		_blink_t -= delta
		if _blink_t < 0.0:
			_blink_t = randf_range(2.0, 4.0)
		sprite.frame = 4 if _blink_t < 0.12 else 0


## Якщо робот приземлився зверху на ворога — ворога розчавлено.
func _check_stomp() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var enemy := c.get_collider()
		if enemy and enemy.is_in_group("enemy") and c.get_normal().y < -0.7:
			enemy.stomp()
			bounce()
			return


## Відскок після стрибка на ворога.
func bounce() -> void:
	velocity.y = JUMP_VELOCITY * 0.8
	_double_used = false


## Удар ворогом: мінус одне серце і відкидання.
func hurt(from_x: float) -> void:
	if _invuln > 0.0:
		return
	if shield:
		shield = false
		queue_redraw()
		_invuln = 1.0
		velocity = Vector2(signf(global_position.x - from_x) * 160.0, -180.0)
		Game.sfx("boss_hit")
		shield_broken.emit()
		return
	hp -= 1
	_invuln = 1.5
	velocity = Vector2(signf(global_position.x - from_x) * 160.0, -180.0)
	Game.sfx("hurt")
	hp_changed.emit(hp)
	if hp <= 0:
		died.emit()


func is_invulnerable() -> bool:
	return _invuln > 0.0


## Вимикає робота (під час вибуху / перемоги).
func disable() -> void:
	can_control = false
	visible = false
	set_physics_process(false)
	velocity = Vector2.ZERO


func respawn_at(pos: Vector2, full_hp: bool) -> void:
	global_position = pos
	reset_physics_interpolation()   # щоб робот не «пролітав» екраном при телепорті
	velocity = Vector2.ZERO
	if full_hp:
		hp = max_hp
	recharge_shield()
	hp_changed.emit(hp)
	visible = true
	set_physics_process(true)
	can_control = true
	_invuln = 1.0
	camera.reset_smoothing()


func _puff() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 8
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector2.DOWN
	p.spread = 60.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color("2ce8f5")
	get_parent().add_child(p)
	p.global_position = global_position
	p.emitting = true
	p.finished.connect(p.queue_free)
