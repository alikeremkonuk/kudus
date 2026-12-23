class_name TutunmaKenari
extends Area2D
# Tutunulabilir köşe işaretçisi (tasarım belgesi §5.5). Düğümün global_position'ı köşenin kendisidir.
# tutunma_yonu = +1: bloğun SOL üst köşesi (oyuncu sola doğru yaklaşır, sağa bakarak tutunur);
#                -1: bloğun SAĞ üst köşesi.

const P = preload("res://scripts/parkur/parkur_ayarlar.gd")

@export var tutunma_yonu: int = 1
@export var tirmanilabilir: bool = true
@export var sarkilabilir: bool = true


func _ready() -> void:
	add_to_group("tutunma_kenari")
	collision_layer = P.KATMAN_PARKUR
	collision_mask = 0
	monitoring = false
	monitorable = true
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = Vector2(8, 8)
		cs.shape = r
		add_child(cs)


func kose() -> Vector2:
	return global_position
