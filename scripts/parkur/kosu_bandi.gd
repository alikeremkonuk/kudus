class_name KosuBandi
extends Area2D
# Sol üst köşeden ölçülür. Koşu alanı arka duvarda kalır.
const N = preload("res://scripts/parkur/nesne_ortak.gd")

@export var boyut: Vector2 = Vector2(400, 150):
	set(v):
		boyut = v
		if is_node_ready():
			_olculendir()

var _alan := CollisionShape2D.new()


func _ready() -> void:
	add_to_group("kosu_bandi")
	collision_layer = N.P.KATMAN_PARKUR
	collision_mask = 0
	monitoring = false
	_alan.shape = RectangleShape2D.new()
	add_child(_alan)
	_olculendir()


func _olculendir() -> void:
	_alan.shape.size = boyut
	_alan.position = boyut * 0.5
	queue_redraw()


func alan_dunya() -> Rect2:
	return Rect2(global_position, boyut)


func _draw() -> void:
	var orta := boyut * 0.5
	draw_rect(Rect2(Vector2.ZERO, boyut), Color("b8825150"))
	for y in [3.0, boyut.y - 3]:
		draw_line(Vector2(0, y), Vector2(boyut.x, y), N.KREM, 3)
	var h := minf(30, boyut.y * 0.3)
	N.levha(self, Rect2(0, orta.y - h, boyut.x, 2 * h), Color("e5b87b"))
	for i in 3:
		var x := orta.x + (i - 1.5) * h
		for yon in [-1, 1]:
			var a := Vector2(x, orta.y + yon * h * 0.65)
			var b := Vector2(x + h * 0.62, orta.y)
			draw_line(a + Vector2(0, 3), b + Vector2(0, 3), N.KREM, 9, true)
			draw_line(a, b, N.KOYU, 9, true)
			draw_line(a, b, N.SEDIR, 4, true)
	for x in [9.0, boyut.x - 9]:
		for y in [orta.y - h + 9, orta.y + h - 9]:
			N.percin(self, Vector2(x, y))
