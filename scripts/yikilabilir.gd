extends StaticBody2D
# Yıkılabilir savaş dekorları: Babil kil anforası, sedir ikmal sandığı, kazıklı kuşatma barikatı.
# Oyuncu içinden yürüyebilir (collision_layer = 8, mask = 0), yakın vuruş ve cirit rahatça kırar.

const Cizim = preload("res://scripts/hizli_cizim.gd")

const A = preload("res://scripts/ayarlar.gd")
const CAN_ESYA = preload("res://scenes/can_esya.tscn")

enum Cesit { ANFORA, SANDIK, BARIKAT }

const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const KIL_ANA := Color(0.73, 0.37, 0.22)
const KIL_ACIK := Color(0.88, 0.54, 0.34)
const KIL_KOYU := Color(0.46, 0.21, 0.12)
const AHSAP_ANA := Color(0.48, 0.30, 0.17)
const AHSAP_ACIK := Color(0.64, 0.43, 0.25)
const AHSAP_KOYU := Color(0.30, 0.18, 0.10)
const TUNC := Color(0.76, 0.59, 0.30)
const KREM := Color(0.86, 0.77, 0.60)
const LACIVERT := Color(0.20, 0.38, 0.68)

@export var cesit: int = Cesit.ANFORA
@export var can_dusur: bool = false

var can: int = 1
var azami_can: int = 1

var _kirildi: bool = false
var _sars_t: float = 0.0
var _sars_yon: float = 1.0
var _parlama_t: float = 0.0


func _ready() -> void:
	add_to_group("yikilabilir")
	azami_can = 1 if cesit == Cesit.ANFORA else 2
	can = azami_can
	if can_dusur:
		add_child(_Parilti.new())
	set_process(false)

func _process(d: float) -> void:
	if _sars_t > 0.0:
		_sars_t = maxf(_sars_t - d, 0.0)
	if _parlama_t > 0.0:
		_parlama_t = maxf(_parlama_t - d, 0.0)
	queue_redraw()
	if _sars_t <= 0.0 and _parlama_t <= 0.0:
		set_process(false)

func hasar_al(miktar: int, kaynak_x: float = 0.0, tip_etiket: String = "yakin") -> bool:
	if _kirildi or miktar <= 0:
		return false

	var itme_yon := 1.0 if global_position.x >= kaynak_x else -1.0
	var dusen := 2 if tip_etiket == "agir" else 1
	can = maxi(can - dusen, 0)

	if can > 0:
		# İlk darbede sarsılır ve çatlar
		_sars_t = 0.22
		set_process(true)
		_sars_yon = itme_yon
		_parlama_t = 0.10
		SesYoneticisi.cal("anfora_kiril")
		if get_parent() != null:
			var parca_renk := KIL_ANA if cesit == Cesit.ANFORA else AHSAP_ACIK
			EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -4.0), parca_renk, 6, Vector2(itme_yon, -0.4))
			EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 22.0), 4)
		queue_redraw()
		return true

	# Parçalanma!
	_kirildi = true
	collision_layer = 0
	var sekil := get_node_or_null("CarpismaSekli") as CollisionShape2D
	if sekil != null:
		sekil.set_deferred("disabled", true)

	SesYoneticisi.cal("anfora_kiril")
	EfektYoneticisi.kamera_sars(3.5, 0.10)

	if get_parent() != null:
		var parca_efekt := _KirikParcalar.new()
		parca_efekt.global_position = global_position
		parca_efekt.z_index = 12
		parca_efekt.kur(cesit, itme_yon)
		get_parent().add_child(parca_efekt)

		var k_renk := KIL_ACIK if cesit == Cesit.ANFORA else AHSAP_ACIK
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 18.0), 7)
		EfektYoneticisi.kivilcim(get_parent(), global_position, k_renk, 8, Vector2(itme_yon, -0.45))

		if _can_dusurmeli_mi():
			var esya = CAN_ESYA.instantiate()
			esya.global_position = global_position + Vector2(0.0, 4.0)
			get_parent().call_deferred("add_child", esya)

	queue_free()
	return true

func _can_dusurmeli_mi() -> bool:
	if can_dusur:
		return true
	var oyuncular := get_tree().get_nodes_in_group("oyuncu")
	if oyuncular.size() > 0:
		var o := oyuncular[0]
		var o_can: Variant = o.get("can")
		if o_can != null and int(o_can) < 85:
			return randf() < 0.35
	return false

