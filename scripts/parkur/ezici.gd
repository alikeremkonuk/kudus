class_name Ezici
extends Node2D
# Ezici (öldüren). Konum = (sol x, zemin_y). Boşta alt kenar `bosta_alt`, düşünce zemin.
# Yalnız DÜŞERKEN öldürür; yerdeyken ve kalkarken katı duvardır. Devir 3,54 sn (§3.2).

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const O = preload("res://scripts/parkur/olumcul_ortak.gd")

signal dustu

const YUKARI := 1.5
const UYARI := 0.5
const DUSUS := 0.14
const YERDE := 0.5
const KALKIS := 0.9
const PERIYOT := YUKARI + UYARI + DUSUS + YERDE + KALKIS
const OLUM_YUKSEKLIK := 24.0
const KAFA := 60.0

enum Durum { BOSTA, UYARI, DUSUS, YERDE, KALKIS }

@export var genislik: int = 96
@export var bosta_alt: float = 0.0   # boşta alt kenarın dünya y'si
@export var faz: float = 0.0
@export var demo: bool = false       # true: ölümcül alan kapalı

var _durum: int = Durum.BOSTA
var _t := 0.0
var _bekle := true            # sıfırlamadan sonra ilk tam uyarıya kadar boşta kalır
var _bos := 0.0               # boşta alt kenar (yerel, <= 0)
var _tavan := 0.0             # tavanın alt yüzü (yerel)
var _alt := 0.0               # kafanın alt kenarı (yerel)
var _boy := 0.0
var _tavan_bulundu := false
var _adaylar: Array[Node] = []
var _govde := AnimatableBody2D.new()
var _alan := Area2D.new()
var _kafa: Node2D
var _saft: Node2D
var _golge: Node2D
var _serit: Node2D
var _gong: AudioStreamPlayer
var _vurus: AudioStreamPlayer


func _ready() -> void:
	z_index = -1   # sütun tavanın içinde gizlensin
	_bos = minf(bosta_alt - global_position.y, 0.0)
	_tavan = _bos - 40.0
	_alt = _bos
	_golge = O.cizim(self, _ciz_golge, 1)
	_golge.modulate.a = 0.0
	_saft = O.cizim(self, _ciz_saft)
	_govde.collision_layer = N.A.KATMAN_DUNYA
	_govde.collision_mask = 0
	_govde.sync_to_physics = false
	_govde.name = "Govde"
	var cs := CollisionShape2D.new()
	cs.name = "CarpismaSekli"
	cs.shape = RectangleShape2D.new()
	_govde.add_child(cs)
	# Konum ve şekil ağaca girmeden önce verilir: kinematik gövdenin ilk dönüşümü
	# doğrudan uygulanır. Sonradan taşınırsa bir kare zeminde durur ve altındakini iter.
	_boyutla()
	_govde.position.y = _alt
	add_child(_govde)
	_kafa = O.cizim(_govde, _ciz_kafa)
	_alan.name = "OlumAlani"
	_alan.collision_layer = 0
	_alan.collision_mask = N.A.KATMAN_OYUNCU | N.A.KATMAN_DUSMAN
	_alan.monitoring = false
	var as_ := CollisionShape2D.new()
	var kutu := RectangleShape2D.new()
	kutu.size = Vector2(genislik - 2.0 * O.PAY, OLUM_YUKSEKLIK)
	as_.shape = kutu
	as_.position = Vector2(genislik * 0.5, -OLUM_YUKSEKLIK * 0.5)
	_alan.add_child(as_)
	_govde.add_child(_alan)
	_serit = O.cizim(self, _ciz_serit, 1)
	_gong = O.calici(self, "boss_darbe", 0.7)
	_vurus = O.calici(self, "inis", 0.55, 0.0)
	_yerlestir()


# Tavanı bir kez bulur (geometri ilk fizik karesinde hazırdır); sütun oraya kadar uzar.
func _tavan_ara() -> void:
	_tavan_bulundu = true
	var bas := global_position + Vector2(genislik * 0.5, _bos - 2.0)
	var isin := PhysicsRayQueryParameters2D.create(bas, bas + Vector2(0, -700), N.A.KATMAN_DUNYA, [_govde.get_rid()])
	var sonuc := get_world_2d().direct_space_state.intersect_ray(isin)
	if not sonuc.is_empty():
		_tavan = (sonuc["position"] as Vector2).y - global_position.y
		_boyutla()
		_yerlestir()


func _boyutla() -> void:
	# Yere indiğinde de üst ucu tavanda kalır: üstüne çıkılamaz.
	# Demo kafesine girilemez; ince kafes tavanından taşan görünmez gövde üstte yürüyeni durdurmasın.
	_boy = KAFA if demo else maxf(-_tavan + 16.0, KAFA)
	var cs := _govde.get_node(^"CarpismaSekli") as CollisionShape2D
	(cs.shape as RectangleShape2D).size = Vector2(genislik, _boy)
	cs.position = Vector2(genislik * 0.5, -_boy * 0.5)


func _yerlestir() -> void:
	_govde.position.y = _alt
	var boy := maxf(_alt - KAFA - _tavan, 0.0)
	_saft.position.y = _tavan
	_saft.scale.y = boy / 100.0
	_saft.visible = boy > 1.0


func sifirla() -> void:
	_t = 0.0
	_bekle = true
	_durum = Durum.BOSTA
	_alt = _bos
	_adaylar.clear()
	_alan.monitoring = false
	_kafa.position = Vector2.ZERO
	_golge.modulate.a = 0.0
	_yerlestir()
	_govde.reset_physics_interpolation()
	_saft.reset_physics_interpolation()


