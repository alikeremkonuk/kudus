extends Area2D
# Kudüs — Babil Demo V0.2: Anıtsal kireçtaşı Kudüs Dış Sur Kapısı (bölüm çıkışı).

const A = preload("res://scripts/ayarlar.gd")
const DOKU_TAS = preload("res://assets/gorsel/doku_tas.png")
const DOKU_AHSAP = preload("res://assets/gorsel/doku_ahsap.png")
const ATES_SHADER = preload("res://assets/shader/ates_parilti.gdshader")

signal girildi

var kilitli: bool = true

var _tetiklendi: bool = false
var _zaman: float = 0.0
var _ic_fon: Polygon2D
var _sol_kanat: Node2D
var _sag_kanat: Node2D
var _kilit_demir: Node2D
var _isik_grubu: Node2D
var _parilti: ColorRect
var _toz: CPUParticles2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = A.KATMAN_OYUNCU
	_gorsel_kur()
	_durum_uygula(false)
	body_entered.connect(_on_body_entered)


func _on_body_entered(b: Node) -> void:
	if kilitli or _tetiklendi:
		return
	if b.is_in_group("oyuncu"):
		_tetiklendi = true
		girildi.emit()


func kilidi_ac() -> void:
	if not kilitli:
		return
	kilitli = false
	_durum_uygula(true)
	for b in get_overlapping_bodies():
		if b.is_in_group("oyuncu") and not _tetiklendi:
			_tetiklendi = true
			girildi.emit()
			break


func _process(delta: float) -> void:
	if kilitli or _isik_grubu == null:
		return
	_zaman += delta
	_isik_grubu.modulate.a = 0.84 + 0.16 * sin(_zaman * 2.8)


func _durum_uygula(animasyonlu: bool) -> void:
	if _sol_kanat == null:
		return
	if kilitli:
		_ic_fon.color = Color(0.08, 0.06, 0.07, 1.0)
		_sol_kanat.scale.x = 1.0
		_sag_kanat.scale.x = 1.0
		_sol_kanat.modulate = Color(0.76, 0.72, 0.68)
		_sag_kanat.modulate = Color(0.76, 0.72, 0.68)
		_kilit_demir.visible = true
		_kilit_demir.modulate.a = 1.0
		_kilit_demir.position.y = 0.0
		_isik_grubu.visible = false
		_parilti.visible = false
		_toz.emitting = false
	else:
		_isik_grubu.visible = true
		_parilti.visible = true
		_toz.emitting = true
		if animasyonlu:
			var tw := create_tween().set_parallel(true)
			tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(_kilit_demir, "position:y", 18.0, 0.35)
			tw.tween_property(_kilit_demir, "modulate:a", 0.0, 0.35)
			tw.tween_property(_ic_fon, "color", Color(1.0, 0.86, 0.48, 1.0), 0.75)
			tw.tween_property(_sol_kanat, "scale:x", 0.16, 0.85)
			tw.tween_property(_sag_kanat, "scale:x", 0.16, 0.85)
			tw.tween_property(_sol_kanat, "modulate", Color(0.55, 0.46, 0.38), 0.85)
			tw.tween_property(_sag_kanat, "modulate", Color(0.55, 0.46, 0.38), 0.85)
			tw.chain().tween_callback(func() -> void: _kilit_demir.visible = false)
		else:
			_kilit_demir.visible = false
			_ic_fon.color = Color(1.0, 0.86, 0.48, 1.0)
			_sol_kanat.scale.x = 0.16
			_sag_kanat.scale.x = 0.16
			_sol_kanat.modulate = Color(0.55, 0.46, 0.38)
			_sag_kanat.modulate = Color(0.55, 0.46, 0.38)


