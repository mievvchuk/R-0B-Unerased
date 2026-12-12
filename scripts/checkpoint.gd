extends Area2D
## Ліхтар-чекпоінт: після смерті робот з'являється біля останнього ввімкненого.

signal reached(pos: Vector2)

var active := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if active or not body.is_in_group("player"):
		return
	active = true
	$Sprite2D.frame = 1
	Game.sfx("checkpoint")
	reached.emit(global_position)
