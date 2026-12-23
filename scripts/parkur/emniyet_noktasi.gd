class_name EmniyetNoktasi
extends Area2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")
var _etkin := false


func _ready() -> void:
	body_entered.connect(_girildi)


func _girildi(b: Node2D) -> void:
	if b.has_method("emniyet_ayarla"):
		b.emniyet_ayarla(global_position + Vector2(0, -38))
		if not _etkin:
			_etkin = true
			queue_redraw()


func _draw() -> void:
	N.levha(self, Rect2(-15, -5, 30, 6), N.TAS)
	for i in [-1, 1]:
		draw_line(Vector2(0, -7), Vector2(i * 8, -13), N.M, 5)
		draw_line(Vector2(0, -7), Vector2(i * 8, -13), N.ALTIN if _etkin else N.TAS, 2)
