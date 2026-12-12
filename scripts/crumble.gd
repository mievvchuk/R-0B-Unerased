extends AnimatableBody2D
## Стара балка: тримтить, коли на ній стоїш, потім обвалюється і згодом з'являється знову.

const SHAKE_TIME := 0.5
const RESPAWN_TIME := 3.0

var _state := "idle"   # idle -> shaking -> gone -> idle
var _t := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var detector: Area2D = $Detector


func _physics_process(delta: float) -> void:
	match _state:
		"idle":
			if _player_standing():
				_state = "shaking"
				_t = SHAKE_TIME
				Game.sfx("crumble")
		"shaking":
			_t -= delta
			sprite.position.x = roundf(randf_range(-1.0, 1.0))
			if _t <= 0.0:
				_fall()
		"gone":
			_t -= delta
			if _t <= 0.0:
				_restore()


func _player_standing() -> bool:
	for body in detector.get_overlapping_bodies():
		if body.is_in_group("player") and body.is_on_floor():
			return true
	return false


func _fall() -> void:
	_state = "gone"
	_t = RESPAWN_TIME
	shape.set_deferred("disabled", true)
	sprite.position.x = 0
	var tw := create_tween().set_parallel()
	tw.tween_property(sprite, "position:y", sprite.position.y + 24.0, 0.4)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.4)


func _restore() -> void:
	_state = "idle"
	shape.set_deferred("disabled", false)
	sprite.position.y = -4.5
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 1.0, 0.3)