func _draw() -> void:
	var sars_x := sin(_sars_t * 68.0) * 4.5 * (_sars_t / 0.22) * _sars_yon if _sars_t > 0.0 else 0.0
	var sars_aci := sin(_sars_t * 52.0) * 0.09 * (_sars_t / 0.22) * _sars_yon if _sars_t > 0.0 else 0.0
	var hasarli := can < azami_can

	# Zemin temas gölgesi (taban y = +24)
	_ciz_elips(Vector2(0.0, 24.5), Vector2(19.0 if cesit == Cesit.ANFORA else 23.0, 5.0), Color(0.08, 0.05, 0.04, 0.34))

	draw_set_transform(Vector2(sars_x, 24.0), sars_aci, Vector2.ONE)
	match cesit:
		Cesit.ANFORA:
			_ciz_anfora(hasarli)
		Cesit.SANDIK:
			_ciz_sandik(hasarli)
		Cesit.BARIKAT:
			_ciz_barikat(hasarli)

	# İlk vuruş kısa sıcak parlaması
	if _parlama_t > 0.0:
		var a := (_parlama_t / 0.10) * 0.45
		draw_rect(Rect2(-20.0, -46.0, 40.0, 46.0), Color(1.0, 0.96, 0.82, a))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _ciz_anfora(hasarli: bool) -> void:
	# İki kıvrık kulp
	draw_arc(Vector2(-10.5, -31.0), 6.2, PI * 0.45, PI * 1.65, 10, MUREKKEP, 5.2, true)
	draw_arc(Vector2(-10.5, -31.0), 6.2, PI * 0.45, PI * 1.65, 10, KIL_KOYU, 2.6, true)
	draw_arc(Vector2(10.5, -31.0), 6.2, -PI * 0.65, PI * 0.55, 10, MUREKKEP, 5.2, true)
	draw_arc(Vector2(10.5, -31.0), 6.2, -PI * 0.65, PI * 0.55, 10, KIL_ANA, 2.6, true)

	# Terakota gövde silueti (ayak y = 0, ağız y = -45)
	var govde := PackedVector2Array([
		Vector2(-7.5, 0.0),
		Vector2(7.5, 0.0),
		Vector2(11.0, -8.0),
		Vector2(15.5, -19.0),
		Vector2(14.0, -29.0),
		Vector2(6.2, -36.5),
		Vector2(7.0, -42.5),
		Vector2(9.2, -45.5),
		Vector2(-9.2, -45.5),
		Vector2(-7.0, -42.5),
		Vector2(-6.2, -36.5),
		Vector2(-14.0, -29.0),
		Vector2(-15.5, -19.0),
		Vector2(-11.0, -8.0),
	])
	draw_colored_polygon(govde, KIL_ANA)

	# Sıcak sol-üst gün batımı ışığı ve sağ-alt gölge
	var isik := PackedVector2Array([
		Vector2(-12.5, -19.0),
		Vector2(-11.0, -27.5),
		Vector2(-2.0, -33.0),
		Vector2(0.0, -8.0),
		Vector2(-8.5, -9.0),
	])
	draw_colored_polygon(isik, KIL_ACIK * Color(1, 1, 1, 0.55))
	var golge := PackedVector2Array([
		Vector2(5.0, -33.0),
		Vector2(13.0, -27.0),
		Vector2(14.5, -19.0),
		Vector2(10.0, -8.0),
		Vector2(6.5, -1.0),
		Vector2(2.0, -1.0),
	])
	draw_colored_polygon(golge, KIL_KOYU * Color(1, 1, 1, 0.55))

	# Babil krem & lacivert geometrik şerit süslemesi
	draw_line(Vector2(-14.2, -23.0), Vector2(14.2, -23.0), LACIVERT, 4.4, true)
	draw_line(Vector2(-14.6, -20.5), Vector2(14.6, -20.5), KREM, 1.8, true)
	draw_line(Vector2(-13.8, -25.5), Vector2(13.8, -25.5), KREM, 1.6, true)
	# Ağız dudağı
	draw_line(Vector2(-9.0, -44.5), Vector2(9.0, -44.5), KIL_ACIK, 2.2, true)
	_ciz_kontur(govde, MUREKKEP, 2.2)

	if hasarli:
		draw_line(Vector2(-3.0, -33.0), Vector2(2.0, -22.0), MUREKKEP, 2.0, true)
		draw_line(Vector2(2.0, -22.0), Vector2(-2.0, -11.0), MUREKKEP, 1.8, true)

