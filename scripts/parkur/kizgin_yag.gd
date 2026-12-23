class_name KizginYag
extends Area2D
# Kızgın yağ (öldüren). Konum = (sol x, zemin_y); oluk `ust_y`de. Devir 3,6 sn (§3.2).
# Yalnız AKIŞ sırasında ve yağın görünen sütununda öldürür; buhar zararsızdır.

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const O = preload("res://scripts/parkur/olumcul_ortak.gd")

signal akti

const KAPALI := 1.7
const UYARI := 0.7
const AKIS := 0.9
const BUHAR := 0.3
const PERIYOT := KAPALI + UYARI + AKIS + BUHAR
const DOKULME := 0.12   # akışın ucunun zemine inme süresi

const YAG_KOYU := Color("4a2410")
const YAG := Color("8a5212")
const YAG_ACIK := Color("d9a429")

enum Durum { KAPALI, UYARI, AKIS, BUHAR }

@export var genislik: int = 64
@export var ust_y: float = 0.0
@export var faz: float = 0.0
@export var demo: bool = false

var _durum: int = Durum.KAPALI
var _t := 0.0
var _bekle := true
var _ust := -280.0     # oluğun yerel y'si
var _uc := -280.0      # akışın ucu (yerel y)
var _kazan: Node2D
var _sutun: Node2D
var _akinti: Node2D
var _sicrama: Node2D
var _serit: Node2D
var _damlalar: Array[Node2D] = []
var _buharlar: Array[Node2D] = []
var _gong: AudioStreamPlayer
var _dokus: AudioStreamPlayer
var _vurus: AudioStreamPlayer


func _ready() -> void:
	_ust = minf(ust_y - global_position.y, -40.0)
	_uc = _ust
	var kutu := RectangleShape2D.new()
	kutu.size = Vector2(genislik - 2.0 * O.PAY, -_ust - O.PAY)
	$CarpismaSekli.shape = kutu
	$CarpismaSekli.position = Vector2(genislik * 0.5, (_ust + O.PAY) * 0.5)
	_sutun = O.cizim(self, _ciz_sutun)
	_sutun.position.y = _ust
	_akinti = O.cizim(self, _ciz_akinti)
	_sutun.visible = false
	_akinti.visible = false
	_kazan = O.cizim(self, _ciz_kazan)
	_kazan.position = Vector2(genislik * 0.5, _ust - 14.0)
	for i in 3:
		var damla := O.cizim(self, _ciz_damla)
		damla.visible = false
		_damlalar.append(damla)
		var buhar := O.cizim(self, _ciz_buhar)
		buhar.visible = false
		_buharlar.append(buhar)
	_sicrama = O.cizim(self, _ciz_sicrama)
	_sicrama.visible = false
	_serit = O.cizim(self, _ciz_serit)
	_gong = O.calici(self, "boss_darbe", 0.7)
	_dokus = O.calici(self, "dash", 0.55, -2.0)
	_vurus = O.calici(self, "inis", 0.55, 0.0)


func sifirla() -> void:
	_t = 0.0
	_bekle = true
	_durum = Durum.KAPALI
	_uc = _ust
	_gorunum_kapat()


func tehlikeli_mi() -> bool:
	return _durum == Durum.AKIS and not demo


func _physics_process(d: float) -> void:
	_t += d
	var t := fposmod(_t + faz + 0.000001, PERIYOT)
	var yeni := Durum.KAPALI
	if t >= KAPALI + UYARI + AKIS:
		yeni = Durum.BUHAR
	elif t >= KAPALI + UYARI:
		yeni = Durum.AKIS
	elif t >= KAPALI:
		yeni = Durum.UYARI
	if _bekle:
		if yeni == Durum.KAPALI:
			_bekle = false
		else:
			yeni = Durum.KAPALI
	var eski := _durum
	_durum = yeni
	var yakin := N.yakin(self)
	visible = yakin
	if eski != _durum:
		_gecis(yakin)
	if _durum == Durum.AKIS:
		var ta := t - KAPALI - UYARI
		_uc = lerpf(_ust, 0.0, clampf(ta / DOKULME, 0.0, 1.0))
		if not demo:
			_yak()
	if not yakin:
		return
	O.nabiz(_serit, _t)
	match _durum:
		Durum.UYARI:
			var u := (t - KAPALI) / UYARI
			_kazan.position.x = genislik * 0.5 + sin(_t * 55.0) * 2.0 * u
			_kazan.rotation = 0.32 * u
			for i in 3:
				var f := fposmod(u * 2.2 + i / 3.0, 1.0)
				_damlalar[i].visible = true
				_damlalar[i].position = Vector2(genislik * (0.3 + 0.2 * i), lerpf(_ust, -4.0, f * f))
		Durum.AKIS:
			_sutun.scale.y = maxf(0.001, (_uc - _ust) / 100.0)
			_akinti.position.y = fposmod(_t * 420.0, 40.0)
			_akinti.visible = _uc >= -1.0   # parlak lekeler akış yere inmeden görünmez
			_sicrama.visible = _uc >= -1.0
			_sicrama.scale = Vector2(1.0 + 0.08 * sin(_t * 31.0), 1.0 + 0.25 * sin(_t * 23.0))
		Durum.BUHAR:
			var u := (t - PERIYOT + BUHAR) / BUHAR
			for i in 3:
				_buharlar[i].position = Vector2(genislik * (0.2 + 0.3 * i), -10.0 - u * (30.0 + 12.0 * i))
				_buharlar[i].scale = Vector2.ONE * (0.7 + u * 0.8)
				_buharlar[i].modulate.a = 0.75 * (1.0 - u)