func tehlikeli_mi() -> bool:
	return _durum == Durum.DUSUS and not demo


func _physics_process(d: float) -> void:
	if not _tavan_bulundu:
		_tavan_ara()
	_t += d
	var t := fposmod(_t + faz + 0.000001, PERIYOT)
	var yeni := Durum.BOSTA
	if t >= YUKARI + UYARI + DUSUS + YERDE:
		yeni = Durum.KALKIS
	elif t >= YUKARI + UYARI + DUSUS:
		yeni = Durum.YERDE
	elif t >= YUKARI + UYARI:
		yeni = Durum.DUSUS
	elif t >= YUKARI:
		yeni = Durum.UYARI
	if _bekle:
		if yeni == Durum.BOSTA:
			_bekle = false
		else:
			yeni = Durum.BOSTA
	var eski := _durum
	_durum = yeni
	var onceki_alt := _alt
	match _durum:
		Durum.BOSTA, Durum.UYARI:
			_alt = _bos
		Durum.DUSUS:
			var u := clampf((t - YUKARI - UYARI) / DUSUS, 0.0, 1.0)
			_alt = lerpf(_bos, 0.0, u * u)
		Durum.YERDE:
			_alt = 0.0
		Durum.KALKIS:
			var u := clampf((t - (PERIYOT - KALKIS)) / KALKIS, 0.0, 1.0)
			_alt = lerpf(0.0, _bos, smoothstep(0.0, 1.0, u))
	var yakin := N.yakin(self)
	visible = yakin
	if eski != _durum:
		_gecis(eski, yakin)
	if _alt != onceki_alt:
		_yerlestir()
	# İniş karesi de ölümcüldür: kafa son adımını bu karede atar.
	if not demo and (_durum == Durum.DUSUS or (eski == Durum.DUSUS and _durum == Durum.YERDE)):
		_ez(onceki_alt)
	if not yakin:
		return
	O.nabiz(_serit, _t)
	match _durum:
		Durum.UYARI:
			var u := (t - YUKARI) / UYARI
			_kafa.position.x = 2.5 * sin(_t * 70.0)
			_golge.modulate.a = 0.15 + 0.4 * u
		Durum.DUSUS, Durum.YERDE:
			_kafa.position.x = 0.0
			_golge.modulate.a = 0.55
		Durum.KALKIS:
			_golge.modulate.a = maxf(0.0, _golge.modulate.a - d * 1.5)


func _gecis(eski: int, yakin: bool) -> void:
	_alan.monitoring = tehlikeli_mi()
	match _durum:
		Durum.UYARI:
			if yakin:
				O.cal(_gong)
				N.toz(self, global_position + Vector2(8, _tavan + 4), 3)
				N.toz(self, global_position + Vector2(genislik - 8, _tavan + 4), 3)
		Durum.DUSUS:
			# Aday listesi devirde bir kez alınır (kare başına ayırma yok).
			_adaylar = get_tree().get_nodes_in_group(&"dusman")
		Durum.YERDE:
			if eski == Durum.DUSUS:
				dustu.emit()
				if yakin:
					O.cal(_vurus)
					N.toz(self, global_position + Vector2(4, 0), 6)
					N.toz(self, global_position + Vector2(genislik - 4, 0), 6)


# Kafanın alt 24 px'inin bu karede süpürdüğü alan; yanlardan 6 px dar.
func _ez(onceki_alt: float) -> void:
	var ust := global_position.y + minf(onceki_alt, _alt) - OLUM_YUKSEKLIK
	var alan := Rect2(global_position.x + O.PAY, ust, genislik - 2.0 * O.PAY, global_position.y + _alt - ust)
	var o := O.oyuncu(self)
	if o != null and alan.intersects(O.govde(o)):
		if O.oldur(o, "ezici"):
			O.cal(_vurus)
	for n in _adaylar:
		if is_instance_valid(n) and n.has_method("ortamda_yenil") and alan.intersects(O.govde(n as Node2D)):
			n.ortamda_yenil("ezici")


# Ağır taş baskı: tunç kuşaklar, alt yüzde kızıl-siyah zikzak. Sivri uç yoktur.
func _ciz_kafa(c: Node2D) -> void:
	var w := float(genislik)
	var r := Rect2(0, -KAFA, w, KAFA)
	N.levha(c, r, Color("6d5a4a"))
	c.draw_line(Vector2(w * 0.5, -KAFA + 10), Vector2(w * 0.5, -22), N.M, 1.5)
	c.draw_line(Vector2(3, -34), Vector2(w - 3, -34), Color(0.11, 0.08, 0.07, 0.6), 1.5)
	N.levha(c, Rect2(0, -KAFA, w, 10), N.BRONZ)
	var x := 9.0
	while x < w - 4.0:
		N.percin(c, Vector2(x, -KAFA + 5))
		x += 20.0
	O.serit(c, 2.0, w - 2.0, -16.0, 13.0)
	c.draw_rect(r, N.M, false, 3.0)


func _ciz_saft(c: Node2D) -> void:
	var w := float(genislik)
	for x in [w * 0.22, w * 0.78]:
		c.draw_rect(Rect2(x - 8, 0, 16, 100), N.M)
		c.draw_rect(Rect2(x - 6, 0, 12, 100), N.SEDIR)
		c.draw_rect(Rect2(x - 4, 0, 3, 100), N.BRONZ)


func _ciz_golge(c: Node2D) -> void:
	c.draw_rect(Rect2(2, -5, genislik - 4, 5), Color(0.06, 0.02, 0.02, 1.0))


func _ciz_serit(c: Node2D) -> void:
	O.serit(c, -O.TASMA, genislik + O.TASMA, 0.0)
