extends Node2D
# Kudüs — Babil Demo V0.4: bölümün durağan görünümü (arka plan, bloklar, dekor).
# Her blok kendi _draw() çağrısında bir kez çizilir; ekran dışındakini Godot eler.
# Her karede yalnız kameraya yakın sancak ve alevler ile parçacık kökü güncellenir.

const A = preload("res://scripts/ayarlar.gd")
const V = preload("res://scripts/babil_v04_veri.gd")

const BG_GOKYUZU = preload("res://assets/gorsel/bg_gokyuzu.png")
const BG_SURLAR = preload("res://assets/gorsel/bg_surlar.png")
const DOKU_TAS = preload("res://assets/gorsel/doku_tas.png")
const DOKU_TOPRAK = preload("res://assets/gorsel/doku_toprak.png")
const DOKU_AHSAP = preload("res://assets/gorsel/doku_ahsap.png")
const ATES_SHADER = preload("res://assets/shader/ates_parilti.gdshader")

const CANLI_MESAFE := 900.0

var _sancaklar: Array[Dictionary] = []
var _mesale_alevleri: Array[Dictionary] = []
var _atmosfer_toz: Node2D = null
var _anim_zaman := 0.0
var _gok_katlari: Array[CanvasItem] = []   # gökyüzü ve uzak surlar: bölge tonuyla boyanır
var _ton := Color.WHITE
var _taban_tonlar: Array[Color] = []
var _bolge_sinir_i := 0


func kur() -> void:
	_arka_plan_kur()
	for d in V.ARKA_DUVARLAR:
		var n := ArkaDuvar.new()
		n.veri = d
		n.z_index = -6
		n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(n)
	_meydan_surlari_kur()
	for i in V.GEOMETRI.size():
		_blok_gorseli(i)
	for d in V.DEKORLAR:
		_dekor(d)
	for ip in V.IPUCLARI:
		if ip.has("tus"):
			_tas_kitabe_ipucu(ip["x"], ip["y"], ip["tus"], ip["eylem"])
	_atmosfer_parcaciklari_kur()


# merkez: kameranın baktığı dünya noktası.
func guncelle(delta: float, merkez: Vector2, yeralti: bool) -> void:
	_anim_zaman += delta
	if _atmosfer_toz != null:
		_atmosfer_toz.position = merkez - Vector2(0.0, 360.0)
		_atmosfer_toz.visible = not yeralti
	_ton_guncelle(delta, merkez.x)
	for s in _sancaklar:
		if absf(float(s["x"]) - merkez.x) > CANLI_MESAFE:
			continue
		var node := s["node"] as Polygon2D
		var faz := float(s["faz"])
		node.skew = sin(_anim_zaman * 3.1 + faz) * 0.11
		node.scale.x = 0.95 + 0.07 * sin(_anim_zaman * 4.4 + faz)
	for m in _mesale_alevleri:
		if absf(float(m["x"]) - merkez.x) > CANLI_MESAFE:
			continue
		var node := m["node"] as Node2D
		var faz := float(m["faz"])
		node.scale = Vector2(
			0.96 + 0.08 * sin(_anim_zaman * 9.5 + faz),
			0.94 + 0.14 * sin(_anim_zaman * 12.2 + faz * 1.3)
		)
		node.skew = sin(_anim_zaman * 7.8 + faz) * 0.08


# Gökyüzü ve uzak surlar bölgenin renk tonuna yumuşakça geçer (yalnız modulate; çizim yenilenmez).
func _ton_guncelle(delta: float, x: float) -> void:
	while _bolge_sinir_i < V.BOLGELER.size() - 1 and x >= V.BOLGELER[_bolge_sinir_i + 1]["x0"]:
		_bolge_sinir_i += 1
	while _bolge_sinir_i > 0 and x < V.BOLGELER[_bolge_sinir_i]["x0"]:
		_bolge_sinir_i -= 1
	var hedef: Color = V.BOLGELER[_bolge_sinir_i]["ton"]
	if _ton.is_equal_approx(hedef):
		return
	_ton = _ton.lerp(hedef, 1.0 - exp(-1.6 * delta))
	if absf(_ton.r - hedef.r) + absf(_ton.g - hedef.g) + absf(_ton.b - hedef.b) < 0.004:
		_ton = hedef
	for i in _gok_katlari.size():
		_gok_katlari[i].modulate = _taban_tonlar[i] * _ton


func _dekor(d: Array) -> void:
	match d[0]:
		"cadir": _babil_cadiri(d[1], d[2], d[3], d[4], d[5], d[6])
		"silahlik": _silahlik_dekor(d[1], d[2])
		"sancak": _sancak_ekle(d[1], d[2])
		"mesale": _dekor_mesale(d[1], d[2])
		"kandil": _kandil(d[1], d[2])
		"zeytin": _zeytin_agaci_dekor(d[1], d[2])
		"zeytin_yanik": _yanik_zeytin(d[1], d[2])
		"kemer": _mimari_kemer(d[1], d[2], d[3], d[4])
		"yer": _yer_detayi(d[1], d[2])
		"dikme": _dikme(d[1], d[2], d[3], true)
		"iskele": _dikme(d[1], d[2], d[3], false)
		"makara": _makara(d[1], d[2], d[3] if d.size() > 3 else 1)
		"teras": _teras_duvari(d[1], d[2], d[3])
		"insaat_kulesi": _insaat_kulesi(d[1], d[2], d[3], d[4])
		"vinc": _vinc(d[1], d[2], d[3], d[4], d[5], d[6], d.size() > 7)
		"sutun": _sutun(d[1], d[2], d[3], d[4])
		"kafes": _kafes(d[1], d[2], d[3], d[4])
		"tas_yigini": _tas_yigini(d[1], d[2])
		"yanik_kule": _yanik_kule(d[1], d[2], d[3], d[4])
		"yanik_iskele": _yanik_iskele(d[1], d[2], d[3], d[4])
		_: push_error("Bilinmeyen dekor: %s" % d[0])


# ---------------------------------------------------------------------------
# BLOKLAR
# ---------------------------------------------------------------------------

func _blok_gorseli(i: int) -> void:
	var g: Dictionary = V.GEOMETRI[i]
	if g["tur"] == "ahsap":
		if g.has("destek"):
			var d := AhsapDestek.new()
			d.veri = g
			d.z_index = -3
			add_child(d)
		var p := AhsapTabla.new()
		p.veri = g
		p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(p)
		return
	var b := Blok.new()
	b.veri = g
	b.sira = i
	b.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(b)


# İç sınıfların ortak çizim yardımcıları.
class Ortak:
	# Bir kenar parçasından komşu blokların kapattığı aralıkları çıkarır.
	static func acik_parcalar(bas: float, son: float, kapali: Array[Vector2]) -> Array[Vector2]:
		var kalan: Array[Vector2] = [Vector2(bas, son)]
		for k in kapali:
			var yeni: Array[Vector2] = []
			for p in kalan:
				if k.y <= p.x or k.x >= p.y:
					yeni.append(p)
					continue
				if k.x > p.x:
					yeni.append(Vector2(p.x, k.x))
				if k.y < p.y:
					yeni.append(Vector2(k.y, p.y))
			kalan = yeni
		return kalan

	static func dokulu(c: CanvasItem, r: Rect2, doku: Texture2D, olcek: float, ust: Color, alt: Color) -> void:
		var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var uv := PackedVector2Array()
		for v in p:
			uv.append(v * olcek / 256.0)
		c.draw_polygon(p, PackedColorArray([ust, ust, alt, alt]), uv, doku)


