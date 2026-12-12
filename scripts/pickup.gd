extends Area2D
## Предмет, який можна підібрати: гайка ("bolt") або чип ("chip").

signal collected(kind: String, pos: Vector2)

@export_enum("bolt", "chip", "part") var kind := "bolt"

var _t := 0.0
var _base_y := 0.0
var _pulled := false   # модуль «Магніт»: гайка вже летить до робота


func _ready() -> void:
	$Sprite2D.texture = load("res://assets/%s.png" % kind)
	_t = randf() * TAU
	_base_y = position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if kind == "bolt" and Game.has_module("magnet"):
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p and p.visible:
			var target := p.global_position + Vector2(0, -9)
			if _pulled or global_position.distance_to(target) < 56.0:
				_pulled = true
				global_position = global_position.move_toward(target, 230.0 * delta)
				return
	_t += delta * 3.0
	position.y = _base_y + roundf(sin(_t) * 1.5)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		collected.emit(kind, global_position)
		queue_free()