func _gorunum_kapat() -> void:
	_sutun.visible = false
	_akinti.visible = false
	_sicrama.visible = false
	_kazan.rotation = 0.0
	_kazan.position.x = genislik * 0.5
	for i in 3:
		_damlalar[i].visible = false
		_buharlar[i].visible = false


func _gecis(yakin: bool) -> void:
	match _durum:
		Durum.UYARI:
			if yakin:
				O.cal(_gong)
		Durum.AKIS:
			_gorunum_kapat()
			_uc = _ust
			_sutun.scale.y = 0.001
			_sutun.visible = true
			_kazan.rotation = 0.95
			if yakin:
				O.cal(_dokus)
			akti.emit()
		Durum.BUHAR:
			_gorunum_kapat()
			for b in _buharlar:
				b.visible = true
		Durum.KAPALI:
			_gorunum_kapat()


func _yak() -> void:
	# Sütun: oluktan akışın ucuna kadar, her yandan 6 px dar.
	var o := O.oyuncu(self)
	if o != null:
		var alan := Rect2(global_position.x + O.PAY, global_position.y + _ust + O.PAY,
			genislik - 2.0 * O.PAY, maxf(0.0, _uc - _ust - O.PAY))
		if alan.intersects(O.govde(o)) and O.oldur(o, "yag"):
			O.cal(_vurus)
	if _uc >= -1.0 and has_overlapping_bodies():
		for b in get_overlapping_bodies():
			if b.has_method("ortamda_yenil"):
				b.ortamda_yenil("yag")


# 100 birimlik sütun; uzunluk dikey ölçekle verilir. Kızıl-siyah kenar "öldürür" der.
func _ciz_sutun(c: Node2D) -> void:
	var w := float(genislik)
	c.draw_rect(Rect2(0, 0, w, 100), O.MUREKKEP)
	c.draw_rect(Rect2(3, 0, w - 6, 100), O.KIZIL)
	c.draw_rect(Rect2(8, 0, w - 16, 100), YAG_KOYU)
	c.draw_rect(Rect2(w * 0.25, 0, w * 0.5, 100), YAG)
	c.draw_rect(Rect2(w * 0.36, 0, w * 0.1, 100), YAG_ACIK)
	c.draw_rect(Rect2(w * 0.64, 0, w * 0.05, 100), YAG_ACIK)


# Sütun içinde aşağı akan parlak lekeler (yalnız konum kaydırılır).
func _ciz_akinti(c: Node2D) -> void:
	var w := float(genislik)
	var y := _ust
	while y < -44.0:
		c.draw_rect(Rect2(w * 0.3, y, 5, 16), YAG_ACIK)
		c.draw_rect(Rect2(w * 0.55, y + 20, 5, 12), Color("f4cf6a"))
		y += 40.0


func _ciz_kazan(c: Node2D) -> void:
	var yari := genislik * 0.5 + 6.0
	var govde := PackedVector2Array([Vector2(-yari, -22), Vector2(yari, -22), Vector2(yari - 10, 12), Vector2(-yari + 10, 12)])
	N.C.dolgu(c, govde, Color("5a3a26"))
	N.C.kontur(c, govde, N.M, 3.0)
	N.levha(c, Rect2(-yari - 3, -28, yari * 2 + 6, 8), N.BRONZ)
	c.draw_rect(Rect2(-yari + 3, -26, yari * 2 - 6, 3), YAG)
	for x in [-yari + 8, 0.0, yari - 8]:
		N.percin(c, Vector2(x, -8))
	# askı zincirleri
	for x in [-yari, yari]:
		c.draw_line(Vector2(x, -26), Vector2(x * 0.55, -54), N.M, 4.0)
		c.draw_line(Vector2(x, -26), Vector2(x * 0.55, -54), N.BRONZ, 1.6)


func _ciz_damla(c: Node2D) -> void:
	c.draw_line(Vector2(0, -8), Vector2(0, 0), YAG, 3.0)
	N.C.daire(c, Vector2(0, 1), 3.5, O.MUREKKEP)
	N.C.daire(c, Vector2(0, 1), 2.2, YAG_ACIK)


func _ciz_buhar(c: Node2D) -> void:
	for p in [Vector2(0, 0), Vector2(8, -5), Vector2(-7, -4)]:
		N.C.daire(c, p, 8.0, Color(0.93, 0.90, 0.84, 0.65))


func _ciz_sicrama(c: Node2D) -> void:
	c.position = Vector2(genislik * 0.5, 0)
	var yari := genislik * 0.5 + 10.0
	var pts := PackedVector2Array([Vector2(-yari, 0), Vector2(-yari + 6, -14), Vector2(-yari * 0.45, -5),
		Vector2(-8, -18), Vector2(10, -6), Vector2(yari * 0.6, -15), Vector2(yari, 0)])
	N.C.dolgu(c, pts, YAG)
	N.C.kontur(c, pts, O.KIZIL, 2.5)


func _ciz_serit(c: Node2D) -> void:
	O.serit(c, -O.TASMA, genislik + O.TASMA, 0.0)