func _gorsel_kur() -> void:
	for eski_ad in ["Sol", "Sag", "Kemer", "Isik"]:
		var eski := get_node_or_null(eski_ad)
		if eski != null:
			eski.queue_free()

	var kok := Node2D.new()
	kok.name = "Gorsel"
	kok.z_index = -2
	add_child(kok)

	# 1) Altın gün batımı parlama halesi (açılınca görünür)
	_parilti = ColorRect.new()
	_parilti.position = Vector2(-150.0, -230.0)
	_parilti.size = Vector2(300.0, 300.0)
	_parilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ATES_SHADER
	mat.set_shader_parameter("tint", Color(1.0, 0.82, 0.36, 0.45))
	mat.set_shader_parameter("hiz", 2.4)
	_parilti.material = mat
	_parilti.visible = false
	kok.add_child(_parilti)

	# 2) Kemer iç açıklığı (kapı arkası fonu)
	var ic_pts := _kemer_ic_noktalari(36.0, 88.0, 124.0)
	_ic_fon = Polygon2D.new()
	_ic_fon.polygon = ic_pts
	_ic_fon.color = Color(0.08, 0.06, 0.07, 1.0)
	kok.add_child(_ic_fon)

	# 3) Açılınca beliren altın gün batımı ışık huzmeleri
	_isik_grubu = Node2D.new()
	_isik_grubu.visible = false
	kok.add_child(_isik_grubu)

	var ic_parlak := Polygon2D.new()
	ic_parlak.polygon = PackedVector2Array([
		Vector2(-32, 0), Vector2(32, 0), Vector2(26, -92), Vector2(0, -118), Vector2(-26, -92)
	])
	ic_parlak.color = Color(1.0, 0.96, 0.78, 0.72)
	_isik_grubu.add_child(ic_parlak)

	for huzme_pts in [
		PackedVector2Array([Vector2(-24, -108), Vector2(8, -112), Vector2(-46, 0), Vector2(-78, 0)]),
		PackedVector2Array([Vector2(-6, -116), Vector2(22, -104), Vector2(-10, 0), Vector2(-42, 0)]),
		PackedVector2Array([Vector2(10, -102), Vector2(30, -86), Vector2(24, 0), Vector2(-2, 0)]),
	]:
		var h := Polygon2D.new()
		h.polygon = huzme_pts
		h.color = Color(1.0, 0.84, 0.42, 0.22)
		_isik_grubu.add_child(h)

	# 4) İki kanatlı sedir ahşap kapılar (doku_ahsap.png + demir kuşaklar)
	_sol_kanat = _kapi_kanadi(-36.0, 1.0)
	_sag_kanat = _kapi_kanadi(36.0, -1.0)
	kok.add_child(_sol_kanat)
	kok.add_child(_sag_kanat)

	# 5) Anıtsal kireçtaşı kemer çerçevesi (116px genişlik x 160px yükseklik)
	# Sol ve sağ ana payandalar
	_tas_poligon(kok, PackedVector2Array([
		Vector2(-58, 0), Vector2(-36, 0), Vector2(-36, -160), Vector2(-58, -160)
	]), Color(0.95, 0.90, 0.83))
	_tas_poligon(kok, PackedVector2Array([
		Vector2(36, 0), Vector2(58, 0), Vector2(58, -160), Vector2(36, -160)
	]), Color(0.93, 0.88, 0.81))

	# Üst kemer alınlığı (kemer üstünü tam kapatan taş gövde)
	var alinlik := PackedVector2Array([
		Vector2(-58, -160), Vector2(58, -160),
		Vector2(58, -88), Vector2(36, -88),
	])
	# Kemer eğrisi (sağdan sola)
	var adim := 12
	for i in range(adim + 1):
		var aci := float(i) / float(adim) * PI
		var px := cos(aci) * 36.0
		var py := -88.0 - sin(aci) * 36.0
		alinlik.append(Vector2(px, py))
	alinlik.append(Vector2(-36, -88))
	alinlik.append(Vector2(-58, -88))
	_tas_poligon(kok, alinlik, Color(0.97, 0.92, 0.85))

	# Kemer kaburgaları (kilit taşı + radyal taş dilimleri)
	var kemer_ic := PackedVector2Array()
	var kemer_dis := PackedVector2Array()
	for i in range(adim + 1):
		var aci := PI - float(i) / float(adim) * PI
		kemer_ic.append(Vector2(cos(aci) * 36.0, -88.0 - sin(aci) * 36.0))
		kemer_dis.append(Vector2(cos(aci) * 48.0, -88.0 - sin(aci) * 48.0))
	var kaburga := kemer_ic.duplicate()
	for i in range(adim, -1, -1):
		kaburga.append(kemer_dis[i])
	var kaburga_poly := Polygon2D.new()
	kaburga_poly.polygon = kaburga
	kaburga_poly.texture = DOKU_TAS
	kaburga_poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	kaburga_poly.texture_scale = Vector2(1.5, 1.5)
	kaburga_poly.color = Color(1.0, 0.94, 0.84)
	kok.add_child(kaburga_poly)
	_cizgi(kok, kemer_ic, 2.5, A.RENK_MUREKKEP)
	_cizgi(kok, kemer_dis, 2.0, A.RENK_MUREKKEP)

	# Radyal taş derzleri + üst kilit taşı
	for i in range(1, adim):
		if i % 2 == 0:
			var l := Line2D.new()
			l.points = PackedVector2Array([kemer_ic[i], kemer_dis[i]])
			l.width = 1.6
			l.default_color = Color(0.16, 0.12, 0.10, 0.82)
			kok.add_child(l)
	var kilit_tasi := Polygon2D.new()
	kilit_tasi.polygon = PackedVector2Array([
		Vector2(-7, -123), Vector2(7, -123), Vector2(10, -141), Vector2(-10, -141)
	])
	kilit_tasi.color = Color(0.95, 0.85, 0.66)
	kok.add_child(kilit_tasi)
	_cizgi_kapali(kok, kilit_tasi.polygon, 2.0, A.RENK_MUREKKEP)

	# Üst korniş ve Kudüs sur mazgalları
	_tas_poligon(kok, PackedVector2Array([
		Vector2(-62, -154), Vector2(62, -154), Vector2(62, -162), Vector2(-62, -162)
	]), Color(1.0, 0.95, 0.86))
	for mx in [-56.0, -24.0, 8.0, 40.0]:
		_tas_poligon(kok, PackedVector2Array([
			Vector2(mx, -162), Vector2(mx + 16.0, -162),
			Vector2(mx + 16.0, -174), Vector2(mx, -174),
		]), Color(0.96, 0.90, 0.81))

	# Alt taş kaide pabuçları
	for px in [-61.0, 35.0]:
		_tas_poligon(kok, PackedVector2Array([
			Vector2(px, 0), Vector2(px + 26.0, 0),
			Vector2(px + 24.0, -12), Vector2(px + 2.0, -12),
		]), Color(0.86, 0.79, 0.70))

	# 6) Kilitli durumda görünen demir sürgü ve mühür
	_kilit_demir = Node2D.new()
	kok.add_child(_kilit_demir)
	var surgu := Polygon2D.new()
	surgu.polygon = PackedVector2Array([
		Vector2(-42, -56), Vector2(42, -56), Vector2(42, -46), Vector2(-42, -46)
	])
	surgu.color = Color(0.24, 0.23, 0.25)
	_kilit_demir.add_child(surgu)
	_cizgi_kapali(_kilit_demir, surgu.polygon, 2.0, A.RENK_MUREKKEP)

	var muhur := Polygon2D.new()
	muhur.polygon = PackedVector2Array([
		Vector2(-10, -61), Vector2(10, -61), Vector2(13, -51),
		Vector2(10, -41), Vector2(-10, -41), Vector2(-13, -51),
	])
	muhur.color = Color(0.58, 0.42, 0.20)
	_kilit_demir.add_child(muhur)
	_cizgi_kapali(_kilit_demir, muhur.polygon, 1.8, A.RENK_MUREKKEP)

	# 7) Açık kapıdan süzülen altın gün batımı tozları
	_toz = CPUParticles2D.new()
	_toz.position = Vector2(0.0, -56.0)
	_toz.emitting = false
	_toz.amount = 20
	_toz.lifetime = 2.0
	_toz.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_toz.emission_rect_extents = Vector2(30.0, 50.0)
	_toz.direction = Vector2(-0.35, -1.0)
	_toz.spread = 35.0
	_toz.gravity = Vector2(-8.0, -10.0)
	_toz.initial_velocity_min = 12.0
	_toz.initial_velocity_max = 32.0
	_toz.scale_amount_min = 2.0
	_toz.scale_amount_max = 4.2
	_toz.color = Color(1.0, 0.88, 0.48, 0.85)
	kok.add_child(_toz)


