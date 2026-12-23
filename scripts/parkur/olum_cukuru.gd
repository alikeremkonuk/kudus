class_name OlumCukuru
extends Area2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")
enum Tur { KAZIK, SU, BOSLUK }

signal dusuldu

@export var tur: Tur = Tur.KAZIK
@export var hasar := N.P.CUKUR_HASAR


func _ready() -> void:
	if tur == Tur.SU and hasar == N.P.CUKUR_HASAR:
		hasar = N.P.SU_HASAR
	body_entered.connect(_girildi)


func _girildi(b: Node2D) -> void:
	if b.has_method("cukur_dusus"):
		b.cukur_dusus(hasar)
		dusuldu.emit()


func _draw() -> void:
	if tur == Tur.KAZIK:
		return
	var r: Rect2 = $CarpismaSekli.shape.get_rect()
	r.position += $CarpismaSekli.position
	draw_rect(r, Color("214655") if tur == Tur.SU else N.M)
	if tur == Tur.SU:
		draw_line(r.position, r.position + Vector2(r.size.x, 0), Color("95dad2"), 3)
		for i in range(0, int(r.size.x) - 18, 25):
			var p := r.position + Vector2(i, 6 + (i * 7) % 19)
			draw_line(p, p + Vector2(15, 0), Color("4c908e"), 2)
