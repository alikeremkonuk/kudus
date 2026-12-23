extends Area2D
# Babil bronz ciriti ("cirit") ve Yahuda okçusu oku ("ok") mermisi.

const Cizim = preload("res://scripts/hizli_cizim.gd")

const A = preload("res://scripts/ayarlar.gd")

const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const SAPLANMA_SURE := 0.6

var _hiz_vec: Vector2 = Vector2.RIGHT * 700.0
var _hasar: int = 20
var _hedef_grup: String = "dusman"
var _tip: String = "cirit"
var _yercekimi: float = 240.0
var _omur: float = 3.2
var _saplandi: bool = false
var _saplanma_t: float = 0.0
var _iz_noktalar: Array[Vector2] = []
var _olum_y: float = A.OLUM_Y


func _ready() -> void:
	# "seviye" grubundaki düğümde olum_y varsa (V0.3 derin bölgeler) o kullanılır; yoksa A.OLUM_Y.
	if is_inside_tree():
		var seviye := get_tree().get_first_node_in_group("seviye")
		if seviye != null:
			var v: Variant = seviye.get("olum_y")
			if v != null:
				_olum_y = float(v)


func kur(yon: Vector2, hasar: int, hedef_grup: String, hiz: float, tip: String = "cirit", yercekimi: float = 240.0) -> void:
	var n: Vector2 = yon.normalized() if yon.length_squared() > 0.0001 else Vector2.RIGHT
	_hiz_vec = n * hiz
	_hasar = hasar
	_hedef_grup = hedef_grup
	_tip = tip
	_yercekimi = yercekimi
	_saplandi = false
	_saplanma_t = 0.0
	_iz_noktalar.clear()
	rotation = _hiz_vec.angle()
	z_index = 16
	reset_physics_interpolation()
	queue_redraw()


func _physics_process(d: float) -> void:
	if _saplandi:
		_saplanma_t -= d
		modulate.a = clampf(_saplanma_t / SAPLANMA_SURE, 0.0, 1.0)
		if _saplanma_t <= 0.0:
			queue_free()
		return

	_iz_noktalar.append(global_position)
	if _iz_noktalar.size() > 7:
		_iz_noktalar.pop_front()

	_hiz_vec.y += _yercekimi * d
	global_position += _hiz_vec * d
	if _hiz_vec.length_squared() > 1.0:
		rotation = _hiz_vec.angle()

	queue_redraw()

	_omur -= d
	if _omur <= 0.0 or global_position.y > _olum_y + 240.0:
		queue_free()


func _on_body_entered(b: Node) -> void:
	_carpisma_isle(b)


func _on_area_entered(a: Area2D) -> void:
	_carpisma_isle(a)


func _carpisma_isle(b: Node) -> void:
	if _saplandi or b == null:
		return

	var hedef_mi: bool = b.is_in_group(_hedef_grup) or (_hedef_grup == "dusman" and b.is_in_group("yikilabilir"))
	if hedef_mi and b.has_method("hasar_al"):
		_saplandi = true
		set_deferred("monitoring", false)
		set_deferred("monitorable", false)
		var dir: Vector2 = _hiz_vec.normalized() if _hiz_vec.length_squared() > 0.01 else Vector2.RIGHT
		b.hasar_al(_hasar, global_position.x - dir.x * 8.0, _tip)
		var ef := _efekt()
		if ef != null and ef.has_method("kivilcim") and get_parent() != null:
			var renk := Color(1.0, 0.86, 0.42) if _tip == "cirit" else Color(1.0, 0.46, 0.20)
			ef.kivilcim(get_parent(), global_position, renk, 10, -dir)
		_ses_cal("vurus" if _tip == "cirit" else "cirit_saplan")
		queue_free()
		return

	if b is StaticBody2D or b is TileMapLayer or b is TileMap:
		_duvara_saplan()


func _duvara_saplan() -> void:
	_saplandi = true
	_saplanma_t = SAPLANMA_SURE
	_iz_noktalar.clear()
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var dir: Vector2 = _hiz_vec.normalized() if _hiz_vec.length_squared() > 0.01 else Vector2.RIGHT
	global_position += dir * 4.0
	var ef := _efekt()
	if ef != null and get_parent() != null:
		if ef.has_method("kivilcim"):
			var renk := Color(0.98, 0.80, 0.38) if _tip == "cirit" else Color(1.0, 0.54, 0.22)
			ef.kivilcim(get_parent(), global_position, renk, 7, -dir)
		if ef.has_method("toz"):
			ef.toz(get_parent(), global_position, 4)
	_ses_cal("cirit_saplan")
	queue_redraw()


func _draw() -> void:
	# Uçuş hareket izi
	if not _saplandi and _iz_noktalar.size() >= 2:
		var iz_renk := Color(0.98, 0.82, 0.36, 0.52) if _tip == "cirit" else Color(1.0, 0.44, 0.18, 0.54)
		var n: int = _iz_noktalar.size()
		for i in range(n - 1):
			var p0: Vector2 = to_local(_iz_noktalar[i])
			var p1: Vector2 = to_local(_iz_noktalar[i + 1])
			var oran: float = float(i + 1) / float(n)
			var c := Color(iz_renk.r, iz_renk.g, iz_renk.b, iz_renk.a * oran * oran)
			var kal: float = (4.6 if _tip == "cirit" else 3.4) * oran
			draw_line(p0, p1, c, kal, true)

	if _tip == "ok":
		_ciz_ok()
	else:
		_ciz_cirit()


