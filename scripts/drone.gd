extends AnimatableBody2D
## Дрон-охоронець: літає вліво-вправо. На нього можна стрибнути згори, як на жука.

signal stomped(pos: Vector2)

@export var range_px := 40.0   # наскільки далеко відлітає від стартової точки
@export var speed := 1.3

var _origin := Vector2.ZERO
var _t := 0.0
var _anim_t := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("enemy")
	_origin = position
	_t = randf() * TAU
	$Hurtbox.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_t += delta * speed
	position = _origin + Vector2(sin(_t) * range_px, roundf(sin(_t * 3.0) * 2.0))
	sprite.flip_h = cos(_t) < 0.0
	_anim_t += delta
	sprite.frame = int(_anim_t * 16.0) % 2


## Викликає гравець, коли приземлився згори.
func stomp() -> void:
	if is_queued_for_deletion():
		return
	Game.sfx("stomp")
	stomped.emit(global_position)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_queued_for_deletion():
		body.hurt(global_position.x)
