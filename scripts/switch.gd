extends Area2D
## Кнопка на підлозі (частина 2). На карті: S. Коли робот на неї наступає,
## відчиняються ворота (G) праворуч від неї — до наступної кнопки.

signal pressed_switch(switch: Node2D)

const TEX := preload("res://assets/switch.png")

var pressed := false
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	_sprite.position = Vector2(0, -3)
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if pressed or not body.is_in_group("player"):
		return
	pressed = true
	_sprite.frame = 1
	Game.sfx("switch")
	pressed_switch.emit(self)