func _ciz_sandik(hasarli: bool) -> void:
	# Sedir ikmal sandığı (42x44)
	var kutu := Rect2(-21.0, -44.0, 42.0, 44.0)
	draw_rect(kutu, AHSAP_ANA)
	# Yatay tahta aralıkları ve doku vurgusu
	for i in range(1, 4):
		var y := -float(i) * 11.0
		draw_line(Vector2(-20.0, y), Vector2(20.0, y), AHSAP_KOYU, 2.0)
		draw_line(Vector2(-19.0, y + 1.8), Vector2(19.0, y + 1.8), AHSAP_ACIK * Color(1, 1, 1, 0.45), 1.4)

	# Çapraz destek tahtası
	var capraz := PackedVector2Array([
		Vector2(-17.0, -40.0),
		Vector2(-11.0, -40.0),
		Vector2(17.0, -4.0),
		Vector2(11.0, -4.0),
	])
	draw_colored_polygon(capraz, AHSAP_ACIK)
	_ciz_kontur(capraz, MUREKKEP, 1.8)

	# Dış ahşap çerçeve çıtaları
	draw_rect(Rect2(-21.0, -44.0, 42.0, 6.0), AHSAP_ACIK)
	draw_rect(Rect2(-21.0, -6.0, 42.0, 6.0), AHSAP_KOYU)
	draw_rect(Rect2(-21.0, -44.0, 6.0, 44.0), AHSAP_ANA)
	draw_rect(Rect2(15.0, -44.0, 6.0, 44.0), AHSAP_KOYU)

	# Dövme tunç köşe kuşakları & perçinler
	var koseler := [
		Rect2(-21.5, -44.5, 9.0, 7.0),
		Rect2(12.5, -44.5, 9.0, 7.0),
		Rect2(-21.5, -7.0, 9.0, 7.5),
		Rect2(12.5, -7.0, 9.0, 7.5),
	]
	for k in koseler:
		draw_rect(k, TUNC)
		draw_rect(k, MUREKKEP, false, 1.6)
		draw_circle(k.get_center(), 1.5, MUREKKEP)

	# Ana koyu mürekkep kontur
	draw_rect(kutu, MUREKKEP, false, 2.4)

	if hasarli:
		# İlk darbeden sonra belirgin yarık & kıymık çizgileri
		draw_line(Vector2(-12.0, -34.0), Vector2(0.0, -21.0), MUREKKEP, 2.5, true)
		draw_line(Vector2(0.0, -21.0), Vector2(10.0, -14.0), MUREKKEP, 2.2, true)
		draw_line(Vector2(0.0, -21.0), Vector2(-6.0, -9.0), MUREKKEP, 1.8, true)

func _ciz_barikat(hasarli: bool) -> void:
	# Taban kum çuvalları
	_ciz_elips(Vector2(-10.0, -5.5), Vector2(12.0, 6.5), Color(0.68, 0.56, 0.39))
	_ciz_elips(Vector2(10.0, -5.5), Vector2(12.0, 6.5), Color(0.58, 0.47, 0.32))
	draw_arc(Vector2(-10.0, -5.5), 11.5, PI, TAU, 12, MUREKKEP, 1.8, true)
	draw_arc(Vector2(10.0, -5.5), 11.5, PI, TAU, 12, MUREKKEP, 1.8, true)

	# Çapraz sivri kuşatma kazıkları
	_ciz_kazik(Vector2(-16.0, -1.0), Vector2(14.0, -47.0), AHSAP_KOYU)
	_ciz_kazik(Vector2(16.0, -1.0), Vector2(-14.0, -47.0), AHSAP_ANA)
	_ciz_kazik(Vector2(0.0, -1.0), Vector2(3.0, -50.0), AHSAP_ACIK)

	# Yatay bağlantı kalası
	var kalas := Rect2(-22.0, -25.0, 44.0, 9.0)
	draw_rect(kalas, AHSAP_ANA)
	draw_line(Vector2(-21.0, -23.0), Vector2(21.0, -23.0), AHSAP_ACIK, 2.0)
	draw_rect(kalas, MUREKKEP, false, 2.2)

	# Kendir halat sargıları
	for rx in [-10.0, 0.0, 10.0]:
		draw_line(Vector2(rx - 3.5, -26.5), Vector2(rx + 3.5, -14.5), MUREKKEP, 4.4, true)
		draw_line(Vector2(rx - 3.5, -26.5), Vector2(rx + 3.5, -14.5), KREM, 2.2, true)
		draw_line(Vector2(rx + 3.5, -26.5), Vector2(rx - 3.5, -14.5), MUREKKEP, 4.0, true)
		draw_line(Vector2(rx + 3.5, -26.5), Vector2(rx - 3.5, -14.5), KREM, 2.0, true)

	if hasarli:
		draw_line(Vector2(-7.0, -25.0), Vector2(-2.0, -16.0), MUREKKEP, 2.4, true)
		draw_line(Vector2(8.0, -38.0), Vector2(12.0, -30.0), MUREKKEP, 2.2, true)

func _ciz_kazik(alt: Vector2, ust: Vector2, renk: Color) -> void:
	var yon := (ust - alt).normalized()
	var dik := Vector2(-yon.y, yon.x)
	var uc_bas := ust - yon * 11.0
	var govde := PackedVector2Array([
		alt - dik * 4.0,
		alt + dik * 4.0,
		uc_bas + dik * 3.8,
		ust,
		uc_bas - dik * 3.8,
	])
	draw_colored_polygon(govde, renk)
	# Yontulmuş açık ahşap sivri uç
	var sivri := PackedVector2Array([uc_bas - dik * 3.6, uc_bas + dik * 3.6, ust])
	draw_colored_polygon(sivri, KREM * Color(0.95, 0.88, 0.72))
	_ciz_kontur(govde, MUREKKEP, 2.0)

