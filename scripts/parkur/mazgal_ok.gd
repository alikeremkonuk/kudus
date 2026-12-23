class_name MazgalOk
extends Node2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const MERMI = preload("res://scenes/mermi.tscn")

signal telgraf_basladi
signal atti

@export var yon := -1
@export var aralik := 2.4
@export var faz := 0.0
@export var telgraf_sure := 0.6
@export var ok_hiz := 520.0
@export var hasar := 12
@export var etkin_mesafe := 1000.0

var _t := 0.0
var _uyari := -1.0
var _beklemede := false
var _havuz: Array[Area2D] = []


func _ready() -> void:
	for i in ceili(3.2 / aralik) + 1:
		var ok := MERMI.instantiate()
		ok.set_script(HavuzOku)
		ok.collision_mask = 3
		add_child(ok)
		ok.durdur()
		_havuz.append(ok)


# Oyuncu doğup ilk girdisini verene kadar ok atılmaz ve uçan oklar kalkar. Devir işler: faz bozulmaz.
func beklet(acik: bool) -> void:
	_beklemede = acik
	if not acik:
		return
	_uyari = -1.0
	queue_redraw()
	for ok in _havuz:
		if ok.visible:
			ok.durdur()


func _physics_process(d: float) -> void:
	_t += d
	if _beklemede:
		return
	var t := fposmod(_t + faz + 0.000001, aralik)
	if _uyari >= 0:
		var yakin := N.yakin(self, etkin_mesafe)
		if t < d or not yakin:
			var at := yakin and _t - _uyari >= 0.399999
			_uyari = -1
			queue_redraw()
			if at:
				_at()
	elif aralik - t <= maxf(0.4, telgraf_sure) and N.yakin(self, etkin_mesafe):
		_uyari = _t
		telgraf_basladi.emit()
		N.ses(self, "parkur_yay")
		queue_redraw()


func _at() -> void:
	for ok in _havuz:
		if not ok.visible:
			ok.position = Vector2(yon * 18, 0)
			ok.kur(Vector2(yon, 0), hasar, "oyuncu", ok_hiz, "ok", 0.0)
			ok.baslat()
			N.ses(self, "cirit_at")
			atti.emit()
			return


func _draw() -> void:
	N.levha(self, Rect2(-16, -31, 32, 62), N.TAS.darkened(0.24))
	draw_rect(Rect2(-8, -22, 16, 44), N.KOYU)
	draw_rect(Rect2(-5, -19, 10, 38), N.M)
	for y in [-26, 26]:
		N.percin(self, Vector2(0, y))
	if _uyari >= 0:
		N.C.daire(self, Vector2.ZERO, 23, Color(1, 0.38, 0.1, 0.36))
		N.C.daire(self, Vector2.ZERO, 11, N.KOR)
		draw_line(Vector2(0, -15), Vector2(0, 15), N.KREM, 4)
		draw_line(Vector2(-18, 0), Vector2(18, 0), N.KREM, 3)


# Mermi sahnesi, sinyalleri ve ok çizimi korunur. Ömür sonunda yuvaya döner.
class HavuzOku extends "res://scripts/mermi.gd":
	func baslat() -> void:
		_omur = 3.2
		monitoring = true
		show()
		set_physics_process(true)


	func durdur() -> void:
		hide()
		set_physics_process(false)
		set_deferred("monitoring", false)


	func _physics_process(d: float) -> void:
		position += _hiz_vec * d
		_omur -= d
		if _omur <= 0 or not N.yakin(self):
			durdur()


	func _carpisma_isle(b: Node) -> void:
		if not visible:
			return
		if b.has_method("hasar_al") and b.is_in_group("oyuncu"):
			b.hasar_al(_hasar, global_position.x - signf(_hiz_vec.x) * 16, 1.0)
		N.ses(self, "cirit_saplan")
		durdur()
