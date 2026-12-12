extends Area2D
## Фальшива стіна (секрет). На карті: H. Виглядає як звичайна земля з тріщинкою,
## але робот проходить крізь неї. Щойно він туди зайде — стіна стає напівпрозорою.

const TILES := preload("res://assets/tiles.png")

var top := false            # верхній тайл стіни (з травою/краєм)
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 1
	_sprite = Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = TILES
	atlas.region = Rect2(0 if top else 16, 0, 16, 16)
	_sprite.texture = atlas
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	add_child(shape)
	add_to_group("fake_wall")
	body_entered.connect(_on_enter)


func _draw() -> void:
	# ледь помітна тріщинка — підказка уважному гравцеві
	var c := Color(0.07, 0.07, 0.12, 0.8)
	draw_line(Vector2(-2, -5), Vector2(1, -1), c)
	draw_line(Vector2(1, -1), Vector2(-1, 3), c)


func _on_enter(body: Node2D) -> void:
	if not body.is_in_group("player") or has_meta("open"):
		return
	# Секрет знайдено: уся фальшива стіна поруч стає напівпрозорою й такою лишається
	Game.sfx("secret")
	for w in get_tree().get_nodes_in_group("fake_wall"):
		if w.global_position.distance_to(global_position) < 120.0:
			w.set_meta("open", true)
			w.create_tween().tween_property(w, "modulate:a", 0.3, 0.4)
