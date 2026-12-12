extends CharacterBody2D
## Іржавий жук: ходить туди-сюди, розвертається біля стін і країв.

signal stomped(pos: Vector2)

const SPEED := 30.0
const GRAVITY := 900.0

var dir := -1.0
var _anim_t := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("enemy")
	$Hurtbox.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 300.0)
	velocity.x = dir * SPEED
	move_and_slide()

	if is_on_wall() or (is_on_floor() and not _ground_ahead()):
		dir = -dir

	sprite.flip_h = dir < 0.0
	_anim_t += delta
	sprite.frame = int(_anim_t * 6.0) % 2


func _ground_ahead() -> bool:
	var from := global_position + Vector2(dir * 7.0, -2.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 8), 1)
	query.hit_from_inside = true
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Викликає гравець, коли приземлився жуку на спину.
func stomp() -> void:
	if is_queued_for_deletion():
		return
	Game.sfx("stomp")
	stomped.emit(global_position)
	queue_free()


## Дотик збоку — гравець отримує удар.
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_queued_for_deletion():
		body.hurt(global_position.x)