class Blok extends Node2D:
	var veri: Dictionary
	var sira := 0

	func _kapali(kenar: String, r: Rect2) -> Array[Vector2]:
		var l: Array[Vector2] = []
		for j in V.GEOMETRI.size():
			var g: Dictionary = V.GEOMETRI[j]
			if j == sira or g["tur"] == "ahsap":
				continue
			var n := Rect2(g["x"], g["y"], g["w"], g["h"])
			match kenar:
				"ust":
					if n.position.y < r.position.y and n.end.y >= r.position.y:
						l.append(Vector2(n.position.x, n.end.x))
				"alt":
					if n.position.y <= r.end.y and n.end.y > r.end.y:
						l.append(Vector2(n.position.x, n.end.x))
				"sol":
					if n.position.x < r.position.x and n.end.x >= r.position.x:
						l.append(Vector2(n.position.y, n.end.y))
				"sag":
					if n.position.x <= r.end.x and n.end.x > r.end.x:
						l.append(Vector2(n.position.y, n.end.y))
		return l

	func _ton(ust: Color, derinlik: float) -> Color:
		var c := ust.lerp(Color(0.24, 0.18, 0.16), clampf(derinlik / 380.0, 0.0, 0.62))
		return c.darkened(0.3 * clampf((derinlik - 236.0) / 500.0, 0.0, 1.0))

	func _draw() -> void:
		var r := Rect2(veri["x"], veri["y"], veri["w"], veri["h"])
		var zemin: bool = veri["tur"] == "zemin"
		var kaya: bool = veri.get("ton", "") == "kaya"
		var ust := Color(0.92, 0.84, 0.76) if zemin else Color(0.96, 0.90, 0.82)
		var doku: Texture2D = DOKU_TOPRAK if zemin else DOKU_TAS
		if kaya:
			ust = Color(0.60, 0.50, 0.44) if zemin else Color(0.62, 0.56, 0.52)
			doku = DOKU_TOPRAK
		# Derine indikçe koyulaşır. Toprakta ölçü ortak yüzeydir ki yan yana blokların tonu tutsun.
		var yuzey := r.position.y
		if zemin or kaya:
			yuzey = 300.0 if kaya and r.position.y <= 580.0 else V.ZEMIN_Y
		var y := r.position.y
		for sinir in [yuzey, yuzey + 236.0, yuzey + 736.0, INF]:
			var alt := minf(sinir, r.end.y)
			if alt > y:
				Ortak.dokulu(self, Rect2(r.position.x, y, r.size.x, alt - y), doku, 1.4, _ton(ust, y - yuzey), _ton(ust, alt - yuzey))
				y = alt

		# Üst yüzey: basılabilir her yerde aynı açık kireçtaşı kapak.
		var kapak_h := minf(20.0 if zemin else 12.0, r.size.y * 0.45)
		for p in Ortak.acik_parcalar(r.position.x, r.end.x, _kapali("ust", r)):
			var w := p.y - p.x
			var kapak := Color(0.98, 0.92, 0.84) if not kaya else Color(0.80, 0.72, 0.63)
			Ortak.dokulu(self, Rect2(p.x, r.position.y, w, kapak_h), DOKU_TAS, 1.5, kapak, kapak)
			draw_rect(Rect2(p.x, r.position.y, w, 4.0), Color(1.0, 0.91, 0.74, 0.85 if not kaya else 0.60))
			draw_rect(Rect2(p.x, r.position.y + kapak_h, w, 6.0), Color(0.14, 0.09, 0.07, 0.46))
			draw_line(Vector2(p.x, r.position.y + kapak_h), Vector2(p.y, r.position.y + kapak_h), Color(0.14, 0.10, 0.08, 0.8), 1.8)
			draw_line(Vector2(p.x, r.position.y), Vector2(p.y, r.position.y), A.RENK_MUREKKEP, 2.5)
		for p in Ortak.acik_parcalar(r.position.x, r.end.x, _kapali("alt", r)):
			draw_rect(Rect2(p.x, r.end.y - 7.0, p.y - p.x, 7.0), Color(0.16, 0.11, 0.09, 0.5))
			draw_line(Vector2(p.x, r.end.y), Vector2(p.y, r.end.y), A.RENK_MUREKKEP, 2.5)
		for p in Ortak.acik_parcalar(r.position.y, r.end.y, _kapali("sol", r)):
			draw_line(Vector2(r.position.x, p.x), Vector2(r.position.x, p.y), A.RENK_MUREKKEP, 2.5)
		for p in Ortak.acik_parcalar(r.position.y, r.end.y, _kapali("sag", r)):
			draw_rect(Rect2(r.end.x - 7.0, p.x, 7.0, p.y - p.x), Color(0.12, 0.08, 0.07, 0.28))
			draw_line(Vector2(r.end.x, p.x), Vector2(r.end.x, p.y), A.RENK_MUREKKEP, 2.5)

		# Alçak geçit: alt kenarda ahşap hatıl "burada alçal" işaretidir.
		if veri.get("alcak", false):
			Ortak.dokulu(self, Rect2(r.position.x, r.end.y - 16.0, r.size.x, 16.0), DOKU_AHSAP, 1.7, Color(0.98, 0.84, 0.66), Color(0.74, 0.58, 0.44))
			draw_rect(Rect2(r.position.x, r.end.y - 16.0, r.size.x, 16.0), A.RENK_MUREKKEP, false, 2.2)
			for x in [r.position.x + 7.0, r.end.x - 7.0]:
				draw_rect(Rect2(x - 5.0, r.end.y - 19.0, 10.0, 21.0), Color(0.52, 0.36, 0.22))
				draw_rect(Rect2(x - 5.0, r.end.y - 19.0, 10.0, 21.0), A.RENK_MUREKKEP, false, 1.8)

		var kenar: int = veri.get("kenar", 0)
		if kenar & V.KENAR_SOL:
			_pervaz(r.position, 1.0)
		if kenar & V.KENAR_SAG:
			_pervaz(Vector2(r.end.x, r.position.y), -1.0)

	# Tutunulabilir köşe: dışa taşan açık kumtaşı pervaz ve üç çentik.
	func _pervaz(k: Vector2, y: float) -> void:
		var r := Rect2(minf(k.x - y * 5.0, k.x + y * 31.0), k.y - 1.0, 36.0, 13.0)
		draw_rect(r, Color(1.0, 0.93, 0.72))
		draw_rect(Rect2(r.position + Vector2(0, 9), Vector2(36, 4)), Color(0.78, 0.60, 0.36))
		draw_rect(r, A.RENK_MUREKKEP, false, 2.2)
		for i in 3:
			var x := k.x + y * (6.0 + 9.0 * i)
			draw_line(Vector2(x, k.y + 2.0), Vector2(x, k.y + 8.0), Color(0.42, 0.28, 0.16), 2.4)


class AhsapDestek extends Node2D:
	var veri: Dictionary

	func _draw() -> void:
		var x: float = veri["x"]
		var w: float = veri["w"]
		var y: float = veri["y"] + 18.0
		var alt: float = veri["destek"]
		var h := alt - y
		var adet := maxi(2, roundi(w / 170.0) + 1)
		for i in adet:
			var dx := x + 14.0 + (w - 28.0) * i / float(adet - 1)
			draw_rect(Rect2(dx - 5.0, y, 10.0, h), Color(0.36, 0.23, 0.14))
			draw_rect(Rect2(dx - 5.0, y, 10.0, h), A.RENK_MUREKKEP, false, 1.8)
		var kat := y + 8.0
		while kat < alt - 40.0:
			var kat_alt := minf(kat + 120.0, alt - 4.0)
			draw_line(Vector2(x + 14.0, kat), Vector2(x + w - 14.0, kat_alt), Color(0.30, 0.19, 0.12), 5.0)
			draw_line(Vector2(x + 14.0, kat_alt), Vector2(x + w - 14.0, kat_alt), Color(0.32, 0.20, 0.12), 5.0)
			kat += 120.0


