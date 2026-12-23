extends Area2D
# Babil şifa ikmali — altın-zümrüt parıltılı incir/iksir kesesi.
# Doğuşta hafifçe seker, havada yumuşakça salınır; yaralı oyuncu değdiğinde iyileştirir.

const Cizim = preload("res://scripts/hizli_cizim.gd")

const A = preload("res://scripts/ayarlar.gd")

const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const ALTIN := Color(0.96, 0.82, 0.38)
const ALTIN_ACIK := Color(1.0, 0.96, 0.78)
const ZUMRUT := Color(0.28, 0.78, 0.48)
const ZUMRUT_ACIK := Color(0.56, 0.96, 0.68)
const KESE_ANA := Color(0.76, 0.56, 0.34)
const KESE_KOYU := Color(0.52, 0.36, 0.20)

var _zaman: float = 0.0
var _taban_y: float = 0.0
var _zipla_y: float = 0.0
var _vy: float = -205.0
var _vx: float = 0.0
var _sekti: int = 0
var _toplandi: bool = false
var _dolu_parlama: float = 0.0

func _ready() -> void:
	add_to_group("toplanabilir")
	_taban_y = global_position.y
	_vx = randf_range(-42.0, 42.0)

func _physics_process(d: float) -> void:
	if _toplandi:
		return
	_zaman += d
	_dolu_parlama = maxf(_dolu_parlama - d, 0.0)

	# Doğuş sıçraması & yumuşak yere oturma
	if _sekti < 2:
		_vy += 760.0 * d
		_zipla_y += _vy * d
		global_position.x += _vx * d
		_vx = move_toward(_vx, 0.0, 90.0 * d)
		if _zipla_y >= 0.0:
			_zipla_y = 0.0
			_sekti += 1
			if _sekti == 1:
				_vy = -95.0
			else:
				_vy = 0.0
				_vx = 0.0
		global_position.y = _taban_y + _zipla_y
	else:
		global_position.y = _taban_y + sin(_zaman * 3.8) * 4.5

	# Oyuncu teması kontrolü (sürekli kontrol sayesinde her durumda yakalar)
	if _zaman >= 0.12:
		for b in get_overlapping_bodies():
			if b != null and b.is_in_group("oyuncu"):
				_oyuncu_temasi(b)
				break

	if get_viewport_rect().grow(60.0).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()

func _oyuncu_temasi(b: Node) -> void:
	if _toplandi or not b.has_method("iyiles"):
		return
	var sonuc: Variant = b.iyiles(A.IYILESME_MIKTARI)
	if sonuc is bool and not sonuc:
		# Can zaten tam — israf etme, yumuşak parıltı göster
		_dolu_parlama = 0.35
		return

	_toplandi = true
	if get_parent() != null:
		EfektYoneticisi.kivilcim(get_parent(), global_position, ALTIN, 10)
		EfektYoneticisi.kivilcim(get_parent(), global_position, ZUMRUT_ACIK, 6)
	queue_free()

func _draw() -> void:
	var nabiz := 0.5 + 0.5 * sin(_zaman * 5.0)
	var ekstra := 1.0 + _dolu_parlama * 0.6

	# Alt zemin yansıması
	var golge_y := 18.0 - _zipla_y * 0.35
	Cizim.daire(self, Vector2(0.0, golge_y), 9.0, Color(0.08, 0.05, 0.04, 0.28))

	# Sıcak altın-zümrüt parlayan hale
	Cizim.daire(self, Vector2.ZERO, (22.0 + nabiz * 4.5) * ekstra, Color(ALTIN.r, ALTIN.g, ALTIN.b, 0.16 + nabiz * 0.10))
	Cizim.daire(self, Vector2.ZERO, (15.0 + nabiz * 2.5) * ekstra, Color(ZUMRUT.r, ZUMRUT.g, ZUMRUT.b, 0.24 + nabiz * 0.14))
	draw_arc(Vector2.ZERO, (18.5 + nabiz * 3.0) * ekstra, 0.0, TAU, 22, Color(ALTIN_ACIK.r, ALTIN_ACIK.g, ALTIN_ACIK.b, 0.45 + nabiz * 0.3), 1.6, true)

	# Yörüngede dönen küçük altın ışık tozları
	for i in range(3):
		var a := _zaman * 2.6 + float(i) * (TAU / 3.0)
		var p := Vector2(cos(a) * 16.0, sin(a) * 12.0)
		Cizim.daire(self, p, 2.2, ALTIN_ACIK * Color(1, 1, 1, 0.85))

	# Dokuma Babil şifa kesesi (el çizimi, koyu mürekkep konturlu)
	var kese := PackedVector2Array([
		Vector2(-4.5, -10.0),
		Vector2(4.5, -10.0),
		Vector2(3.2, -5.5),
		Vector2(10.5, 1.5),
		Vector2(9.0, 10.0),
		Vector2(0.0, 12.5),
		Vector2(-9.0, 10.0),
		Vector2(-10.5, 1.5),
		Vector2(-3.2, -5.5),
	])
	draw_colored_polygon(kese, KESE_ANA)
	# Gölge yan yüzey
	var golge_kat := PackedVector2Array([
		Vector2(-3.2, -5.5),
		Vector2(-10.5, 1.5),
		Vector2(-9.0, 10.0),
		Vector2(-1.0, 12.0),
		Vector2(-2.0, -4.0),
	])
	draw_colored_polygon(golge_kat, KESE_KOYU * Color(1, 1, 1, 0.65))
	# Kese bağ ipi (altın)
	draw_line(Vector2(-4.2, -5.5), Vector2(4.2, -5.5), ALTIN, 3.2, true)
	draw_line(Vector2(-4.2, -5.5), Vector2(4.2, -5.5), ALTIN_ACIK, 1.2, true)
	# Koyu mürekkep dış kontur
	var kapali := PackedVector2Array(kese)
	kapali.append(kese[0])
	draw_polyline(kapali, MUREKKEP, 2.0, true)

	# Kese üzerinde parlayan zümrüt şifa yaprağı & artı nişanı
	Cizim.daire(self, Vector2(0.0, 3.2), 5.6, MUREKKEP)
	Cizim.daire(self, Vector2(0.0, 3.2), 4.4, ZUMRUT)
	draw_line(Vector2(-2.6, 3.2), Vector2(2.6, 3.2), ALTIN_ACIK, 2.0, true)
	draw_line(Vector2(0.0, 0.6), Vector2(0.0, 5.8), ALTIN_ACIK, 2.0, true)

	# Üst küçük parıltı damlası
	Cizim.daire(self, Vector2(3.5, -1.5), 1.6, ALTIN_ACIK)
