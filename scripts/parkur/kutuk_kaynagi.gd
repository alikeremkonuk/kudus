class_name KutukKaynagi
extends Node2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const KUTUK = preload("res://scenes/parkur/yuvarlanan_kutuk.tscn")

signal telgraf_basladi
signal kutuk_birakti

@export var yon := -1
@export var periyot := 3.2
@export var faz := 0.0
@export var telgraf_sure := 1.0
@export var hiz := 240.0
@export var azami_kutuk := 3
@export var bitis_x: float = -INF

var _havuz: Array[CharacterBody2D] = []
var _t := 0.0
var _uyari := -1.0
var _bekleyen := Node2D.new()


func _ready() -> void:
	for i in azami_kutuk:
		var k := KUTUK.instantiate()
		k.etkin = false
		k.yon = yon
		k.hiz = hiz
		k.bitis_x = bitis_x
		_havuz.append(k)
		add_child(k)
	_bekleyen.draw.connect(N.kutuk.bind(_bekleyen))
	_bekleyen.position.y = -24
	add_child(_bekleyen)


func _physics_process(d: float) -> void:
	_t += d
	var t := fposmod(_t + faz + 0.000001, periyot)
	var kalan := periyot - t
	if _uyari >= 0:
		if not N.yakin(self):
			_uyari = -1
			return
		_bekleyen.position.x = 3 * sin(_t * 54)
		if t < d:
			_bekleyen.position.x = 0
			if _t - _uyari >= 0.399999:
				_birak()
			_uyari = -1
	elif kalan <= maxf(0.4, telgraf_sure) and N.yakin(self):
		_uyari = _t
		telgraf_basladi.emit()
		N.toz(self, global_position, 10)
		N.ses(self, "boss_darbe", -9)


func _birak() -> void:
	for k in _havuz:
		if not k.etkin:
			# Savunma platformunun yüzeyinde başlar, kenarından düşer.
			k.birak(global_position + Vector2(0, -22))
			kutuk_birakti.emit()
			return


func _draw() -> void:
	N.levha(self, Rect2(-39, -3, 78, 13), N.SEDIR)
	for x in [-30, 30]:
		N.levha(self, Rect2(x - 5, -41, 10, 49), N.BRONZ)
		N.percin(self, Vector2(x, -34))
		N.percin(self, Vector2(x, 1))