class AhsapTabla extends Node2D:
	var veri: Dictionary

	func _draw() -> void:
		var r := Rect2(veri["x"], veri["y"], veri["w"], 18.0)
		Ortak.dokulu(self, r, DOKU_AHSAP, 1.7, Color(0.98, 0.92, 0.84), Color(0.80, 0.70, 0.60))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), Color(1.0, 0.86, 0.60, 0.75))
		draw_rect(r, A.RENK_MUREKKEP, false, 2.2)
		var x := r.position.x + 46.0
		while x < r.end.x - 10.0:
			draw_line(Vector2(x, r.position.y + 2.0), Vector2(x, r.end.y - 2.0), Color(0.18, 0.10, 0.06, 0.55), 1.5)
			x += 46.0


class ArkaDuvar extends Node2D:
	var veri: Dictionary

	func _draw() -> void:
		var r := Rect2(veri["x"], veri["y"], veri["w"], veri["h"])
		var renk: Color = veri["renk"]
		var doku: Texture2D = DOKU_TAS if veri["doku"] == "tas" else DOKU_TOPRAK
		# Çok derin yarıkta karartma üst 700 px'te biter; tek degrade bütün boya yayılıp düz görünmesin.
		var ust_h := minf(r.size.y, 700.0)
		Ortak.dokulu(self, Rect2(r.position, Vector2(r.size.x, ust_h)), doku, 1.1, renk, renk.darkened(0.45))
		if r.size.y > ust_h:
			Ortak.dokulu(self, Rect2(r.position + Vector2(0, ust_h), Vector2(r.size.x, r.size.y - ust_h)), doku, 1.1, renk.darkened(0.45), renk.darkened(0.7))
		if veri.get("katman", false):
			_katmanlar(r, renk)
		# Açık havaya bakan üst kenar düz kesik durmasın.
		var t: float = veri.get("tirtik", 0.0)
		if t > 0.0:
			var x := r.position.x
			var i := 0
			while x < r.end.x:
				var w := minf(58.0, r.end.x - x)
				var a := t * (0.35 + 0.65 * absf(sin(i * 2.1)))
				var b := t * (0.35 + 0.65 * absf(sin((i + 1) * 2.1)))
				var p := PackedVector2Array([Vector2(x, r.position.y + 1), Vector2(x, r.position.y - a), Vector2(x + w, r.position.y - b), Vector2(x + w, r.position.y + 1)])
				draw_colored_polygon(p, renk.darkened(0.34))
				x += w
				i += 1

	# Taş ocağı aynası: yatay kesim basamakları, kama izleri ve sökülmüş blok yuvaları.
	func _katmanlar(r: Rect2, renk: Color) -> void:
		var koyu := renk.darkened(0.5)
		var acik := renk.lightened(0.16)
		koyu.a = 0.75
		acik.a = 0.5
		var sinir := minf(r.end.y, r.position.y + 460.0)
		var y := r.position.y + 58.0
		var k := 0
		while y < sinir - 12.0:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), koyu, 3.0)
			draw_line(Vector2(r.position.x, y + 3.0), Vector2(r.end.x, y + 3.0), acik, 2.0)
			var x := r.position.x + 40.0 + 74.0 * absf(sin(k * 2.7 + r.position.x))
			while x < r.end.x - 60.0:
				var boy := minf(58.0, sinir - y)
				draw_line(Vector2(x, y), Vector2(x, y + boy), koyu, 2.0)
				if fposmod(x * 0.37 + k * 1.9, 3.0) < 0.8:
					draw_rect(Rect2(x + 4.0, y + 8.0, 46.0, boy - 12.0), Color(renk.darkened(0.42), 0.55))
				for i in 3:
					draw_line(Vector2(x + 14.0 + i * 12.0, y + 6.0), Vector2(x + 14.0 + i * 12.0, y + 15.0), koyu, 2.0)
				x += 118.0 + 70.0 * absf(sin(x * 0.011 + k))
			y += 62.0
			k += 1


# ---------------------------------------------------------------------------
# ARKA PLAN VE PARÇACIK (V0.2 ile aynı katman hızları)
# ---------------------------------------------------------------------------

func _arka_plan_kur() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "ParalaksArkaPlan"
	pb.layer = -20
	add_child(pb)

	# Katman 1: Uzak gün batımı gökyüzü (bg_gokyuzu.png)
	var kat_gok := ParallaxLayer.new()
	kat_gok.motion_scale = Vector2(0.06, 0.0)
	kat_gok.motion_mirroring = Vector2(2560.0, 0.0)
	pb.add_child(kat_gok)

	var gok_sp := Sprite2D.new()
	gok_sp.texture = BG_GOKYUZU
	gok_sp.centered = false
	gok_sp.position = Vector2.ZERO
	kat_gok.add_child(gok_sp)
	_tona_ekle(gok_sp)
	_tona_ekle(_ayna_ekle(kat_gok, gok_sp))

	# Katman 2: Uzak-orta Kudüs kireçtaşı surları (bg_surlar.png, şeffaf gökyüzü)
	var kat_sur := ParallaxLayer.new()
	kat_sur.motion_scale = Vector2(0.22, 0.0)
	kat_sur.motion_mirroring = Vector2(2560.0, 0.0)
	pb.add_child(kat_sur)

	var sur_sp := Sprite2D.new()
	sur_sp.texture = BG_SURLAR
	sur_sp.centered = false
	sur_sp.position = Vector2(0.0, -18.0)
	sur_sp.modulate = Color(0.95, 0.87, 0.78, 0.94)
	# Kamera yükselince alt kenarda gökyüzü şeridi kalmasın.
	sur_sp.scale = Vector2(1.0, 1.03)
	kat_sur.add_child(sur_sp)
	_tona_ekle(sur_sp)
	_tona_ekle(_ayna_ekle(kat_sur, sur_sp))

	# Katman 3: Yumuşak sıcak gün batımı ufuk sisi (boyalı surları kapatmadan derinlik katar)
	var kat_derin := ParallaxLayer.new()
	kat_derin.motion_scale = Vector2(0.42, 0.0)
	kat_derin.motion_mirroring = Vector2(1280.0, 0.0)
	pb.add_child(kat_derin)

	var sis_grad := Gradient.new()
	sis_grad.offsets = PackedFloat32Array([0.0, 0.48, 0.82, 1.0])
	sis_grad.colors = PackedColorArray([
		Color(0.95, 0.68, 0.36, 0.0),
		Color(0.86, 0.56, 0.30, 0.08),
		Color(0.42, 0.27, 0.20, 0.26),
		Color(0.24, 0.16, 0.13, 0.48),
	])
	var sis_doku := GradientTexture2D.new()
	sis_doku.gradient = sis_grad
	sis_doku.width = 64
	sis_doku.height = 256
	sis_doku.fill_from = Vector2(0.0, 0.0)
	sis_doku.fill_to = Vector2(0.0, 1.0)

	var sis_sp := Sprite2D.new()
	sis_sp.texture = sis_doku
	sis_sp.centered = false
	sis_sp.position = Vector2(0.0, 320.0)
	sis_sp.scale = Vector2(1280.0 / 64.0, 400.0 / 256.0)
	kat_derin.add_child(sis_sp)


# Görsel kenarları birbirini tutmuyor; aynalı ikinci kopya tekrar dikişini görünmez yapar.
func _ayna_ekle(kat: ParallaxLayer, sp: Sprite2D) -> Sprite2D:
	var a := sp.duplicate() as Sprite2D
	a.flip_h = true
	a.position.x += 1280.0
	kat.add_child(a)
	return a


func _tona_ekle(c: CanvasItem) -> void:
	_gok_katlari.append(c)
	_taban_tonlar.append(c.modulate)


