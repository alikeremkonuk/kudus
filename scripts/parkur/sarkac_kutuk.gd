class_name SarkacKutuk
extends Node2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal uc_noktada
signal telgraf_basladi

@export var ip_boyu := 90.0
@export var genlik_derece := 55.0
@export var periyot := 2.2
@export var faz := 0.0
@export var hasar := 22

var _t := 0.0
var _son_uc := -1
var _ip := Node2D.new()
var _uc: Area2D
var _uyari := -1.0
var _yon := 1


func _ready() -> void:
	add_child(_ip)
	_ip.draw.connect(_ciz_ip)
	var c := CircleShape2D.new()
	c.radius = 22
	_uc = N.alan(_ip, c, Vector2(0, ip_boyu))
	_uc.draw.connect(N.kutuk.bind(_uc))
	_ip.rotation = _aci()
	_son_uc = floori((faz / periyot + 0.25) * 2)


func _aci() -> float:
	return -deg_to_rad(genlik_derece) * sin(TAU * (_t + faz) / periyot)


func kutuk_konumu() -> Vector2:
	return to_global(Vector2.DOWN.rotated(_aci()) * ip_boyu)


func _physics_process(d: float) -> void:
	_t += d
	# Faz saniyedir. Yarım periyot farkla iki sarkaç ters yönde salınır.
	var uc := floori(((_t + faz) / periyot + 0.25) * 2 + 0.000001)
	if uc != _son_uc:
		_son_uc = uc
		_uyari = _t
		uc_noktada.emit()
		telgraf_basladi.emit()
		N.ses(self, "parkur_gicirti")
	if not N.yakin(self):
		return
	_ip.rotation = _aci()
	_yon = 1 if uc % 2 == 0 else -1
	if _uyari < 0 or _t - _uyari < 0.399999:
		return
	if _uc.has_overlapping_bodies():
		for b in _uc.get_overlapping_bodies():
			if b.has_method("hasar_al"):
				b.hasar_al(hasar, b.global_position.x - _yon * 24, 1.5)
	if Engine.get_physics_frames() % 12 == 0:
		N.toz(self, _uc.global_position, 2)


func _draw() -> void:
	N.levha(self, Rect2(-24, -10, 48, 16), N.SEDIR)
	for i in [-16, 16]:
		N.percin(self, Vector2(i, -2))


func _ciz_ip() -> void:
	_ip.draw_line(Vector2.ZERO, Vector2(0, ip_boyu), N.M, 8)
	_ip.draw_line(Vector2.ZERO, Vector2(0, ip_boyu), N.TAS, 5)
	for y in range(0, int(ip_boyu - 18), 8):
		_ip.draw_line(Vector2(-3, y), Vector2(3, y + 4), N.SEDIR, 2)
	N.percin(_ip, Vector2.ZERO)