func _ciz_cirit() -> void:
	# 44 px uzunluğunda Babil bronz ciriti (x = -22 .. +22)
	# Lapis-lazuli kuyruk tüyleri
	var ust_tuy := PackedVector2Array([
		Vector2(-22.0, -5.2),
		Vector2(-12.5, -4.4),
		Vector2(-10.5, -1.6),
		Vector2(-20.0, -1.6),
	])
	var alt_tuy := PackedVector2Array([
		Vector2(-22.0, 5.2),
		Vector2(-12.5, 4.4),
		Vector2(-10.5, 1.6),
		Vector2(-20.0, 1.6),
	])
	_ciz_poly(ust_tuy, Color(0.16, 0.36, 0.72), 1.4)
	_ciz_poly(alt_tuy, Color(0.12, 0.26, 0.54), 1.4)
	draw_line(Vector2(-20.5, -4.2), Vector2(-13.0, -3.6), Color(0.94, 0.78, 0.36), 1.2, true)

	# Sedir ağacı gövde
	var sap := PackedVector2Array([
		Vector2(-20.5, -1.8),
		Vector2(10.0, -1.6),
		Vector2(10.0, 1.6),
		Vector2(-20.5, 1.8),
	])
	_ciz_poly(sap, Color(0.56, 0.34, 0.18), 1.5)
	draw_line(Vector2(-19.5, -0.7), Vector2(9.0, -0.7), Color(0.76, 0.52, 0.30), 1.1, true)

	# Bronz bilezik sargıları
	draw_line(Vector2(7.5, -2.2), Vector2(7.5, 2.2), Color(0.94, 0.78, 0.36), 2.4, true)
	draw_line(Vector2(-11.0, -2.0), Vector2(-11.0, 2.0), Color(0.94, 0.78, 0.36), 1.8, true)

	# Yaprak biçimli Babil bronz mızrak başı
	var bas := PackedVector2Array([
		Vector2(9.0, -1.8),
		Vector2(13.5, -4.5),
		Vector2(22.5, 0.0),
		Vector2(13.5, 4.5),
		Vector2(9.0, 1.8),
	])
	_ciz_poly(bas, Color(0.78, 0.60, 0.30), 1.7)

	# Üst parıltılı keskin kenar ve parlak uç
	var parlak := PackedVector2Array([
		Vector2(10.0, -1.2),
		Vector2(13.8, -3.6),
		Vector2(21.4, -0.2),
		Vector2(12.2, 0.0),
	])
	draw_polygon(parlak, PackedColorArray([Color(0.98, 0.90, 0.62)]))
	if not _saplandi:
		Cizim.daire(self, Vector2(21.0, 0.0), 2.4, Color(1.0, 0.96, 0.80, 0.55))


func _ciz_ok() -> void:
	# 32 px Yahuda okçusu oku (x = -16 .. +16), kor-amber parlayan uç
	var ust_tuy := PackedVector2Array([
		Vector2(-16.0, -4.2),
		Vector2(-9.5, -3.5),
		Vector2(-8.0, -1.2),
		Vector2(-14.5, -1.2),
	])
	var alt_tuy := PackedVector2Array([
		Vector2(-16.0, 4.2),
		Vector2(-9.5, 3.5),
		Vector2(-8.0, 1.2),
		Vector2(-14.5, 1.2),
	])
	_ciz_poly(ust_tuy, Color(0.78, 0.24, 0.16), 1.3)
	_ciz_poly(alt_tuy, Color(0.56, 0.16, 0.12), 1.3)

	# Koyu ahşap ok şaftı
	var sap := PackedVector2Array([
		Vector2(-15.0, -1.3),
		Vector2(8.5, -1.2),
		Vector2(8.5, 1.2),
		Vector2(-15.0, 1.3),
	])
	_ciz_poly(sap, Color(0.30, 0.20, 0.14), 1.4)

	# Dikenli demir/kor ok başı
	var bas := PackedVector2Array([
		Vector2(6.5, -4.0),
		Vector2(16.0, 0.0),
		Vector2(6.5, 4.0),
		Vector2(8.6, 0.0),
	])
	_ciz_poly(bas, Color(0.88, 0.36, 0.16), 1.6)

	# Parlayan amber-kızıl kor uç (yüksek okunabilirlik için)
	if not _saplandi:
		Cizim.daire(self, Vector2(14.5, 0.0), 5.2, Color(1.0, 0.42, 0.14, 0.35))
		Cizim.daire(self, Vector2(14.8, 0.0), 2.7, Color(1.0, 0.88, 0.48, 0.90))
	else:
		Cizim.daire(self, Vector2(14.5, 0.0), 2.0, Color(1.0, 0.56, 0.20, 0.65))


func _ciz_poly(pts: PackedVector2Array, dolgu: Color, kalinlik: float) -> void:
	if pts.size() < 3:
		return
	Cizim.dolgu(self, pts, dolgu)
	Cizim.kontur(self, pts, MUREKKEP, kalinlik)


func _efekt() -> Node:
	return get_node_or_null("/root/EfektYoneticisi")


func _ses_cal(ad: String) -> void:
	var s := get_node_or_null("/root/SesYoneticisi")
	if s != null and s.has_method("cal"):
		s.cal(ad)
