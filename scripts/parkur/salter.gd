class_name Salter
extends Area2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal cekildi(anahtar: String)

@export var hedefler: Array[NodePath] = []
@export var kayit_anahtari := ""
@export var tek_sefer := true

var _cekili := false


func _ready() -> void:
	set_physics_process(false)
	body_entered.connect(_yaklasti)
	body_exited.connect(_uzaklasti)


func _yaklasti(_b: Node2D) -> void:
	if not (tek_sefer and _cekili):
		set_physics_process(true)
		queue_redraw()


func _uzaklasti(_b: Node2D) -> void:
	set_physics_process(false)
	queue_redraw()


func _physics_process(_d: float) -> void:
	if Input.is_action_just_pressed("etkilesim"):
		cek()


func cekili_mi() -> bool:
	return _cekili


func cek() -> void:
	if tek_sefer and _cekili:
		return
	_cekili = true
	if tek_sefer:
		set_physics_process(false)
	for yol in hedefler:
		var h := get_node_or_null(yol)
		if h != null and h.has_method("kalici_ac"):
			h.kalici_ac()
	N.ses(self, "kalkan_blok")
	get_node("/root/EfektYoneticisi").kamera_sars(3, 0.12)
	queue_redraw()
	cekildi.emit(kayit_anahtari)


func _draw() -> void:
	N.levha(self, Rect2(-15, -54, 30, 38), N.SEDIR)
	var p := Vector2(0, -34)
	var uc := p + Vector2(19 if _cekili else -19, -25)
	N.C.daire(self, p, 11, N.M)
	N.C.daire(self, p, 9, N.BRONZ)
	draw_line(p, uc, N.M, 9)
	draw_line(p, uc, N.ALTIN, 5)
	N.percin(self, p)
	N.C.daire(self, uc, 7, N.M)
	N.C.daire(self, uc, 5, N.KOR if not _cekili else N.ALTIN)
	if is_physics_processing():
		draw_rect(Rect2(-56, -109, 112, 26), N.M)
		draw_string(ThemeDB.fallback_font, Vector2(-56, -90), "F: Kolu çek", HORIZONTAL_ALIGNMENT_CENTER, 112, 16, N.KREM)
