extends Area2D
## Лазер (частина 2). На карті: L — під стелею. Промінь б'є вниз до підлоги,
## вмикається й вимикається по черзі. Перед увімкненням промінь тонко блимає — це попередження.

const TEX := preload("res://assets/laser.png")
const WARN := 0.45

var length := 64.0     # довжина променя (рахує level.gd)
var on_time := 1.3
var off_time := 1.6
var phase := 0.0       # зсув, щоб сусідні лазери вмикались не разом

var _t := 0.0
var _on := false
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	_sprite.position = Vector2(0, -5)
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4, length)
	shape.shape = rect
	shape.position = Vector2(0, -2 + length / 2.0)
	add_child(shape)
	_t = phase
	if Game.difficulty() == 0:   # легко: лазер світить коротше
		on_time = 0.9
		off_time = 2.0


func _physics_process(delta: float) -> void:
	_t = fmod(_t + delta, on_time + off_time)
	var now_on := _t >= off_time
	if now_on and not _on and _near_player():
		Game.sfx("laser")
	_on = now_on
	_sprite.frame = 1 if _on or _t > off_time - WARN else 0
	if _on:
		for body in get_overlapping_bodies():
			if body.is_in_group("player"):
				body.hurt(global_position.x + (8.0 if randf() < 0.5 else -8.0))
	queue_redraw()


func _near_player() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p != null and p.global_position.distance_to(global_position) < 220.0


func _draw() -> void:
	var top := -2.0
	if _on:
		var glow := 0.75 + 0.25 * sin(_t * 40.0)
		draw_rect(Rect2(-2, top, 4, length), Color(0.89, 0.23, 0.27, 0.35 * glow))
		draw_rect(Rect2(-1, top, 2, length), Color(1.0, 0.55, 0.55, glow))
		draw_rect(Rect2(-3, top + length - 2, 6, 2), Color(1, 0.8, 0.5, 0.7))
	elif _t > off_time - WARN and int(_t * 20.0) % 2 == 0:
		draw_rect(Rect2(-0.5, top, 1, length), Color(0.89, 0.23, 0.27, 0.45))