func _atmosfer_parcaciklari_kur() -> void:
	_atmosfer_toz = Node2D.new()
	_atmosfer_toz.name = "AtmosferParcacik"
	_atmosfer_toz.z_index = 12
	add_child(_atmosfer_toz)

	# Gün batımı altın toz zerreleri
	var toz := CPUParticles2D.new()
	toz.position = Vector2(0.0, 320.0)
	toz.amount = 36
	toz.lifetime = 6.5
	toz.preprocess = 3.0
	toz.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	toz.emission_rect_extents = Vector2(720.0, 280.0)
	toz.direction = Vector2(-0.55, -0.35)
	toz.spread = 35.0
	toz.gravity = Vector2(-6.0, -4.0)
	toz.initial_velocity_min = 10.0
	toz.initial_velocity_max = 28.0
	toz.scale_amount_min = 2.0
	toz.scale_amount_max = 4.5
	toz.color = Color(1.0, 0.84, 0.46, 0.42)
	_atmosfer_toz.add_child(toz)

	# Hafif yükselen sıcak kuşatma közleri
	var kor := CPUParticles2D.new()
	kor.position = Vector2(0.0, 560.0)
	kor.amount = 18
	kor.lifetime = 4.2
	kor.preprocess = 2.0
	kor.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	kor.emission_rect_extents = Vector2(720.0, 60.0)
	kor.direction = Vector2(-0.3, -1.0)
	kor.spread = 28.0
	kor.gravity = Vector2(-12.0, -18.0)
	kor.initial_velocity_min = 22.0
	kor.initial_velocity_max = 55.0
	kor.scale_amount_min = 1.8
	kor.scale_amount_max = 3.8
	kor.color = Color(1.0, 0.56, 0.16, 0.65)
	_atmosfer_toz.add_child(kor)


# ---------------------------------------------------------------------------
# DEKOR (V0.2 çizimlerinin kopyası + V0.3 yeraltı parçaları)
# ---------------------------------------------------------------------------

func _babil_cadiri(x: float, taban_y: float, w: float, h: float, renk: Color, krali: bool) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -3
	add_child(n)

	var pts: PackedVector2Array
	if krali:
		pts = PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w * 0.92, -h * 0.58),
			Vector2(w * 0.50, -h), Vector2(w * 0.08, -h * 0.58),
		])
	else:
		pts = PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w * 0.50, -h),
		])

	var cadir := Polygon2D.new()
	cadir.polygon = pts
	cadir.color = renk
	n.add_child(cadir)

	# Gerdirme ipleri
	for ip_pts in [
		PackedVector2Array([Vector2(-14.0, 0.0), Vector2(w * 0.08 if krali else w * 0.25, -h * 0.56)]),
		PackedVector2Array([Vector2(w + 14.0, 0.0), Vector2(w * 0.92 if krali else w * 0.75, -h * 0.56)]),
	]:
		var ip := Line2D.new()
		ip.points = ip_pts
		ip.width = 1.6
		ip.default_color = Color(0.32, 0.24, 0.17, 0.75)
		n.add_child(ip)

	# Sol kenar gün batımı sıcak ışık şeridi + kumaş kıvrımları
	var isik := Polygon2D.new()
	isik.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(w * 0.16, 0), Vector2(w * 0.50, -h),
		Vector2(w * 0.08 if krali else w * 0.24, -h * 0.58 if krali else -h * 0.48),
	])
	isik.color = Color(1.0, 0.84, 0.54, 0.18)
	n.add_child(isik)

	# Sağ yarı gölge tonu
	var golge := Polygon2D.new()
	golge.polygon = PackedVector2Array([
		Vector2(w * 0.50, -h), Vector2(w * 0.92 if krali else w, -h * 0.58 if krali else 0.0),
		Vector2(w, 0), Vector2(w * 0.50, 0),
	])
	golge.color = Color(0.08, 0.05, 0.04, 0.34)
	n.add_child(golge)

	# Kumaş dikiş kıvrımları
	for kx in [0.30, 0.70]:
		var kiv := Line2D.new()
		kiv.points = PackedVector2Array([Vector2(w * 0.50, -h + 4.0), Vector2(w * kx, 0.0)])
		kiv.width = 1.4
		kiv.default_color = Color(0.10, 0.07, 0.06, 0.35)
		n.add_child(kiv)

	# Altın / lacivert yatay dokuma şerit
	var serit_y := -h * 0.44
	var serit := Line2D.new()
	serit.points = PackedVector2Array([Vector2(w * 0.19, serit_y), Vector2(w * 0.81, serit_y)])
	serit.width = 4.2
	serit.default_color = Color(0.86, 0.68, 0.32, 0.88)
	n.add_child(serit)

	# Karanlık giriş açıklığı
	var kapi := Polygon2D.new()
	kapi.polygon = PackedVector2Array([
		Vector2(w * 0.39, 0), Vector2(w * 0.61, 0), Vector2(w * 0.50, -h * 0.42),
	])
	kapi.color = Color(0.11, 0.08, 0.07)
	n.add_child(kapi)

	# Çadır tepe alemi
	var direk := Line2D.new()
	direk.points = PackedVector2Array([Vector2(w * 0.50, -h), Vector2(w * 0.50, -h - 14.0)])
	direk.width = 2.4
	direk.default_color = A.RENK_ALTIN
	n.add_child(direk)

	_ink_kapali(n, pts, 2.2, 0)


func _silahlik_dekor(x: float, taban_y: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -2
	add_child(n)

	var sehpa := Line2D.new()
	sehpa.points = PackedVector2Array([
		Vector2(-24, 0), Vector2(-18, -36), Vector2(18, -36), Vector2(24, 0)
	])
	sehpa.width = 4.0
	sehpa.default_color = Color(0.36, 0.24, 0.14)
	n.add_child(sehpa)

	for mx in [-12.0, -3.0, 6.0, 14.0]:
		var mizrak := Line2D.new()
		mizrak.points = PackedVector2Array([Vector2(mx, 0), Vector2(mx + 4.0, -56.0)])
		mizrak.width = 2.4
		mizrak.default_color = Color(0.50, 0.34, 0.20)
		n.add_child(mizrak)
		var uc := Polygon2D.new()
		uc.polygon = PackedVector2Array([
			Vector2(mx + 1.5, -54), Vector2(mx + 6.5, -54), Vector2(mx + 4.5, -66)
		])
		uc.color = Color(0.84, 0.72, 0.42)
		n.add_child(uc)


func _sancak_ekle(x: float, taban_y: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -2
	add_child(n)

	var direk := Polygon2D.new()
	direk.polygon = PackedVector2Array([
		Vector2(-3, 0), Vector2(3, 0), Vector2(2, -138), Vector2(-2, -138)
	])
	direk.color = Color(0.32, 0.23, 0.16)
	n.add_child(direk)
	_ink_kapali(n, direk.polygon, 1.6, 0)

	# Üst bronz alem
	var alem := Polygon2D.new()
	alem.polygon = PackedVector2Array([
		Vector2(-5, -138), Vector2(5, -138), Vector2(0, -152)
	])
	alem.color = A.RENK_ALTIN
	n.add_child(alem)

	# Dalgalanan kraliyet lacivert-bronz Babil sancağı (mürekkepli çerçeve + İştar yıldızı motifi)
	var kumas := Polygon2D.new()
	kumas.position = Vector2(2.0, -134.0)
	kumas.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(56, 3), Vector2(45, 16), Vector2(58, 29), Vector2(0, 32)
	])
	kumas.color = Color(0.15, 0.29, 0.54)
	n.add_child(kumas)

	var alt_golge := Polygon2D.new()
	alt_golge.polygon = PackedVector2Array([
		Vector2(0, 18), Vector2(46, 18), Vector2(58, 29), Vector2(0, 32)
	])
	alt_golge.color = Color(0.06, 0.11, 0.24, 0.42)
	kumas.add_child(alt_golge)

	var serit := Polygon2D.new()
	serit.polygon = PackedVector2Array([
		Vector2(0, 13), Vector2(45, 14), Vector2(45, 19), Vector2(0, 19)
	])
	serit.color = Color(0.90, 0.73, 0.34)
	kumas.add_child(serit)

	var yildiz := Polygon2D.new()
	yildiz.polygon = PackedVector2Array([
		Vector2(18, 8), Vector2(20, 13), Vector2(25, 16), Vector2(20, 19),
		Vector2(18, 24), Vector2(16, 19), Vector2(11, 16), Vector2(16, 13),
	])
	yildiz.color = Color(0.98, 0.85, 0.44)
	kumas.add_child(yildiz)

	_ink_kapali(kumas, kumas.polygon, 1.8, 0)
	kumas.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sancaklar.append({"node": kumas, "x": x, "faz": x * 0.013})


