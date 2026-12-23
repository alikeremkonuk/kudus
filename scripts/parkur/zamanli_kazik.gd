class_name ZamanliKazik
extends Area2D
# Başlangıç noktası ızgaranın sol üst köşesidir.

const N = preload("res://scripts/parkur/nesne_ortak.gd")
enum Mod { ZAMANLI, BASINCA, SABIT }
enum Durum { KAPALI, UYARI, ACIK, INIS }

signal telgraf_basladi
signal acildi
signal kapandi

@export var genislik := 96
@export var mod: Mod = Mod.ZAMANLI
@export var kapali_sure := 1.6
@export var telgraf_sure := 0.5
@export var acik_sure := 1.0
@export var inis_sure := 0.2
@export var faz := 0.0
@export var hasar := 20
@export var basinca_gecikme := 0.35

var _durum := Durum.KAPALI
var _t := 0.0
var _uyari := 0.0
var _ikinci_tik := false
var _uclar := Node2D.new()
var _vurulan_dusmanlar: Array[Node] = []   # bu açılışta yaralananlar


func _ready() -> void:
	$CarpismaSekli.shape.size = Vector2(genislik, 38)
	$CarpismaSekli.position.x = genislik * 0.5
	_uclar.draw.connect(_ciz_uclar)
	add_child(_uclar)
	_uclar.visible = mod == Mod.SABIT
	if mod == Mod.SABIT:
		_durum = Durum.ACIK
		body_entered.connect(_cukur)
		set_physics_process(false)
	elif mod == Mod.BASINCA:
		var s := RectangleShape2D.new()
		s.size = Vector2(genislik, 5)
		N.alan(self, s, Vector2(genislik * 0.5, -2)).body_entered.connect(_basildi)
		set_physics_process(false)


func _cukur(b: Node2D) -> void:
	if b.has_method("cukur_dusus"):
		b.cukur_dusus(hasar)


func _basildi(_b: Node2D) -> void:
	if _durum == Durum.KAPALI:
		_t = 0
		_uyar()
		set_physics_process(true)


func _uyar() -> void:
	_durum = Durum.UYARI
	_uyari = _t
	_ikinci_tik = false
	telgraf_basladi.emit()
	N.ses(self, "ui_tik")
	N.toz(self, global_position + Vector2(genislik * 0.5, 0))


func tehlikeli_mi() -> bool:
	return _durum == Durum.ACIK


func _physics_process(d: float) -> void:
	_t += d
	var bekle := maxf(0.4, basinca_gecikme if mod == Mod.BASINCA else telgraf_sure)
	var periyot := kapali_sure + bekle + acik_sure + inis_sure
	var t := fposmod(_t + faz + 0.000001, periyot) - kapali_sure if mod == Mod.ZAMANLI else _t
	if t < 0 or t + 0.000001 >= bekle + acik_sure + inis_sure:
		if _durum != Durum.KAPALI:
			_durum = Durum.KAPALI
			kapandi.emit()
			if mod == Mod.BASINCA:
				set_physics_process(false)
	elif t + 0.000001 < bekle:
		if _durum != Durum.UYARI:
			_uyar()
		if not _ikinci_tik and _t - _uyari >= 0.2:
			_ikinci_tik = true
			N.ses(self, "ui_tik")
	elif t + 0.000001 < bekle + acik_sure:
		# Geç fazda yüklenen sahnede uyarısız ilk vuruş olmasın.
		if _durum == Durum.UYARI and _t - _uyari >= 0.399999:
			_durum = Durum.ACIK
			_vurulan_dusmanlar.clear()
			acildi.emit()
			N.ses(self, "kilic_1")
	elif _durum == Durum.ACIK:
		_durum = Durum.INIS
	if not N.yakin(self) and mod != Mod.BASINCA:
		return
	_uclar.visible = _durum != Durum.KAPALI
	match _durum:
		Durum.UYARI:
			_uclar.position.x = 2 * sin(_t * 60)
			_uclar.scale.y = 6.0 / 38
		Durum.ACIK:
			_uclar.position.x = 0
			_uclar.scale.y = 1
			if has_overlapping_bodies():
				for b in get_overlapping_bodies():
					if b.has_method("savrulmakta_mi"):
						# Düşman yalnız savrulurken ve açılış başına bir kez yaralanır (V0.4).
						if b.savrulmakta_mi() and not _vurulan_dusmanlar.has(b):
							_vurulan_dusmanlar.append(b)
							b.ortam_hasari(40, "kazik")
					elif not b.is_in_group("dusman") and b.has_method("hasar_al"):
						b.hasar_al(hasar, global_position.x + genislik * 0.5, 1.0)
		Durum.INIS:
			_uclar.scale.y = maxf(0.01, 1 - (t - bekle - acik_sure) / inis_sure)


func _draw() -> void:
	N.levha(self, Rect2(0, -2, genislik, 11), N.SEDIR)
	for x in range(8, genislik, 16):
		draw_rect(Rect2(x - 5, -2, 10, 6), N.M)
		N.percin(self, Vector2(x - 7, 5))


func _ciz_uclar() -> void:
	for x in range(8, genislik, 16):
		var p := PackedVector2Array([Vector2(x - 6, 0), Vector2(x, -38), Vector2(x + 6, 0)])
		N.C.dolgu(_uclar, p, N.BRONZ)
		N.C.dolgu(_uclar, PackedVector2Array([p[0], p[1], Vector2(x, 0)]), N.KREM)
		N.C.kontur(_uclar, p, N.M, 2)
