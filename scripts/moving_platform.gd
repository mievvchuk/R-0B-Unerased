extends AnimatableBody2D
## Рухома платформа (частина 2). На карті: M — їздить вправо, V — їздить угору.
## На неї можна застрибнути знизу, як на тонку балку.

const TEX := preload("res://assets/platform.png")

var axis := Vector2.RIGHT      # куди їде від стартової точки
var distance := 48.0           # на скільки пікселів
var period := 3.2              # секунд на повний цикл туди й назад

var _origin := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.texture = TEX
	sprite.position = Vector2(0, 1)
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 6)
	shape.shape = rect
	shape.one_way_collision = true
	add_child(shape)
	_origin = position


func _physics_process(delta: float) -> void:
	_t += delta
	var k := 0.5 - 0.5 * cos(_t * TAU / period)    # плавно 0 -> 1 -> 0
	position = (_origin + axis * distance * k).round()