func _dekor_mesale(x: float, taban_y: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -2
	add_child(n)

	# Sıcak ateş ışığı halesi (ates_parilti.gdshader)
	var hale := ColorRect.new()
	hale.position = Vector2(-88.0, -156.0)
	hale.size = Vector2(176.0, 176.0)
	hale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ATES_SHADER
	mat.set_shader_parameter("tint", Color(1.0, 0.62, 0.20, 0.34))
	mat.set_shader_parameter("hiz", 3.4 + fmod(x * 0.017, 1.5))
	hale.material = mat
	n.add_child(hale)

	# Demir üçayak ve bronz çanak
	var ayak := Polygon2D.new()
	ayak.polygon = PackedVector2Array([
		Vector2(-12, 0), Vector2(-6, 0), Vector2(-4, -52),
		Vector2(4, -52), Vector2(6, 0), Vector2(12, 0),
		Vector2(7, -56), Vector2(-7, -56),
	])
	ayak.color = Color(0.24, 0.20, 0.18)
	n.add_child(ayak)
	var canak := Polygon2D.new()
	canak.polygon = PackedVector2Array([
		Vector2(-11, -54), Vector2(11, -54), Vector2(18, -68), Vector2(-18, -68)
	])
	canak.color = Color(0.42, 0.29, 0.16)
	n.add_child(canak)
	_ink_kapali(n, canak.polygon, 1.8, 0)

	# Dans eden katmanlı ateş
	var alev := Node2D.new()
	alev.position = Vector2(0.0, -67.0)
	n.add_child(alev)
	var dis := Polygon2D.new()
	dis.polygon = PackedVector2Array([
		Vector2(-12, 0), Vector2(-11, -13), Vector2(-5, -26), Vector2(0, -39),
		Vector2(6, -24), Vector2(11, -12), Vector2(12, 0)
	])
	dis.color = Color(0.92, 0.32, 0.06, 0.90)
	alev.add_child(dis)
	var orta := Polygon2D.new()
	orta.polygon = PackedVector2Array([
		Vector2(-8, 0), Vector2(-7, -11), Vector2(0, -28), Vector2(7, -10), Vector2(8, 0)
	])
	orta.color = Color(1.0, 0.64, 0.14, 0.95)
	alev.add_child(orta)
	var ic := Polygon2D.new()
	ic.polygon = PackedVector2Array([
		Vector2(-4, 0), Vector2(-3, -8), Vector2(0, -17), Vector2(3, -8), Vector2(4, 0)
	])
	ic.color = Color(1.0, 0.95, 0.72, 0.98)
	alev.add_child(ic)

	alev.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesale_alevleri.append({"node": alev, "x": x, "faz": x * 0.031})


func _tas_kitabe_ipucu(x: float, taban_y: float, tus: String, eylem: String) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -2
	add_child(n)

	# Oyma kireçtaşı dikilitaş (diegetik rehber)
	var pts := PackedVector2Array([
		Vector2(-46, 0), Vector2(46, 0), Vector2(43, -58),
		Vector2(30, -68), Vector2(-30, -68), Vector2(-43, -58),
	])
	var tas := Polygon2D.new()
	tas.polygon = pts
	tas.texture = DOKU_TAS
	tas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tas.texture_scale = Vector2(2.2, 2.2)
	tas.color = Color(0.74, 0.66, 0.56, 0.92)
	n.add_child(tas)
	_ink_kapali(n, pts, 2.0, 0)

	# Koyu oyma yazı levhası (metin okunurluğu için yüksek kontrast)
	var levha := ColorRect.new()
	levha.position = Vector2(-40.0, -60.0)
	levha.size = Vector2(80.0, 44.0)
	levha.color = Color(0.11, 0.08, 0.06, 0.78)
	n.add_child(levha)

	var l_tus := Label.new()
	l_tus.text = tus
	l_tus.position = Vector2(-58.0, -58.0)
	l_tus.size = Vector2(116.0, 22.0)
	l_tus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_tus.add_theme_font_size_override("font_size", 12)
	l_tus.add_theme_color_override("font_color", A.RENK_ALTIN)
	l_tus.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.92))
	l_tus.add_theme_constant_override("outline_size", 3)
	n.add_child(l_tus)

	var l_eylem := Label.new()
	l_eylem.text = eylem
	l_eylem.position = Vector2(-58.0, -38.0)
	l_eylem.size = Vector2(116.0, 20.0)
	l_eylem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_eylem.add_theme_font_size_override("font_size", 11)
	l_eylem.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80, 0.94))
	l_eylem.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.90))
	l_eylem.add_theme_constant_override("outline_size", 3)
	n.add_child(l_eylem)


func _mimari_kemer(x: float, taban_y: float, gen: float, yuk: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -3
	add_child(n)

	var hw := gen * 0.5
	var ayak_w := 24.0
	for sx in [-hw, hw - ayak_w]:
		var ayak := Polygon2D.new()
		ayak.polygon = PackedVector2Array([
			Vector2(sx, 0), Vector2(sx + ayak_w, 0),
			Vector2(sx + ayak_w, -yuk), Vector2(sx, -yuk),
		])
		ayak.texture = DOKU_TAS
		ayak.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ayak.texture_scale = Vector2(1.5, 1.5)
		ayak.color = Color(0.76, 0.68, 0.60)
		n.add_child(ayak)
		_ink_kapali(n, ayak.polygon, 2.2, 0)

	# Üst kemer alınlığı
	var ust := Polygon2D.new()
	ust.polygon = PackedVector2Array([
		Vector2(-hw - 8.0, -yuk), Vector2(hw + 8.0, -yuk),
		Vector2(hw + 8.0, -yuk + 42.0), Vector2(hw - ayak_w, -yuk + 56.0),
		Vector2(0.0, -yuk + 34.0), Vector2(-hw + ayak_w, -yuk + 56.0),
		Vector2(-hw - 8.0, -yuk + 42.0),
	])
	ust.texture = DOKU_TAS
	ust.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ust.texture_scale = Vector2(1.5, 1.5)
	ust.color = Color(0.80, 0.72, 0.63)
	n.add_child(ust)
	_ink_kapali(n, ust.polygon, 2.2, 0)


func _zeytin_agaci_dekor(x: float, taban_y: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -3
	add_child(n)

	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(-12, 0), Vector2(12, 0), Vector2(7, -58), Vector2(18, -86),
		Vector2(8, -90), Vector2(-2, -66), Vector2(-18, -88), Vector2(-24, -80), Vector2(-7, -54),
	])
	govde.color = Color(0.36, 0.27, 0.20)
	n.add_child(govde)
	_ink_kapali(n, govde.polygon, 2.0, 0)

	# Katmanlı gölgeli zeytin ağacı yaprak kümeleri
	var arka_yaprak := Polygon2D.new()
	arka_yaprak.polygon = PackedVector2Array([
		Vector2(-60, -82), Vector2(-50, -118), Vector2(-24, -138), Vector2(18, -144),
		Vector2(54, -120), Vector2(62, -92), Vector2(44, -68), Vector2(-36, -68),
	])
	arka_yaprak.color = Color(0.22, 0.28, 0.19, 0.96)
	n.add_child(arka_yaprak)
	_ink_kapali(n, arka_yaprak.polygon, 2.0, 0)

	var orta_yaprak := Polygon2D.new()
	orta_yaprak.polygon = PackedVector2Array([
		Vector2(-48, -94), Vector2(-34, -128), Vector2(4, -136),
		Vector2(42, -118), Vector2(48, -90), Vector2(18, -76), Vector2(-28, -78),
	])
	orta_yaprak.color = Color(0.35, 0.42, 0.27, 0.96)
	n.add_child(orta_yaprak)

	var isik_yaprak := Polygon2D.new()
	isik_yaprak.polygon = PackedVector2Array([
		Vector2(-38, -108), Vector2(-22, -130), Vector2(12, -132),
		Vector2(24, -114), Vector2(-6, -102),
	])
	isik_yaprak.color = Color(0.56, 0.57, 0.36, 0.65)
	n.add_child(isik_yaprak)


