extends Area2D
## Снаряд боса: бомба дрона, лазерний постріл або ударна хвиля меха.
## Ранить робота при дотику; зникає, коли влучає в стіну/підлогу або відлітає задалеко.

var velocity := Vector2.ZERO
var gravity_y := 0.0
var texture: Texture2D
var life := 4.0
var size := Vector2(6, 6)
var color := Color.WHITE

var _age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.modulate = color
	sprite.flip_h = velocity.x < 0.0
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y += gravity_y * delta
	position += velocity * delta
	if _age > life:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.hurt(global_position.x)
		_pop()
	elif _age > 0.05 and not body.is_in_group("enemy"):
		_pop()


func _pop() -> void:
	if is_queued_for_deletion():
		return
	if gravity_y > 0.0:
		Game.sfx("bomb")
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.4
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, 200)
	p.color = Color("e4793a")
	p.position = position
	get_parent().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	queue_free()
