extends Area2D
## Заряд бластера R-0B. Летить прямо, ранить боса, зникає від стіни або підлоги.

const TEX := preload("res://assets/player_shot.png")
const SPEED := 260.0
const LIFE := 1.2

var direction := Vector2.RIGHT

var _age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4        # світ і вороги
	var sprite := Sprite2D.new()
	sprite.texture = TEX
	sprite.rotation = direction.angle()
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6, 3)
	shape.shape = rect
	shape.rotation = direction.angle()
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	position += direction * SPEED * delta
	if _age > LIFE:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("shot_hit"):
		body.shot_hit()
		_pop(Color("feae34"))
	elif not body.is_in_group("player"):
		_pop(Color("2ce8f5"))


func _pop(color: Color) -> void:
	if is_queued_for_deletion():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 6
	p.lifetime = 0.25
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2.ZERO
	p.color = color
	p.position = position
	get_parent().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	queue_free()
