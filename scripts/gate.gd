extends StaticBody2D
## Ворота (частина 2). На карті: G — один блок 16x16. Відчиняє їх кнопка S.

const TEX := preload("res://assets/gate.png")

var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group("gate")
	collision_layer = 1
	collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.texture = TEX
	add_child(sprite)
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	_shape.shape = rect
	add_child(_shape)


func open(delay := 0.0) -> void:
	_shape.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(self, "position:y", position.y - 14.0, 0.35)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