func _kapi_kanadi(mente_x: float, yon: float) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(mente_x, 0.0)
	var gen := 36.0 * yon
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(gen, 0), Vector2(gen, -124), Vector2(0, -124)
	])
	p.texture = DOKU_AHSAP
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(1.8, 1.8)
	p.color = Color(0.95, 0.90, 0.84)
	n.add_child(p)
	_cizgi_kapali(n, p.polygon, 2.0, A.RENK_MUREKKEP)

	# Demir kapı kuşakları ve pirinç kapı halkası
	for by in [-24.0, -78.0]:
		var bant := Polygon2D.new()
		bant.polygon = PackedVector2Array([
			Vector2(0, by), Vector2(gen, by), Vector2(gen, by - 7.0), Vector2(0, by - 7.0)
		])
		bant.color = Color(0.24, 0.22, 0.22)
		n.add_child(bant)
	var halka := Polygon2D.new()
	var hx := 26.0 * yon
	halka.polygon = PackedVector2Array([
		Vector2(hx - 4, -52), Vector2(hx + 4, -52), Vector2(hx + 4, -44), Vector2(hx - 4, -44)
	])
	halka.color = A.RENK_ALTIN
	n.add_child(halka)
	return n


func _kemer_ic_noktalari(yari_gen: float, duz_yuk: float, tepe_yuk: float) -> PackedVector2Array:
	var pts := PackedVector2Array([
		Vector2(-yari_gen, 0.0),
		Vector2(yari_gen, 0.0),
		Vector2(yari_gen, -duz_yuk),
	])
	var adim := 12
	var ry := tepe_yuk - duz_yuk
	for i in range(adim + 1):
		var aci := float(i) / float(adim) * PI
		pts.append(Vector2(cos(aci) * yari_gen, -duz_yuk - sin(aci) * ry))
	pts.append(Vector2(-yari_gen, -duz_yuk))
	return pts


func _tas_poligon(ebeveyn: Node2D, pts: PackedVector2Array, ton: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = pts
	p.texture = DOKU_TAS
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(1.6, 1.6)
	p.color = ton
	ebeveyn.add_child(p)
	_cizgi_kapali(ebeveyn, pts, 2.2, A.RENK_MUREKKEP)


func _cizgi(ebeveyn: Node2D, pts: PackedVector2Array, kalinlik: float, renk: Color) -> void:
	var l := Line2D.new()
	l.points = pts
	l.width = kalinlik
	l.default_color = renk
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	ebeveyn.add_child(l)


func _cizgi_kapali(ebeveyn: Node2D, pts: PackedVector2Array, kalinlik: float, renk: Color) -> void:
	var kapali := pts.duplicate()
	if kapali.size() > 0:
		kapali.append(kapali[0])
	_cizgi(ebeveyn, kapali, kalinlik, renk)