func _ciz_kontur(poly: PackedVector2Array, renk: Color, kalin: float) -> void:
	var kapali := PackedVector2Array(poly)
	kapali.append(poly[0])
	draw_polyline(kapali, renk, kalin, true)

func _ciz_elips(merkez: Vector2, yari: Vector2, renk: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a := (float(i) / 16.0) * TAU
		pts.append(merkez + Vector2(cos(a) * yari.x, sin(a) * yari.y))
	draw_colored_polygon(pts, renk)

# ==============================================================================
# Savrulan Terakota / Sedir Ahşap Kırık Parçacıkları
# ==============================================================================
class _KirikParcalar extends Node2D:
	var _parcalar: Array[Dictionary] = []

	func kur(cesit_tip: int, itme_yon: float) -> void:
		var renkler: Array[Color]
		if cesit_tip == Cesit.ANFORA:
			renkler = [KIL_ANA, KIL_ACIK, KIL_KOYU, LACIVERT]
		else:
			renkler = [AHSAP_ANA, AHSAP_ACIK, AHSAP_KOYU, TUNC]
		for i in range(11):
			var sure := randf_range(0.42, 0.72)
			var vx := itme_yon * randf_range(50.0, 220.0) + randf_range(-90.0, 90.0)
			var vy := randf_range(-290.0, -110.0)
			_parcalar.append({
				"pos": Vector2(randf_range(-14.0, 14.0), randf_range(-16.0, 14.0)),
				"vel": Vector2(vx, vy),
				"aci": randf_range(0.0, TAU),
				"vaci": randf_range(-12.0, 12.0),
				"w": randf_range(4.5, 9.5),
				"h": randf_range(3.0, 6.5),
				"renk": renkler[i % renkler.size()],
				"t": sure,
				"toplam": sure,
			})

	func _process(d: float) -> void:
		var canli := 0
		for p in _parcalar:
			var t := float(p["t"]) - d
			p["t"] = t
			if t <= 0.0:
				continue
			canli += 1
			var vel: Vector2 = p["vel"]
			vel.y += 880.0 * d
			var pos: Vector2 = (p["pos"] as Vector2) + vel * d
			# Taban seviyesinde hafif sekme (y = 22)
			if pos.y > 22.0:
				pos.y = 22.0
				vel.y = -vel.y * 0.34
				vel.x *= 0.65
			p["pos"] = pos
			p["vel"] = vel
			p["aci"] = float(p["aci"]) + float(p["vaci"]) * d
		queue_redraw()
		if canli == 0:
			queue_free()

	func _draw() -> void:
		for p in _parcalar:
			var t := float(p["t"])
			if t <= 0.0:
				continue
			var oran := clampf(t / float(p["toplam"]), 0.0, 1.0)
			var a := clampf(oran * 1.6, 0.0, 1.0)
			var pos: Vector2 = p["pos"]
			var aci := float(p["aci"])
			var w := float(p["w"])
			var h := float(p["h"])
			var c: Color = p["renk"]
			c.a = a
			var d1 := Vector2.from_angle(aci)
			var d2 := Vector2(-d1.y, d1.x)
			var poly := PackedVector2Array([
				pos + d1 * w + d2 * (h * 0.5),
				pos - d1 * (w * 0.7) + d2 * h,
				pos - d1 * w - d2 * (h * 0.6),
				pos + d1 * (w * 0.5) - d2 * h,
			])
			draw_primitive(poly, PackedColorArray([c]), PackedVector2Array())
			Cizim.kontur(self, poly, Color(0.10, 0.07, 0.06, a), 1.4)

# Şifa ipucunun değişmesi anforanın tamamını tekrar çizdirmesin.
class _Parilti extends Node2D:
	var _zaman := 0.0

	func _process(d: float) -> void:
		_zaman += d
		if get_viewport_rect().grow(32.0).has_point(get_global_transform_with_canvas().origin):
			queue_redraw()

	func _draw() -> void:
		var p := 0.5 + 0.5 * sin(_zaman * 4.4)
		var merkez := Vector2(6.0, -14.0)
		var r := 4.0 + p * 3.5
		var renk := Color(1.0, 0.93, 0.62, 0.55 + p * 0.4)
		draw_line(merkez - Vector2.RIGHT * r, merkez + Vector2.RIGHT * r, renk, 1.6, true)
		draw_line(merkez - Vector2.DOWN * r, merkez + Vector2.DOWN * r, renk, 1.6, true)
