extends Area2D
# Kudüs — Babil Demo V0.2: Antik kumtaşı kaideli ateş çanağı (kontrol noktası).

const A = preload("res://scripts/ayarlar.gd")
const DOKU_TAS = preload("res://assets/gorsel/doku_tas.png")
const ATES_SHADER = preload("res://assets/shader/ates_parilti.gdshader")

signal etkinlesti(indeks: int, konum: Vector2)

@export var indeks: int = 1

# V0.4: yanmış çanağa dönmek doğuş yerini geri almaz. Varsayılan V0.2 davranışıdır.
var dogus_geri_gitmez: bool = false
var aktif: bool = false

var _zaman: float = 0.0
var _alev_koku: Node2D
var _alev_dis: Polygon2D
var _alev_orta: Polygon2D
var _alev_ic: Polygon2D
var _koz: Polygon2D
var _parilti: ColorRect
var _kivilcim: CPUParticles2D
var _patlama: CPUParticles2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = A.KATMAN_OYUNCU
	_gorsel_kur()
	_durum_guncelle(false)
	body_entered.connect(_on_body_entered)


func _on_body_entered(b: Node) -> void:
	if b.is_in_group("oyuncu"):
		aktif_et(b)


func aktif_et(oyuncu: Node) -> void:
	var dogum := global_position + Vector2(0.0, -38.0)
	if oyuncu != null:
		if aktif and dogus_geri_gitmez:
			oyuncu.emniyet_ayarla(dogum)   # çukur dönüşü en son geçilen çanaktır; ölüm ilerideki KN'ye döner
		elif oyuncu.has_method("kontrol_noktasi_ayarla"):
			oyuncu.kontrol_noktasi_ayarla(dogum)
		if oyuncu.has_method("iyiles"):
			oyuncu.iyiles(999)
	if aktif:
		return
	aktif = true
	_durum_guncelle(true)
	if _patlama != null:
		_patlama.restart()
		_patlama.emitting = true
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.cal("kontrol_noktasi", 0.04, 0.0)
	etkinlesti.emit(indeks, dogum)


func sessiz_aktif_et() -> void:
	if aktif:
		return
	aktif = true
	_durum_guncelle(false)


func _process(delta: float) -> void:
	if not aktif or _alev_koku == null:
		return
	_zaman += delta
	var salinim := sin(_zaman * 7.8) * 0.07 + sin(_zaman * 13.4) * 0.035
	var uzama := 1.0 + 0.11 * sin(_zaman * 9.6) + 0.05 * cos(_zaman * 16.2)
	_alev_dis.scale = Vector2(1.0 - salinim * 0.6, uzama)
	_alev_dis.skew = salinim * 1.15
	_alev_orta.scale = Vector2(1.0 + salinim * 0.5, 0.96 + 0.12 * sin(_zaman * 11.3 + 0.7))
	_alev_orta.skew = -salinim * 0.85
	_alev_ic.scale = Vector2(1.0, 0.94 + 0.10 * sin(_zaman * 14.5 + 1.4))


func _durum_guncelle(animasyonlu: bool) -> void:
	if _alev_koku == null:
		return
	_alev_koku.visible = aktif
	if _parilti != null:
		_parilti.visible = aktif
	if _kivilcim != null:
		_kivilcim.emitting = aktif
	if _koz != null:
		_koz.color = Color(0.95, 0.36, 0.08) if aktif else Color(0.16, 0.14, 0.14)
	if aktif and animasyonlu:
		_alev_koku.scale = Vector2(0.3, 0.2)
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_alev_koku, "scale", Vector2.ONE, 0.32)


