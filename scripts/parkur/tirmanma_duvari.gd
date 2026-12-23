class_name TirmanmaDuvari
extends Area2D
# Konum yüzün üst ucudur. Kalaslar taşın içinde, temas payı dışındadır.
const N = preload("res://scripts/parkur/nesne_ortak.gd")

@export var yon: int = 1:
	set(v):
		yon = 1 if v >= 0 else -1
		queue_redraw()
@export var yukseklik: float = 200.0:
	set(v):
		yukseklik = maxf(v, 1.0)
		if is_node_ready():
			_olculendir()

var _alan := CollisionShape2D.new()


func _ready() -> void:
	add_to_group("tirmanma_duvari")
	collision_layer = N.P.KATMAN_PARKUR
	collision_mask = 0
	monitoring = false
	_alan.shape = RectangleShape2D.new()
	add_child(_alan)
	_olculendir()


func _olculendir() -> void:
	_alan.shape.size = Vector2(2 * (N.P.DUVAR_PAY + 1), yukseklik)
	_alan.position.y = yukseklik * 0.5
	queue_redraw()


func yuz_x() -> float:
	return global_position.x


func iceriyor_mu(y: float) -> bool:
	return y >= global_position.y and y <= global_position.y + yukseklik


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(yon, 1))
	for i in 2:
		var x := -24 + 12 * i
		N.levha(self, Rect2(x, 0, 12, yukseklik), N.SEDIR.lightened(i * 0.12))
		draw_line(Vector2(x + 3, 3), Vector2(x + 3, yukseklik - 3), N.BRONZ, 2)
	for y in range(20, int(yukseklik) - 10, 24):
		draw_line(Vector2(-18, y - 4), Vector2(0, y), N.M, 5)
		draw_line(Vector2(-17, y - 2), Vector2(0, y + 2), N.KREM, 2)
	for y in [0.0, yukseklik - 10]:
		N.levha(self, Rect2(-26, y, 27, 10), N.BRONZ)
		N.percin(self, Vector2(-20, y + 5))
		N.percin(self, Vector2(-5, y + 5))
