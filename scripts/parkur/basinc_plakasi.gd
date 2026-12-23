class_name BasincPlakasi
extends Area2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")
enum Mod { ANLIK, KALICI }

signal basildi
signal birakildi

@export var mod: Mod = Mod.ANLIK
@export var yalniz_agirlik := false
@export var hedefler: Array[NodePath] = []

var _sayi := 0
var _kilitli := false


func _ready() -> void:
	collision_mask = N.P.KATMAN_ITILEBILIR
	if not yalniz_agirlik:
		collision_mask |= N.A.KATMAN_OYUNCU
	body_entered.connect(_girildi)
	body_exited.connect(_cikildi)


func basili_mi() -> bool:
	return _kilitli or _sayi > 0


func _girildi(b: Node2D) -> void:
	_sayi += 1
	if b.has_method("plaka_degisti"):
		b.plaka_degisti(1)
	if _sayi > 1 or _kilitli:
		return
	_kilitli = mod == Mod.KALICI
	_hedefleri_guncelle(true)
	basildi.emit()


func _cikildi(b: Node2D) -> void:
	if b.has_method("plaka_degisti"):
		b.plaka_degisti(-1)
	_sayi -= 1
	if not basili_mi() and is_inside_tree():
		_hedefleri_guncelle(false)
		birakildi.emit()


func _hedefleri_guncelle(bas: bool) -> void:
	queue_redraw()
	N.ses(self, "ui_tik")
	for yol in hedefler:
		var h := get_node_or_null(yol)
		if h == null:
			continue
		if not _kilitli and h.has_method("ac") and h.has_method("tutmayi_birak"):
			if bas:
				h.ac()
			else:
				h.tutmayi_birak()
		elif bas and h.has_method("kalici_ac"):
			h.kalici_ac()


func _draw() -> void:
	var y := 0 if basili_mi() else -4
	N.levha(self, Rect2(-24, y, 48, 9), N.ALTIN)
	draw_rect(Rect2(-18, y + 2, 36, 5), N.KOYU if yalniz_agirlik else N.TAS)
	if yalniz_agirlik:
		draw_rect(Rect2(-6, y - 1, 12, 10), N.M)
		draw_rect(Rect2(-5, y, 10, 8), N.ALTIN, false, 2)
	if basili_mi():
		draw_line(Vector2(-22, y), Vector2(22, y), N.KREM, 3)