func _meydan_surlari_kur() -> void:
	var zy := V.ZEMIN_Y
	var kok := Node2D.new()
	kok.name = "MeydanSurlari"
	kok.z_index = -4
	add_child(kok)

	# 32280 .. 34120 arasında yükselen anıtsal Kudüs sur duvarı
	var sur := Polygon2D.new()
	sur.polygon = PackedVector2Array([
		Vector2(32280, zy), Vector2(34120, zy),
		Vector2(34120, 290), Vector2(32280, 290),
	])
	sur.texture = DOKU_TAS
	sur.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sur.texture_scale = Vector2(1.5, 1.5)
	sur.color = Color(0.52, 0.44, 0.37, 0.92)
	kok.add_child(sur)

	# Üst mazgallar ve gözetleme burçları
	var mx := 32290.0
	while mx < 34090.0:
		var m := Polygon2D.new()
		m.polygon = PackedVector2Array([
			Vector2(mx, 290), Vector2(mx + 26, 290),
			Vector2(mx + 26, 268), Vector2(mx, 268),
		])
		m.texture = DOKU_TAS
		m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		m.texture_scale = Vector2(1.6, 1.6)
		m.color = Color(0.56, 0.48, 0.40, 0.94)
		kok.add_child(m)
		mx += 48.0

	for bx in [32360.0, 32980.0, 33620.0]:
		var burc := Polygon2D.new()
		burc.polygon = PackedVector2Array([
			Vector2(bx - 52, zy), Vector2(bx + 52, zy),
			Vector2(bx + 52, 188), Vector2(bx - 52, 188),
		])
		burc.texture = DOKU_TAS
		burc.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		burc.texture_scale = Vector2(1.4, 1.4)
		burc.color = Color(0.46, 0.39, 0.33, 0.95)
		kok.add_child(burc)
		# Ok mazgalı yarığı
		var yarik := ColorRect.new()
		yarik.position = Vector2(bx - 4.0, 232.0)
		yarik.size = Vector2(8.0, 42.0)
		yarik.color = Color(0.11, 0.08, 0.07)
		kok.add_child(yarik)


func _yer_detayi(x: float, taban_y: float) -> void:
	var n := Node2D.new()
	n.position = Vector2(x, taban_y)
	n.z_index = -1
	add_child(n)
	var tas := Polygon2D.new()
	tas.polygon = PackedVector2Array([
		Vector2(-12, 0), Vector2(12, 0), Vector2(8, -7), Vector2(-6, -9)
	])
	tas.color = Color(0.64, 0.54, 0.42)
	n.add_child(tas)
	_ink_kapali(n, tas.polygon, 1.5, 0)


func _ink_kapali(ebeveyn: Node2D, pts: PackedVector2Array, kalinlik: float, z: int) -> void:
	var kapali := pts.duplicate()
	if kapali.size() > 0:
		kapali.append(kapali[0])
	var l := Line2D.new()
	l.z_index = z
	l.points = kapali
	l.width = kalinlik
	l.default_color = A.RENK_MUREKKEP
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	ebeveyn.add_child(l)


# ---------------------------------------------------------------------------
# V0.3 VE V0.4 DEKORLARI
# ---------------------------------------------------------------------------

func _cizim(konum: Vector2, z: int, ciz: Callable) -> Node2D:
	var n := Node2D.new()
	n.position = konum
	n.z_index = z
	n.draw.connect(ciz.bind(n))
	add_child(n)
	return n


# Tavandan zincirle sarkan yağ kandili. Zincir üstteki ilk bloğa kadar uzar.
func _kandil(x: float, y: float) -> void:
	var tavan := y - 60.0
	for g in V.GEOMETRI:
		if g["tur"] == "ahsap" or x < g["x"] or x > g["x"] + g["w"]:
			continue
		var alt: float = g["y"] + g["h"]
		if alt <= y and alt > tavan - 60.0:
			tavan = maxf(tavan, alt)
	var n := _cizim(Vector2(x, y), -2, func(c: Node2D) -> void:
		c.draw_line(Vector2(0, tavan - y), Vector2(0, -20), Color(0.30, 0.24, 0.18), 2.4)
		c.draw_polyline(PackedVector2Array([Vector2(-13, -2), Vector2(0, -20), Vector2(13, -2)]), Color(0.30, 0.24, 0.18), 1.8)
		var canak := PackedVector2Array([Vector2(-15, -3), Vector2(15, -3), Vector2(9, 8), Vector2(-9, 8)])
		c.draw_colored_polygon(canak, Color(0.56, 0.38, 0.20))
		canak.append(canak[0])
		c.draw_polyline(canak, A.RENK_MUREKKEP, 1.8)
	)
	var hale := ColorRect.new()
	hale.position = Vector2(-110.0, -118.0)
	hale.size = Vector2(220.0, 220.0)
	hale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ATES_SHADER
	mat.set_shader_parameter("tint", Color(1.0, 0.62, 0.24, 0.40))
	mat.set_shader_parameter("hiz", 2.6 + fmod(x * 0.013, 1.2))
	hale.material = mat
	n.add_child(hale)
	var alev := Node2D.new()
	alev.position = Vector2(0.0, -3.0)
	alev.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	alev.draw.connect(func() -> void:
		alev.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-5, -8), Vector2(0, -21), Vector2(5, -8), Vector2(6, 0)]), Color(1.0, 0.52, 0.12, 0.95))
		alev.draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(0, -11), Vector2(3, 0)]), Color(1.0, 0.94, 0.70))
	)
	n.add_child(alev)
	_mesale_alevleri.append({"node": alev, "x": x, "faz": x * 0.031})


func _yanik_zeytin(x: float, taban_y: float) -> void:
	_cizim(Vector2(x, taban_y), -3, func(c: Node2D) -> void:
		var is_rengi := Color(0.17, 0.13, 0.12)
		var govde := PackedVector2Array([
			Vector2(-13, 0), Vector2(13, 0), Vector2(7, -52), Vector2(22, -92),
			Vector2(13, -96), Vector2(0, -64), Vector2(-20, -98), Vector2(-27, -90), Vector2(-7, -50),
		])
		c.draw_colored_polygon(govde, is_rengi)
		for d in [[-24, -94, -44, -128], [-24, -94, -14, -134], [17, -94, 40, -122], [17, -94, 12, -138], [40, -122, 54, -126], [-44, -128, -58, -126]]:
			c.draw_line(Vector2(d[0], d[1]), Vector2(d[2], d[3]), is_rengi, 5.0)
		for p in [Vector2(-3, -20), Vector2(4, -41), Vector2(-14, -78), Vector2(14, -82)]:
			c.draw_rect(Rect2(p, Vector2(4, 7)), Color(0.95, 0.38, 0.12, 0.85))
	)


