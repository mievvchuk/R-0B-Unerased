extends Area2D
## Старий термінал наприкінці рівня.

signal activated

var _used := false
var _t := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	$Sprite2D.frame = int(_t * 2.0) % 2


func _on_body_entered(body: Node2D) -> void:
	if _used or not body.is_in_group("player"):
		return
	_used = true
	activated.emit()