func _gorsel_kur() -> void:
	# Eski V0.1 düğümleri varsa temizle
	for eski_ad in ["Direk", "Bayrak"]:
		var eski := get_node_or_null(eski_ad)
		if eski != null:
			eski.queue_free()

	var gorsel := Node2D.new()
	gorsel.name = "Gorsel"
	gorsel.z_index = -1
	add_child(gorsel)

	# 1) Işık halesi (ates_parilti.gdshader)
	_parilti = ColorRect.new()
	_parilti.position = Vector2(-115.0, -195.0)
	_parilti.size = Vector2(230.0, 230.0)
	_parilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ATES_SHADER
	mat.set_shader_parameter("tint", Color(1.0, 0.60, 0.18, 0.44))
	mat.set_shader_parameter("hiz", 4.2)
	_parilti.material = mat
	_parilti.visible = false
	gorsel.add_child(_parilti)

	# 2) Kumtaşı basamaklı kaide (doku_tas.png + mürekkep dış çizgi)
	_tas_parca(gorsel, PackedVector2Array([
		Vector2(-28, 0), Vector2(28, 0), Vector2(25, -13), Vector2(-25, -13)
	]), Color(0.94, 0.88, 0.80))
	_tas_parca(gorsel, PackedVector2Array([
		Vector2(-19, -13), Vector2(19, -13), Vector2(16, -48), Vector2(-16, -48)
	]), Color(0.98, 0.93, 0.86))
	# Oyma lacivert-altın Mezopotamya kuşak süslemesi
	var kusak := Polygon2D.new()
	kusak.polygon = PackedVector2Array([
		Vector2(-17, -28), Vector2(17, -28), Vector2(16.5, -36), Vector2(-16.5, -36)
	])
	kusak.color = A.RENK_LACIVERT
	gorsel.add_child(kusak)
	var altin_serit := Line2D.new()
	altin_serit.points = PackedVector2Array([Vector2(-17, -32), Vector2(17, -32)])
	altin_serit.width = 2.0
	altin_serit.default_color = A.RENK_ALTIN
	gorsel.add_child(altin_serit)

	# Kaide başlığı
	_tas_parca(gorsel, PackedVector2Array([
		Vector2(-24, -48), Vector2(24, -48), Vector2(26, -56), Vector2(-26, -56)
	]), Color(1.0, 0.95, 0.88))

	# 3) Dövme bronz ateş çanağı
	var canak_pts := PackedVector2Array([
		Vector2(-17, -56), Vector2(17, -56),
		Vector2(28, -73), Vector2(23, -76),
		Vector2(-23, -76), Vector2(-28, -73),
	])
	var canak := Polygon2D.new()
	canak.polygon = canak_pts
	canak.color = Color(0.36, 0.25, 0.15)
	gorsel.add_child(canak)

	# Bronz ağız parlaklığı
	var agiz := Polygon2D.new()
	agiz.polygon = PackedVector2Array([
		Vector2(-28, -73), Vector2(28, -73), Vector2(26, -77), Vector2(-26, -77)
	])
	agiz.color = Color(0.78, 0.58, 0.28)
	gorsel.add_child(agiz)
	_cizgi_ekle(gorsel, canak_pts, 2.2)

	# Yan bronz halkalar
	for yon in [-1.0, 1.0]:
		var halka := Line2D.new()
		halka.points = PackedVector2Array([
			Vector2(yon * 23, -68), Vector2(yon * 29, -64),
			Vector2(yon * 28, -58), Vector2(yon * 21, -60),
		])
		halka.width = 2.5
		halka.default_color = Color(0.68, 0.49, 0.22)
		gorsel.add_child(halka)

	# 4) Kömür / köz yatağı
	_koz = Polygon2D.new()
	_koz.polygon = PackedVector2Array([
		Vector2(-21, -76), Vector2(-12, -83), Vector2(0, -85),
		Vector2(13, -82), Vector2(21, -76),
	])
	_koz.color = Color(0.16, 0.14, 0.14)
	gorsel.add_child(_koz)
	_cizgi_ekle(gorsel, _koz.polygon, 1.8)

	# 5) 3 katmanlı dans eden alevler
	_alev_koku = Node2D.new()
	_alev_koku.position = Vector2(0.0, -78.0)
	_alev_koku.visible = false
	gorsel.add_child(_alev_koku)

	_alev_dis = Polygon2D.new()
	_alev_dis.polygon = PackedVector2Array([
		Vector2(-19, 0), Vector2(-16, -24), Vector2(-6, -42),
		Vector2(1, -60), Vector2(10, -38), Vector2(18, -20), Vector2(19, 0),
	])
	_alev_dis.color = Color(0.92, 0.30, 0.08, 0.94)
	_alev_koku.add_child(_alev_dis)

	_alev_orta = Polygon2D.new()
	_alev_orta.polygon = PackedVector2Array([
		Vector2(-13, 0), Vector2(-10, -19), Vector2(-2, -44),
		Vector2(7, -26), Vector2(12, -14), Vector2(13, 0),
	])
	_alev_orta.color = Color(0.99, 0.62, 0.14, 0.96)
	_alev_koku.add_child(_alev_orta)

	_alev_ic = Polygon2D.new()
	_alev_ic.polygon = PackedVector2Array([
		Vector2(-7, 0), Vector2(-5, -14), Vector2(0, -28),
		Vector2(6, -13), Vector2(7, 0),
	])
	_alev_ic.color = Color(1.0, 0.93, 0.62, 0.98)
	_alev_koku.add_child(_alev_ic)

	# 6) Sürekli yükselen köz kıvılcımları
	_kivilcim = CPUParticles2D.new()
	_kivilcim.position = Vector2(0.0, -86.0)
	_kivilcim.emitting = false
	_kivilcim.amount = 18
	_kivilcim.lifetime = 1.35
	_kivilcim.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_kivilcim.emission_rect_extents = Vector2(16.0, 4.0)
	_kivilcim.direction = Vector2(0.0, -1.0)
	_kivilcim.spread = 28.0
	_kivilcim.gravity = Vector2(14.0, -28.0)
	_kivilcim.initial_velocity_min = 32.0
	_kivilcim.initial_velocity_max = 72.0
	_kivilcim.scale_amount_min = 2.0
	_kivilcim.scale_amount_max = 4.2
	_kivilcim.color = Color(1.0, 0.78, 0.28, 0.92)
	gorsel.add_child(_kivilcim)

	# 7) İlk tutuşma kıvılcım patlaması
	_patlama = CPUParticles2D.new()
	_patlama.position = Vector2(0.0, -86.0)
	_patlama.one_shot = true
	_patlama.explosiveness = 0.88
	_patlama.emitting = false
	_patlama.amount = 28
	_patlama.lifetime = 0.85
	_patlama.direction = Vector2(0.0, -1.0)
	_patlama.spread = 65.0
	_patlama.gravity = Vector2(0.0, 90.0)
	_patlama.initial_velocity_min = 95.0
	_patlama.initial_velocity_max = 210.0
	_patlama.scale_amount_min = 2.5
	_patlama.scale_amount_max = 5.5
	_patlama.color = Color(1.0, 0.72, 0.22, 1.0)
	gorsel.add_child(_patlama)


func _tas_parca(ebeveyn: Node2D, noktalar: PackedVector2Array, ton: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = noktalar
	p.texture = DOKU_TAS
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(2.2, 2.2)
	p.color = ton
	ebeveyn.add_child(p)
	_cizgi_ekle(ebeveyn, noktalar, 2.2)


func _cizgi_ekle(ebeveyn: Node2D, noktalar: PackedVector2Array, kalinlik: float) -> void:
	var l := Line2D.new()
	var kapali := noktalar.duplicate()
	if kapali.size() > 0:
		kapali.append(kapali[0])
	l.points = kapali
	l.width = kalinlik
	l.default_color = A.RENK_MUREKKEP
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	ebeveyn.add_child(l)