func _dikme(x: float, y: float, h: float, baslik: bool) -> void:
	_cizim(Vector2(x, y), -3, func(c: Node2D) -> void:
		var r := Rect2(-7, 0, 14, h)
		c.draw_rect(r, Color(0.34, 0.22, 0.14))
		c.draw_line(Vector2(-3, 0), Vector2(-3, h), Color(0.56, 0.38, 0.23), 2.0)
		c.draw_rect(r, A.RENK_MUREKKEP, false, 1.8)
		if baslik:
			var b := Rect2(-30, 0, 60, 13)
			c.draw_rect(b, Color(0.40, 0.26, 0.16))
			c.draw_rect(b, A.RENK_MUREKKEP, false, 1.8)
	)


# Halatın bağlandığı ahşap kol ve makara. yon: dikmenin durduğu taraf.
func _makara(x: float, y: float, yon: int) -> void:
	var dip := y + 26.0
	var en_yakin := INF
	for g in V.GEOMETRI:
		if x + yon * 58.0 >= g["x"] and x + yon * 58.0 <= g["x"] + g["w"] and g["y"] >= y and g["y"] < en_yakin:
			en_yakin = g["y"]
	if en_yakin < INF:
		dip = en_yakin
	_cizim(Vector2(x, y), -2, func(c: Node2D) -> void:
		var renk := Color(0.42, 0.27, 0.16)
		var dikme := Rect2(yon * 58.0 - 6.0, -16, 12, dip - y + 16)
		c.draw_rect(dikme, renk)
		c.draw_rect(dikme, A.RENK_MUREKKEP, false, 1.8)
		var kol := Rect2(-14.0 if yon > 0 else -72.0, -20, 86, 11)
		c.draw_rect(kol, renk.lightened(0.08))
		c.draw_rect(kol, A.RENK_MUREKKEP, false, 1.8)
		c.draw_circle(Vector2(0, -4), 9.0, A.RENK_MUREKKEP)
		c.draw_circle(Vector2(0, -4), 7.0, Color(0.72, 0.48, 0.24))
		c.draw_circle(Vector2(0, -4), 2.5, A.RENK_MUREKKEP)
	)


func _teras_duvari(x: float, y: float, w: float) -> void:
	_cizim(Vector2(x, y), -3, func(c: Node2D) -> void:
		var i := 0
		var dx := 0.0
		while dx < w:
			var en := 24.0 + 9.0 * absf(sin(i * 1.7 + x))
			var boy := 20.0 + 12.0 * absf(sin(i * 2.3 + x))
			var r := Rect2(dx, -boy, minf(en, w - dx), boy)
			c.draw_rect(r, Color(0.46, 0.38, 0.32).darkened(0.12 * (i % 3)))
			c.draw_rect(r, A.RENK_MUREKKEP, false, 1.6)
			dx += en
			i += 1
	)


# --- V0.4: Kule Şantiyesi, Taş Ocağı Yarığı, Yanan Sur Yolu --------------------------

# Arka planda yarım kalmış kuşatma kulesi: ahşap karkas, örülü alt gövde, tepede kaldıraç kolu.
func _insaat_kulesi(x: float, taban_y: float, w: float, h: float) -> void:
	var n := _cizim(Vector2(x, taban_y), -5, func(c: Node2D) -> void:
		var govde_h := h * 0.42
		var renk := Color(0.50, 0.43, 0.38)
		Ortak.dokulu(c, Rect2(0, -govde_h, w, govde_h), DOKU_TAS, 1.4, renk, renk.darkened(0.25))
		# Örülmekte olan üst sıra: basamaklı bitiş
		var bx := 0.0
		var i := 0
		while bx < w - 4.0:
			var bw := minf(34.0, w - bx)
			var bh := 14.0 + 24.0 * absf(sin(i * 1.9 + x))
			Ortak.dokulu(c, Rect2(bx, -govde_h - bh, bw, bh + 1.0), DOKU_TAS, 1.4, renk.lightened(0.05), renk)
			c.draw_rect(Rect2(bx, -govde_h - bh, bw, bh), Color(A.RENK_MUREKKEP, 0.6), false, 1.6)
			bx += bw
			i += 1
		c.draw_rect(Rect2(0, -govde_h, w, govde_h), Color(A.RENK_MUREKKEP, 0.75), false, 2.2)
		# Karkas
		var ahsap := Color(0.40, 0.29, 0.21)
		for dx in [8.0, w * 0.5, w - 8.0]:
			c.draw_line(Vector2(dx, 0), Vector2(dx, -h), A.RENK_MUREKKEP, 11.0)
			c.draw_line(Vector2(dx, 0), Vector2(dx, -h), ahsap, 7.0)
		var y := -34.0
		while y > -h:
			c.draw_line(Vector2(-8, y), Vector2(w + 8, y), A.RENK_MUREKKEP, 9.0)
			c.draw_line(Vector2(-8, y), Vector2(w + 8, y), ahsap.lightened(0.08), 5.0)
			if y - 74.0 > -h:
				c.draw_line(Vector2(8, y), Vector2(w * 0.5, y - 74.0), ahsap.darkened(0.12), 4.0)
				c.draw_line(Vector2(w - 8, y), Vector2(w * 0.5, y - 74.0), ahsap.darkened(0.12), 4.0)
			y -= 74.0
		# Kaldıraç kolu ve asılı kesme taş
		c.draw_line(Vector2(w * 0.5, -h), Vector2(w * 0.5, -h - 34.0), ahsap, 8.0)
		c.draw_line(Vector2(w * 0.1, -h - 12.0), Vector2(w + 46.0, -h - 52.0), A.RENK_MUREKKEP, 10.0)
		c.draw_line(Vector2(w * 0.1, -h - 12.0), Vector2(w + 46.0, -h - 52.0), ahsap.lightened(0.06), 6.0)
		c.draw_line(Vector2(w + 42.0, -h - 50.0), Vector2(w + 42.0, -h + 22.0), Color(0.24, 0.18, 0.14), 2.4)
		Ortak.dokulu(c, Rect2(w + 25.0, -h + 22.0, 34.0, 24.0), DOKU_TAS, 1.6, Color(0.66, 0.58, 0.50), Color(0.54, 0.46, 0.40))
		c.draw_rect(Rect2(w + 25.0, -h + 22.0, 34.0, 24.0), A.RENK_MUREKKEP, false, 2.0)
	)
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


# Salınım halatını taşıyan köprü vinç: iki dikme ve kiriş. Halat asla boşluğa bağlı görünmez.
func _vinc(x: float, y: float, sol_x: float, sol_taban: float, sag_x: float, sag_taban: float, yanik: bool = false) -> void:
	_cizim(Vector2.ZERO, -3, func(c: Node2D) -> void:
		var renk := Color(0.20, 0.15, 0.14) if yanik else Color(0.44, 0.29, 0.18)
		var kiris_y := y - 12.0
		for d in [Vector2(sol_x, sol_taban), Vector2(sag_x, sag_taban)]:
			var r := Rect2(d.x - 8.0, kiris_y - 10.0, 16.0, d.y - kiris_y + 10.0)
			c.draw_rect(r, renk)
			c.draw_line(r.position + Vector2(4, 6), Vector2(r.position.x + 4.0, r.end.y - 2.0), renk.lightened(0.18), 2.4)
			c.draw_rect(r, A.RENK_MUREKKEP, false, 2.0)
			c.draw_rect(Rect2(d.x - 17.0, d.y - 12.0, 34.0, 12.0), renk.darkened(0.15))
			c.draw_rect(Rect2(d.x - 17.0, d.y - 12.0, 34.0, 12.0), A.RENK_MUREKKEP, false, 1.8)
			var ic := 1.0 if d.x < x else -1.0
			c.draw_line(Vector2(d.x, kiris_y + 74.0), Vector2(d.x + ic * 70.0, kiris_y + 6.0), A.RENK_MUREKKEP, 11.0)
			c.draw_line(Vector2(d.x, kiris_y + 74.0), Vector2(d.x + ic * 70.0, kiris_y + 6.0), renk, 7.0)
		var k := Rect2(sol_x - 22.0, kiris_y - 10.0, sag_x - sol_x + 44.0, 17.0)
		c.draw_rect(k, renk.lightened(0.07))
		c.draw_line(k.position + Vector2(4, 4), Vector2(k.end.x - 4.0, k.position.y + 4.0), renk.lightened(0.24), 2.4)
		c.draw_rect(k, A.RENK_MUREKKEP, false, 2.2)
		for bx in [sol_x, x - 20.0, x + 20.0, sag_x]:
			c.draw_rect(Rect2(bx - 5.0, k.position.y - 2.0, 10.0, 21.0), Color(0.62, 0.44, 0.24) if not yanik else Color(0.36, 0.24, 0.18))
			c.draw_rect(Rect2(bx - 5.0, k.position.y - 2.0, 10.0, 21.0), A.RENK_MUREKKEP, false, 1.6)
		if yanik:
			var i := 0
			var kx := k.position.x + 30.0
			while kx < k.end.x - 20.0:
				c.draw_rect(Rect2(kx, k.position.y + 9.0, 12.0 + 8.0 * absf(sin(i * 2.2)), 3.0), Color(0.98, 0.42, 0.14, 0.9))
				kx += 62.0
				i += 1
	)


# Ağır tavanı taşıyan taş ayak (arka planda).
func _sutun(x: float, ust: float, alt: float, w: float) -> void:
	var n := _cizim(Vector2(x, ust), -5, func(c: Node2D) -> void:
		var h := alt - ust
		var renk := Color(0.62, 0.53, 0.45)
		Ortak.dokulu(c, Rect2(0, 0, w, h), DOKU_TAS, 1.5, renk, renk.darkened(0.22))
		c.draw_rect(Rect2(0, 0, w, h), A.RENK_MUREKKEP, false, 2.0)
		for r in [Rect2(-7, 0, w + 14.0, 15), Rect2(-7, h - 15.0, w + 14.0, 15)]:
			Ortak.dokulu(c, r, DOKU_TAS, 1.5, renk.lightened(0.10), renk)
			c.draw_rect(r, A.RENK_MUREKKEP, false, 2.0)
	)
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


# Demo ezicinin önündeki demir parmaklık: ezici görünür ama ulaşılmaz.
func _kafes(x: float, y: float, w: float, h: float) -> void:
	_cizim(Vector2(x, y), 3, func(c: Node2D) -> void:
		var bx := 12.0
		while bx < w:
			c.draw_rect(Rect2(bx - 2.5, 0, 5.0, h), Color(0.22, 0.20, 0.21))
			c.draw_line(Vector2(bx - 1.0, 0), Vector2(bx - 1.0, h), Color(0.46, 0.43, 0.42), 1.2)
			bx += 19.0
		for by in [14.0, h * 0.5, h - 18.0]:
			c.draw_rect(Rect2(0, by, w, 6.0), Color(0.27, 0.24, 0.24))
			c.draw_rect(Rect2(0, by, w, 6.0), A.RENK_MUREKKEP, false, 1.2)
	)


# Kesilmiş taş bloklar: şantiye ve ocak zemininde istif.
func _tas_yigini(x: float, taban_y: float) -> void:
	var n := _cizim(Vector2(x, taban_y), -2, func(c: Node2D) -> void:
		for r in [Rect2(-42, -24, 40, 24), Rect2(0, -26, 44, 26), Rect2(-22, -48, 42, 23)]:
			Ortak.dokulu(c, r, DOKU_TAS, 1.7, Color(0.76, 0.67, 0.57), Color(0.60, 0.51, 0.43))
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color(1.0, 0.92, 0.74, 0.5))
			c.draw_rect(r, A.RENK_MUREKKEP, false, 1.8)
	)
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


# Uzakta yanan sur kulesi: is karası siluet, kor kenarlar, duman. Alev kulenin tepesindedir; yolda ateş yoktur.
func _yanik_kule(x: float, taban_y: float, w: float, h: float) -> void:
	_cizim(Vector2(x, taban_y), -7, func(c: Node2D) -> void: # yarık duvarlarının da gerisinde
		var is_rengi := Color(0.23, 0.15, 0.15)
		# Duman: tek yöne yatan üç yarı saydam küme
		for i in 5:
			c.draw_circle(Vector2(w * 0.5 - i * 26.0, -h - 46.0 - i * 40.0), 24.0 + i * 9.0, Color(0.16, 0.10, 0.11, 0.34 - i * 0.05))
		# Alevler
		var fx := 10.0
		var k := 0
		while fx < w - 14.0:
			var fh := 34.0 + 34.0 * absf(sin(k * 2.4 + x))
			c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 13, -h + 8), Vector2(fx - 9, -h - fh * 0.4), Vector2(fx + 1, -h - fh), Vector2(fx + 10, -h - fh * 0.38), Vector2(fx + 14, -h + 8)]), Color(0.80, 0.27, 0.10, 0.88))
			c.draw_colored_polygon(PackedVector2Array([Vector2(fx - 6, -h + 8), Vector2(fx + 1, -h - fh * 0.55), Vector2(fx + 7, -h + 8)]), Color(1.0, 0.66, 0.22, 0.92))
			fx += 23.0
			k += 1
		# Yıkık tepeli gövde
		# Gövde yolun altına iner: yarık kenarında ayağı havada kalmasın.
		var p := PackedVector2Array([Vector2(0, 700), Vector2(0, -h * 0.94), Vector2(w * 0.14, -h), Vector2(w * 0.30, -h * 0.90),
			Vector2(w * 0.46, -h * 0.98), Vector2(w * 0.62, -h * 0.86), Vector2(w * 0.82, -h * 0.97), Vector2(w, -h * 0.88), Vector2(w, 700)])
		c.draw_colored_polygon(p, is_rengi)
		c.draw_polyline(p.slice(1, 8), Color(0.98, 0.46, 0.16, 0.85), 3.0)
		# Taş sıraları ve kızıl pencereler
		var y := 688.0
		while y > -h * 0.84:
			c.draw_line(Vector2(3, y), Vector2(w - 3, y), Color(0.33, 0.22, 0.20), 2.0)
			y -= 34.0
		for q in [Vector2(w * 0.26, -h * 0.62), Vector2(w * 0.66, -h * 0.48), Vector2(w * 0.34, -h * 0.26)]:
			c.draw_rect(Rect2(q, Vector2(11, 26)), Color(0.92, 0.38, 0.14, 0.9))
			c.draw_rect(Rect2(q + Vector2(3, 8), Vector2(5, 18)), Color(1.0, 0.76, 0.34))
	)


# Kömürleşmiş iskele: yolun gerisinde, kor çatlaklı kirişler.
func _yanik_iskele(x: float, taban_y: float, w: float, h: float) -> void:
	_cizim(Vector2(x, taban_y), -3, func(c: Node2D) -> void:
		var kara := Color(0.15, 0.11, 0.11)
		for i in 3:
			var dx := 6.0 + (w - 12.0) * i / 2.0
			var boy := h * (0.72 + 0.28 * absf(sin(i * 2.1 + x)))
			c.draw_line(Vector2(dx, 0), Vector2(dx + 5.0 * sin(i + x), -boy), kara, 9.0)
			for j in 3:
				c.draw_rect(Rect2(dx - 2.0, -boy * (0.25 + 0.25 * j), 3.0, 9.0), Color(0.98, 0.42, 0.14, 0.85))
		c.draw_line(Vector2(0, -h * 0.40), Vector2(w, -h * 0.46), kara, 8.0)
		c.draw_line(Vector2(0, -h * 0.70), Vector2(w * 0.62, -h * 0.62), kara, 7.0)
		c.draw_line(Vector2(w * 0.08, -h * 0.40), Vector2(w * 0.48, 0), kara, 5.0)
		c.draw_line(Vector2(w * 0.2, -h * 0.415), Vector2(w * 0.7, -h * 0.445), Color(0.98, 0.46, 0.16, 0.7), 2.0)
	)
