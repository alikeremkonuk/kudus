extends CanvasLayer

const A = preload("res://scripts/ayarlar.gd")

const RENK_PANEL := Color(0.08, 0.06, 0.05, 0.88)
const RENK_PANEL_KOYU := Color(0.05, 0.04, 0.04, 0.94)
const RENK_BRONZ := Color(0.78, 0.60, 0.30, 0.94)
const RENK_ALTIN := Color(0.98, 0.82, 0.42, 1.0)
const RENK_LACIVERT := Color(0.22, 0.48, 0.86, 1.0)
const RENK_LACIVERT_PARLAK := Color(0.48, 0.78, 1.0, 1.0)
const RENK_KIRMIZI := Color(0.80, 0.19, 0.15, 1.0)
const RENK_IZ_HASAR := Color(0.98, 0.86, 0.56, 0.95)
const RENK_METIN := Color(0.96, 0.91, 0.80, 1.0)
const RENK_SOLUK := Color(0.79, 0.70, 0.57, 1.0)
const RENK_GOLGE := Color(0.0, 0.0, 0.0, 0.88)

const CAN_CUBUK_W := 220.0
const CAN_CUBUK_H := 18.0
const BOSS_CUBUK_W := 556.0
const BOSS_CUBUK_H := 20.0

# Vinyet ve hasar nabzı
var _vinyet_mat: ShaderMaterial
var _nabiz_tw: Tween

# Oyuncu durum çerçevesi
var _portre_cerceve: PanelContainer
var _portre_stili: StyleBoxFlat
var _can_aktif: ColorRect
var _can_iz: ColorRect
var _can_etiket: Label
var _can_aktif_tw: Tween
var _can_iz_tw: Tween
var _son_can: int = A.OYUNCU_CAN
var _dusuk_can_nabiz_zaman: float = 0.0
var _dusuk_can_aktif: bool = false

# Cirit sadağı (3'lü)
var _cirit_ikonlari: Array[CiritIkonu] = []
var _cirit_dolum_cubuklari: Array[ColorRect] = []
var _son_cirit: int = A.CIRIT_AZAMI

# Dash göstergesi
var _dash_ikonu: DashIkonu
var _dash_hazir_parlama: bool = true

# Bölge başlığı
var _bolge_kutu: Control
var _bolge_baslik_l: Label
var _bolge_alt_l: Label
var _bolge_tw: Tween

# Kontrol noktası / ipucu bildirimi
var _bildirim_merkez: CenterContainer
var _bildirim_panel: PanelContainer
var _bildirim_stili: StyleBoxFlat
var _bildirim_l: Label
var _bildirim_tw: Tween

# Boss can çubuğu
var _boss_kutu: Control
var _boss_panel: PanelContainer
var _boss_panel_stili: StyleBoxFlat
var _boss_ad_l: Label
var _boss_can_l: Label
var _boss_faz_rozet: PanelContainer
var _boss_faz_l: Label
var _boss_aktif: ColorRect
var _boss_iz: ColorRect
var _boss_aktif_tw: Tween
var _boss_iz_tw: Tween
var _boss_giris_tw: Tween
var _boss_son_can: int = A.BOSS_CAN
var _boss_azami_can: int = A.BOSS_CAN

# Giriş hikâye şeridi
var _giris_kart: Control
var _giris_tw: Tween
var _giris_kapandi: bool = false
var _giris_bekleme: float = 0.40

# Ölüm perdesi
var _olum_perde: Control
var _olum_baslik: Label
var _olum_tw: Tween

# Güvenli yedek bitiş ekranı
var _bitis_kutu: Control
var _bitis_dugme: Button


# Özel vektör çizimli Babil bronz cirit ikonu
class CiritIkonu extends Control:
	var dolu: bool = true:
		set(v):
			if dolu != v:
				dolu = v
				queue_redraw()
	var parlama: float = 0.0:
		set(v):
			parlama = v
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(28.0, 26.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var arka := Color(0.08, 0.06, 0.05, 0.86)
		var kenar := Color(0.95, 0.78, 0.36, 0.92) if dolu else Color(0.42, 0.33, 0.22, 0.55)
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), arka, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), Vector2(w - 1.0, h - 1.0)), kenar, false, 1.4)

		# Diyagonal bronz cirit gövdesi + elmas uç
		var sap_renk := Color(0.76, 0.56, 0.28, 1.0) if dolu else Color(0.32, 0.26, 0.20, 0.55)
		var uc_renk := Color(0.99, 0.86, 0.48, 1.0) if dolu else Color(0.42, 0.34, 0.25, 0.50)
		if parlama > 0.01:
			uc_renk = uc_renk.lerp(Color(1.0, 0.98, 0.85, 1.0), parlama)

		draw_line(Vector2(5.0, h - 5.0), Vector2(w - 10.0, 10.0), sap_renk, 2.2, true)
		var uc := PackedVector2Array([
			Vector2(w - 4.0, 4.0),
			Vector2(w - 13.0, 7.0),
			Vector2(w - 9.5, 9.5),
			Vector2(w - 7.0, 13.0),
		])
		draw_colored_polygon(uc, uc_renk)
		if dolu:
			draw_line(Vector2(6.5, h - 6.5), Vector2(9.5, h - 9.5), Color(0.24, 0.52, 0.88, 0.95), 2.4, true)


# Özel vektör çizimli lacivert Dash çift ok göstergesi
class DashIkonu extends Control:
	var dolum: float = 1.0:
		set(v):
			var c := clampf(v, 0.0, 1.0)
			if not is_equal_approx(dolum, c):
				dolum = c
				queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(30.0, 26.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hazir := dolum >= 0.99
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.06, 0.07, 0.11, 0.88), true)

		# Aşağıdan yukarıya dolan lacivert dolum çubuğu
		var dolgu_h := (h - 4.0) * dolum
		if dolgu_h > 0.5:
			var dolgu_renk := Color(0.24, 0.54, 0.92, 0.55) if hazir else Color(0.18, 0.36, 0.68, 0.40)
			draw_rect(Rect2(Vector2(2.0, h - 2.0 - dolgu_h), Vector2(w - 4.0, dolgu_h)), dolgu_renk, true)

		var cerceve := Color(0.52, 0.82, 1.0, 0.98) if hazir else Color(0.36, 0.44, 0.58, 0.72)
		draw_rect(Rect2(Vector2(0.5, 0.5), Vector2(w - 1.0, h - 1.0)), cerceve, false, 1.5)

		# Çift ileri atılma oku (chevron)
		var ok_renk := Color(0.86, 0.96, 1.0, 1.0) if hazir else Color(0.55, 0.65, 0.78, 0.62)
		var ok1 := PackedVector2Array([Vector2(7.0, 7.0), Vector2(14.0, h * 0.5), Vector2(7.0, h - 7.0)])
		var ok2 := PackedVector2Array([Vector2(15.0, 7.0), Vector2(22.0, h * 0.5), Vector2(15.0, h - 7.0)])
		draw_polyline(ok1, ok_renk, 2.2, true)
		draw_polyline(ok2, ok_renk, 2.2, true)


func _ready() -> void:
	layer = 10
	_vinyet_kur()
	_oyuncu_durum_kur()
	_bolge_basligi_kur()
	_bildirim_kur()
	_boss_cubugu_kur()
	_giris_karti_kur()
	_olum_perdesi_kur()
	_bitis_kur()

	can_guncelle(A.OYUNCU_CAN, A.OYUNCU_CAN)
	cirit_guncelle(A.CIRIT_AZAMI, A.CIRIT_AZAMI, 0.0)
	dash_guncelle(1.0)


func _process(delta: float) -> void:
	if _giris_bekleme > 0.0:
		_giris_bekleme = maxf(0.0, _giris_bekleme - delta)

	if _dusuk_can_aktif and _portre_stili != null:
		_dusuk_can_nabiz_zaman += delta * 5.2
		var nabiz := 0.5 + 0.5 * sin(_dusuk_can_nabiz_zaman)
		_portre_stili.border_color = RENK_BRONZ.lerp(Color(0.98, 0.22, 0.16, 1.0), 0.35 + nabiz * 0.65)


func _input(event: InputEvent) -> void:
	if _giris_kapandi or _giris_kart == null or not _giris_kart.visible:
		return
	if _giris_bekleme > 0.0:
		return
	var kapat := false
	if event.is_action_pressed("sol") or event.is_action_pressed("sag") or event.is_action_pressed("zipla"):
		kapat = true
	elif event.is_action_pressed("saldiri") or event.is_action_pressed("uzak_silah") or event.is_action_pressed("dash"):
		kapat = true
	elif event.is_action_pressed("ui_accept"):
		kapat = true
	elif event is InputEventMouseButton and event.pressed:
		kapat = true
	if kapat:
		_giris_kartini_kapat(0.32)


# ---------------------------------------------------------------------------
# KURULUM
# ---------------------------------------------------------------------------

func _vinyet_kur() -> void:
	var vinyet := ColorRect.new()
	vinyet.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinyet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vinyet.color = Color(0.0, 0.0, 0.0, 0.0)

	var shader := _shader_yukle("res://assets/shader/vinyet.gdshader")
	if shader != null:
		_vinyet_mat = ShaderMaterial.new()
		_vinyet_mat.shader = shader
		_vinyet_mat.set_shader_parameter("yogunluk", 0.28)
		_vinyet_mat.set_shader_parameter("hasar_nabiz", 0.0)
		vinyet.material = _vinyet_mat
	add_child(vinyet)


func _oyuncu_durum_kur() -> void:
	var kok := PanelContainer.new()
	kok.position = Vector2(22.0, 18.0)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kok_st := StyleBoxFlat.new()
	kok_st.bg_color = Color(0.07, 0.055, 0.045, 0.80)
	kok_st.border_color = Color(0.74, 0.56, 0.28, 0.84)
	kok_st.set_border_width_all(1)
	kok_st.border_width_bottom = 2
	kok_st.set_corner_radius_all(5)
	kok_st.content_margin_left = 10.0
	kok_st.content_margin_right = 14.0
	kok_st.content_margin_top = 9.0
	kok_st.content_margin_bottom = 9.0
	kok_st.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	kok_st.shadow_size = 8
	kok_st.shadow_offset = Vector2(0.0, 3.0)
	kok.add_theme_stylebox_override("panel", kok_st)
	add_child(kok)

	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 12)
	satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(satir)

	# 64x64 Babil askeri portre çerçevesi
	_portre_cerceve = PanelContainer.new()
	_portre_cerceve.custom_minimum_size = Vector2(68.0, 68.0)
	_portre_cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portre_stili = StyleBoxFlat.new()
	_portre_stili.bg_color = Color(0.12, 0.09, 0.07, 1.0)
	_portre_stili.border_color = RENK_BRONZ
	_portre_stili.set_border_width_all(2)
	_portre_stili.set_corner_radius_all(4)
	_portre_stili.content_margin_left = 2.0
	_portre_stili.content_margin_right = 2.0
	_portre_stili.content_margin_top = 2.0
	_portre_stili.content_margin_bottom = 2.0
	_portre_cerceve.add_theme_stylebox_override("panel", _portre_stili)
	satir.add_child(_portre_cerceve)

	var portre := TextureRect.new()
	portre.custom_minimum_size = Vector2(64.0, 64.0)
	portre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portre.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portre_doku := _doku_yukle("res://assets/gorsel/portre_babil.png")
	if portre_doku != null:
		portre.texture = portre_doku
	_portre_cerceve.add_child(portre)

	# Sağ sütun: Can çubuğu + Cirit sadağı & Dash göstergesi
	var sag := VBoxContainer.new()
	sag.add_theme_constant_override("separation", 8)
	sag.alignment = BoxContainer.ALIGNMENT_CENTER
	sag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.add_child(sag)

	# Can çubuğu (220x18) + gecikmeli sarı-beyaz hasar izi
	var can_dis := Control.new()
	can_dis.custom_minimum_size = Vector2(CAN_CUBUK_W + 4.0, CAN_CUBUK_H + 4.0)
	can_dis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sag.add_child(can_dis)

	var can_cerceve := Panel.new()
	can_cerceve.position = Vector2.ZERO
	can_cerceve.size = Vector2(CAN_CUBUK_W + 4.0, CAN_CUBUK_H + 4.0)
	can_cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c_st := StyleBoxFlat.new()
	c_st.bg_color = Color(0.06, 0.04, 0.04, 0.96)
	c_st.border_color = Color(0.76, 0.58, 0.30, 0.92)
	c_st.set_border_width_all(2)
	c_st.set_corner_radius_all(3)
	can_cerceve.add_theme_stylebox_override("panel", c_st)
	can_dis.add_child(can_cerceve)

	# Gecikmeli hasar izi (Hades / Souls hissi)
	_can_iz = ColorRect.new()
	_can_iz.position = Vector2(2.0, 2.0)
	_can_iz.size = Vector2(CAN_CUBUK_W, CAN_CUBUK_H)
	_can_iz.color = RENK_IZ_HASAR
	_can_iz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	can_dis.add_child(_can_iz)

	# Aktif kırmızı can dolgusu
	_can_aktif = ColorRect.new()
	_can_aktif.position = Vector2(2.0, 2.0)
	_can_aktif.size = Vector2(CAN_CUBUK_W, CAN_CUBUK_H)
	_can_aktif.color = RENK_KIRMIZI
	_can_aktif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	can_dis.add_child(_can_aktif)

	# Üst ince parlama şeridi
	var parlama := ColorRect.new()
	parlama.set_anchors_preset(Control.PRESET_TOP_WIDE)
	parlama.offset_bottom = 5.0
	parlama.color = Color(1.0, 0.80, 0.64, 0.24)
	parlama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_can_aktif.add_child(parlama)

	# Can metni
	_can_etiket = Label.new()
	_can_etiket.position = Vector2(2.0, 1.0)
	_can_etiket.size = Vector2(CAN_CUBUK_W, CAN_CUBUK_H + 2.0)
	_can_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_can_etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_can_etiket.add_theme_font_size_override("font_size", 12)
	_can_etiket.add_theme_color_override("font_color", Color(0.99, 0.95, 0.86, 1.0))
	_metin_golgele(_can_etiket, 1, 1)
	_can_etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	can_dis.add_child(_can_etiket)

	# Alt sıra: 3'lü Babil Ciriti sadağı + Dash göstergesi
	var alt_sira := HBoxContainer.new()
	alt_sira.add_theme_constant_override("separation", 10)
	alt_sira.alignment = BoxContainer.ALIGNMENT_BEGIN
	alt_sira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sag.add_child(alt_sira)

	var cirit_grup := HBoxContainer.new()
	cirit_grup.add_theme_constant_override("separation", 5)
	cirit_grup.alignment = BoxContainer.ALIGNMENT_CENTER
	cirit_grup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alt_sira.add_child(cirit_grup)

	cirit_grup.add_child(_tus_rozeti_yap("Q", Color(0.95, 0.80, 0.42, 1.0)))

	for _i in A.CIRIT_AZAMI:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 2)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cirit_grup.add_child(slot)

		var ikon := CiritIkonu.new()
		slot.add_child(ikon)
		_cirit_ikonlari.append(ikon)

		var dolum_arka := ColorRect.new()
		dolum_arka.custom_minimum_size = Vector2(28.0, 4.0)
		dolum_arka.color = Color(0.14, 0.11, 0.08, 0.90)
		dolum_arka.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(dolum_arka)

		var dolum_ic := ColorRect.new()
		dolum_ic.position = Vector2.ZERO
		dolum_ic.size = Vector2(28.0, 4.0)
		dolum_ic.color = RENK_ALTIN
		dolum_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dolum_arka.add_child(dolum_ic)
		_cirit_dolum_cubuklari.append(dolum_ic)

	# İnce bronz dikey ayırıcı
	var ayirici := ColorRect.new()
	ayirici.custom_minimum_size = Vector2(1.0, 28.0)
	ayirici.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ayirici.color = Color(0.72, 0.56, 0.30, 0.42)
	ayirici.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alt_sira.add_child(ayirici)

	# Dash göstergesi
	var dash_grup := HBoxContainer.new()
	dash_grup.add_theme_constant_override("separation", 5)
	dash_grup.alignment = BoxContainer.ALIGNMENT_CENTER
	dash_grup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alt_sira.add_child(dash_grup)

	_dash_ikonu = DashIkonu.new()
	dash_grup.add_child(_dash_ikonu)
	dash_grup.add_child(_tus_rozeti_yap("Shift", RENK_LACIVERT_PARLAK))


func _tus_rozeti_yap(metin: String, yazi_renk: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.10, 0.08, 0.92)
	st.border_color = Color(0.68, 0.52, 0.28, 0.78)
	st.set_border_width_all(1)
	st.border_width_bottom = 2
	st.set_corner_radius_all(3)
	st.content_margin_left = 5.0
	st.content_margin_right = 5.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	p.add_theme_stylebox_override("panel", st)

	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", yazi_renk)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


func _bolge_basligi_kur() -> void:
	_bolge_kutu = Control.new()
	_bolge_kutu.position = Vector2(320.0, 26.0)
	_bolge_kutu.size = Vector2(640.0, 96.0)
	_bolge_kutu.modulate.a = 0.0
	_bolge_kutu.visible = false
	_bolge_kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bolge_kutu)

	# Yumuşak yatay karartma şeridi
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.05, 0.04, 0.03, 0.0),
		Color(0.05, 0.04, 0.03, 0.58),
		Color(0.05, 0.04, 0.03, 0.58),
		Color(0.05, 0.04, 0.03, 0.0),
	])
	var g_doku := GradientTexture2D.new()
	g_doku.gradient = grad
	g_doku.width = 256
	g_doku.height = 8

	var serit := TextureRect.new()
	serit.set_anchors_preset(Control.PRESET_FULL_RECT)
	serit.texture = g_doku
	serit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	serit.stretch_mode = TextureRect.STRETCH_SCALE
	serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bolge_kutu.add_child(serit)

	var ic := VBoxContainer.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.alignment = BoxContainer.ALIGNMENT_CENTER
	ic.add_theme_constant_override("separation", 5)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bolge_kutu.add_child(ic)

	_bolge_baslik_l = Label.new()
	_bolge_baslik_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bolge_baslik_l.add_theme_font_size_override("font_size", 27)
	_bolge_baslik_l.add_theme_color_override("font_color", Color(0.99, 0.89, 0.60, 1.0))
	_metin_golgele(_bolge_baslik_l, 2, 3)
	_bolge_baslik_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_bolge_baslik_l)

	# İnce bronz ayırıcı + elmas süsleme
	var cizgi_merkez := CenterContainer.new()
	cizgi_merkez.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(cizgi_merkez)

	var cizgi_h := HBoxContainer.new()
	cizgi_h.add_theme_constant_override("separation", 8)
	cizgi_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cizgi_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cizgi_merkez.add_child(cizgi_h)

	var sol_c := ColorRect.new()
	sol_c.custom_minimum_size = Vector2(140.0, 1.5)
	sol_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sol_c.color = Color(0.84, 0.66, 0.34, 0.85)
	sol_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cizgi_h.add_child(sol_c)

	var elmas := ColorRect.new()
	elmas.custom_minimum_size = Vector2(6.0, 6.0)
	elmas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elmas.color = RENK_ALTIN
	elmas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cizgi_h.add_child(elmas)

	var sag_c := ColorRect.new()
	sag_c.custom_minimum_size = Vector2(140.0, 1.5)
	sag_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sag_c.color = Color(0.84, 0.66, 0.34, 0.85)
	sag_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cizgi_h.add_child(sag_c)

	_bolge_alt_l = Label.new()
	_bolge_alt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bolge_alt_l.add_theme_font_size_override("font_size", 14)
	_bolge_alt_l.add_theme_color_override("font_color", Color(0.88, 0.78, 0.62, 0.95))
	_metin_golgele(_bolge_alt_l, 1, 2)
	_bolge_alt_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_bolge_alt_l)


func _bildirim_kur() -> void:
	# Bölge başlığının altında (y=136) çakışmayan bildirim / yazıt şeridi
	_bildirim_merkez = CenterContainer.new()
	_bildirim_merkez.position = Vector2(160.0, 136.0)
	_bildirim_merkez.size = Vector2(960.0, 80.0)
	_bildirim_merkez.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bildirim_merkez.visible = false
	_bildirim_merkez.modulate.a = 0.0
	add_child(_bildirim_merkez)

	_bildirim_panel = PanelContainer.new()
	_bildirim_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bildirim_stili = StyleBoxFlat.new()
	_bildirim_stili.bg_color = Color(0.08, 0.06, 0.05, 0.90)
	_bildirim_stili.border_color = RENK_ALTIN
	_bildirim_stili.set_border_width_all(1)
	_bildirim_stili.border_width_left = 4
	_bildirim_stili.border_width_right = 4
	_bildirim_stili.set_corner_radius_all(4)
	_bildirim_stili.content_margin_left = 20.0
	_bildirim_stili.content_margin_right = 20.0
	_bildirim_stili.content_margin_top = 9.0
	_bildirim_stili.content_margin_bottom = 9.0
	_bildirim_stili.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_bildirim_stili.shadow_size = 8
	_bildirim_panel.add_theme_stylebox_override("panel", _bildirim_stili)
	_bildirim_merkez.add_child(_bildirim_panel)

	_bildirim_l = Label.new()
	_bildirim_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bildirim_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bildirim_l.custom_minimum_size = Vector2(220.0, 0.0)
	_bildirim_l.add_theme_font_size_override("font_size", 15)
	_bildirim_l.add_theme_color_override("font_color", RENK_METIN)
	_metin_golgele(_bildirim_l, 1, 2)
	_bildirim_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bildirim_panel.add_child(_bildirim_l)


func _boss_cubugu_kur() -> void:
	_boss_kutu = Control.new()
	_boss_kutu.position = Vector2(310.0, 616.0)
	_boss_kutu.size = Vector2(660.0, 84.0)
	_boss_kutu.visible = false
	_boss_kutu.modulate.a = 0.0
	_boss_kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_kutu)

	_boss_panel = PanelContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel_stili = StyleBoxFlat.new()
	_boss_panel_stili.bg_color = Color(0.08, 0.055, 0.05, 0.92)
	_boss_panel_stili.border_color = Color(0.82, 0.62, 0.30, 0.95)
	_boss_panel_stili.set_border_width_all(2)
	_boss_panel_stili.border_width_bottom = 3
	_boss_panel_stili.set_corner_radius_all(5)
	_boss_panel_stili.content_margin_left = 12.0
	_boss_panel_stili.content_margin_right = 14.0
	_boss_panel_stili.content_margin_top = 10.0
	_boss_panel_stili.content_margin_bottom = 10.0
	_boss_panel_stili.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	_boss_panel_stili.shadow_size = 12
	_boss_panel_stili.shadow_offset = Vector2(0.0, 4.0)
	_boss_panel.add_theme_stylebox_override("panel", _boss_panel_stili)
	_boss_kutu.add_child(_boss_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(h)

	# 52x52 Sur Komutanı portresi
	var b_portre_cerceve := PanelContainer.new()
	b_portre_cerceve.custom_minimum_size = Vector2(56.0, 56.0)
	b_portre_cerceve.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_portre_cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bp_st := StyleBoxFlat.new()
	bp_st.bg_color = Color(0.14, 0.06, 0.06, 1.0)
	bp_st.border_color = Color(0.84, 0.36, 0.24, 0.96)
	bp_st.set_border_width_all(2)
	bp_st.set_corner_radius_all(4)
	bp_st.content_margin_left = 2.0
	bp_st.content_margin_right = 2.0
	bp_st.content_margin_top = 2.0
	bp_st.content_margin_bottom = 2.0
	b_portre_cerceve.add_theme_stylebox_override("panel", bp_st)
	h.add_child(b_portre_cerceve)

	var b_portre := TextureRect.new()
	b_portre.custom_minimum_size = Vector2(52.0, 52.0)
	b_portre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_portre.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	b_portre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var komutan_doku := _doku_yukle("res://assets/gorsel/portre_komutan.png")
	if komutan_doku != null:
		b_portre.texture = komutan_doku
	b_portre_cerceve.add_child(b_portre)

	# Sağ: Boss adı + Faz II rozeti + Geniş can çubuğu
	var sag := VBoxContainer.new()
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.alignment = BoxContainer.ALIGNMENT_CENTER
	sag.add_theme_constant_override("separation", 6)
	sag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sag)

	var baslik_satir := HBoxContainer.new()
	baslik_satir.add_theme_constant_override("separation", 10)
	baslik_satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sag.add_child(baslik_satir)

	_boss_ad_l = Label.new()
	_boss_ad_l.text = "SUR KOMUTANI — SEÇKİN SAVUNUCU"
	_boss_ad_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_ad_l.add_theme_font_size_override("font_size", 16)
	_boss_ad_l.add_theme_color_override("font_color", Color(0.99, 0.88, 0.62, 1.0))
	_metin_golgele(_boss_ad_l, 1, 2)
	_boss_ad_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baslik_satir.add_child(_boss_ad_l)

	# Faz II kor rozeti
	_boss_faz_rozet = PanelContainer.new()
	_boss_faz_rozet.visible = false
	_boss_faz_rozet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var faz_st := StyleBoxFlat.new()
	faz_st.bg_color = Color(0.62, 0.14, 0.10, 0.96)
	faz_st.border_color = Color(1.0, 0.72, 0.28, 1.0)
	faz_st.set_border_width_all(1)
	faz_st.set_corner_radius_all(3)
	faz_st.content_margin_left = 8.0
	faz_st.content_margin_right = 8.0
	faz_st.content_margin_top = 1.0
	faz_st.content_margin_bottom = 1.0
	_boss_faz_rozet.add_theme_stylebox_override("panel", faz_st)
	baslik_satir.add_child(_boss_faz_rozet)

	_boss_faz_l = Label.new()
	_boss_faz_l.text = "FAZ II"
	_boss_faz_l.add_theme_font_size_override("font_size", 11)
	_boss_faz_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74, 1.0))
	_boss_faz_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_faz_rozet.add_child(_boss_faz_l)

	_boss_can_l = Label.new()
	_boss_can_l.text = "%d / %d" % [A.BOSS_CAN, A.BOSS_CAN]
	_boss_can_l.add_theme_font_size_override("font_size", 13)
	_boss_can_l.add_theme_color_override("font_color", RENK_SOLUK)
	_metin_golgele(_boss_can_l, 1, 1)
	_boss_can_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baslik_satir.add_child(_boss_can_l)

	# Boss can çubuğu
	var bar_dis := Control.new()
	bar_dis.custom_minimum_size = Vector2(BOSS_CUBUK_W + 4.0, BOSS_CUBUK_H + 4.0)
	bar_dis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sag.add_child(bar_dis)

	var bar_cerceve := Panel.new()
	bar_cerceve.position = Vector2.ZERO
	bar_cerceve.size = Vector2(BOSS_CUBUK_W + 4.0, BOSS_CUBUK_H + 4.0)
	bar_cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b_st := StyleBoxFlat.new()
	b_st.bg_color = Color(0.05, 0.035, 0.035, 0.98)
	b_st.border_color = Color(0.76, 0.56, 0.28, 0.92)
	b_st.set_border_width_all(2)
	b_st.set_corner_radius_all(3)
	bar_cerceve.add_theme_stylebox_override("panel", b_st)
	bar_dis.add_child(bar_cerceve)

	_boss_iz = ColorRect.new()
	_boss_iz.position = Vector2(2.0, 2.0)
	_boss_iz.size = Vector2(BOSS_CUBUK_W, BOSS_CUBUK_H)
	_boss_iz.color = Color(0.98, 0.88, 0.62, 0.96)
	_boss_iz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_dis.add_child(_boss_iz)

	_boss_aktif = ColorRect.new()
	_boss_aktif.position = Vector2(2.0, 2.0)
	_boss_aktif.size = Vector2(BOSS_CUBUK_W, BOSS_CUBUK_H)
	_boss_aktif.color = Color(0.74, 0.14, 0.14, 1.0)
	_boss_aktif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_dis.add_child(_boss_aktif)

	var boss_parlama := ColorRect.new()
	boss_parlama.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_parlama.offset_bottom = 5.0
	boss_parlama.color = Color(1.0, 0.78, 0.60, 0.22)
	boss_parlama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_aktif.add_child(boss_parlama)

	# Faz II eşik çentiği (%50)
	var esik_oran := float(A.BOSS_FAZ2_CAN) / float(maxi(A.BOSS_CAN, 1))
	var centik := ColorRect.new()
	centik.position = Vector2(2.0 + BOSS_CUBUK_W * esik_oran - 1.0, 2.0)
	centik.size = Vector2(2.0, BOSS_CUBUK_H)
	centik.color = Color(0.98, 0.82, 0.42, 0.55)
	centik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_dis.add_child(centik)


func _giris_karti_kur() -> void:
	_giris_kart = PanelContainer.new()
	_giris_kart.position = Vector2(230.0, 602.0)
	_giris_kart.size = Vector2(820.0, 96.0)
	_giris_kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.055, 0.045, 0.84)
	st.border_color = Color(0.78, 0.60, 0.30, 0.78)
	st.border_width_top = 2
	st.border_width_bottom = 2
	st.border_width_left = 1
	st.border_width_right = 1
	st.set_corner_radius_all(4)
	st.content_margin_left = 22.0
	st.content_margin_right = 22.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	st.shadow_size = 10
	_giris_kart.add_theme_stylebox_override("panel", st)
	add_child(_giris_kart)

	var kutu := VBoxContainer.new()
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.add_theme_constant_override("separation", 5)
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_giris_kart.add_child(kutu)

	var hikaye := Label.new()
	hikaye.text = "MÖ 587 — Babil ordusu Kudüs'ün dış surlarına ulaştı."
	hikaye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hikaye.add_theme_font_size_override("font_size", 16)
	hikaye.add_theme_color_override("font_color", Color(0.99, 0.90, 0.66, 1.0))
	_metin_golgele(hikaye, 1, 2)
	hikaye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(hikaye)

	var not_l := Label.new()
	not_l.text = "Tarihî bağlam · Kurgu karakter"
	not_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	not_l.add_theme_font_size_override("font_size", 12)
	not_l.add_theme_color_override("font_color", RENK_SOLUK)
	not_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(not_l)

	var tuslar := Label.new()
	tuslar.text = "A/D Hareket  ·  W Zıpla  ·  Boşluk/Sol Tık Kılıç  ·  Q/Sağ Tık Cirit  ·  Shift Dash  ·  F Etkileşim  ·  Esc Duraklat"
	tuslar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tuslar.add_theme_font_size_override("font_size", 12)
	tuslar.add_theme_color_override("font_color", Color(0.92, 0.84, 0.68, 0.94))
	_metin_golgele(tuslar, 1, 1)
	tuslar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(tuslar)

	_giris_kart.modulate.a = 0.0
	_giris_tw = create_tween()
	_giris_tw.tween_property(_giris_kart, "modulate:a", 1.0, 0.40)
	_giris_tw.tween_interval(5.5)
	_giris_tw.tween_property(_giris_kart, "modulate:a", 0.0, 0.90)
	_giris_tw.tween_callback(func() -> void:
		_giris_kapandi = true
		_giris_kart.visible = false
	)


func _giris_kartini_kapat(sure: float) -> void:
	if _giris_kapandi or _giris_kart == null:
		return
	_giris_kapandi = true
	if is_instance_valid(_giris_tw):
		_giris_tw.kill()
	_giris_tw = create_tween()
	_giris_tw.tween_property(_giris_kart, "modulate:a", 0.0, sure)
	_giris_tw.tween_callback(func() -> void:
		_giris_kart.visible = false
	)


func _olum_perdesi_kur() -> void:
	_olum_perde = Control.new()
	_olum_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_olum_perde.visible = false
	_olum_perde.modulate.a = 0.0
	_olum_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_olum_perde)

	var karartma := ColorRect.new()
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	karartma.color = Color(0.10, 0.02, 0.02, 0.78)
	karartma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_olum_perde.add_child(karartma)

	var merkez := CenterContainer.new()
	merkez.set_anchors_preset(Control.PRESET_FULL_RECT)
	merkez.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_olum_perde.add_child(merkez)

	var sutun := VBoxContainer.new()
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 10)
	sutun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merkez.add_child(sutun)

	var ust_cizgi := ColorRect.new()
	ust_cizgi.custom_minimum_size = Vector2(360.0, 2.0)
	ust_cizgi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ust_cizgi.color = Color(0.84, 0.28, 0.20, 0.85)
	ust_cizgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_child(ust_cizgi)

	_olum_baslik = Label.new()
	_olum_baslik.text = "YENİLDİN"
	_olum_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_olum_baslik.add_theme_font_size_override("font_size", 58)
	_olum_baslik.add_theme_color_override("font_color", Color(0.92, 0.30, 0.22, 1.0))
	_olum_baslik.add_theme_color_override("font_outline_color", Color(0.06, 0.01, 0.01, 0.96))
	_olum_baslik.add_theme_constant_override("outline_size", 6)
	_olum_baslik.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_olum_baslik.add_theme_constant_override("shadow_offset_x", 2)
	_olum_baslik.add_theme_constant_override("shadow_offset_y", 4)
	_olum_baslik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_child(_olum_baslik)

	var alt_cizgi := ColorRect.new()
	alt_cizgi.custom_minimum_size = Vector2(360.0, 2.0)
	alt_cizgi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	alt_cizgi.color = Color(0.84, 0.28, 0.20, 0.85)
	alt_cizgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_child(alt_cizgi)

	var alt_yazi := Label.new()
	alt_yazi.text = "Son kontrol noktasına dönülüyor..."
	alt_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alt_yazi.add_theme_font_size_override("font_size", 15)
	alt_yazi.add_theme_color_override("font_color", Color(0.86, 0.76, 0.66, 0.88))
	_metin_golgele(alt_yazi, 1, 2)
	alt_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_child(alt_yazi)


func _bitis_kur() -> void:
	_bitis_kutu = Control.new()
	_bitis_kutu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bitis_kutu.visible = false
	add_child(_bitis_kutu)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.03, 0.78)
	_bitis_kutu.add_child(bg)

	var merkez := CenterContainer.new()
	merkez.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bitis_kutu.add_child(merkez)

	var kart := PanelContainer.new()
	kart.custom_minimum_size = Vector2(480.0, 0.0)
	var st := StyleBoxFlat.new()
	st.bg_color = RENK_PANEL_KOYU
	st.border_color = RENK_BRONZ
	st.set_border_width_all(2)
	st.set_corner_radius_all(5)
	st.content_margin_left = 30.0
	st.content_margin_right = 30.0
	st.content_margin_top = 26.0
	st.content_margin_bottom = 26.0
	kart.add_theme_stylebox_override("panel", st)
	merkez.add_child(kart)

	var ic := VBoxContainer.new()
	ic.alignment = BoxContainer.ALIGNMENT_CENTER
	ic.add_theme_constant_override("separation", 14)
	kart.add_child(ic)

	var baslik := Label.new()
	baslik.text = "BÖLÜM I TAMAMLANDI"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 26)
	baslik.add_theme_color_override("font_color", RENK_ALTIN)
	_metin_golgele(baslik, 2, 3)
	ic.add_child(baslik)

	var acik := Label.new()
	acik.text = "Babil kuşatması bölümü sona erdi."
	acik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acik.add_theme_font_size_override("font_size", 15)
	acik.add_theme_color_override("font_color", RENK_METIN)
	ic.add_child(acik)

	var dugmeler := HBoxContainer.new()
	dugmeler.alignment = BoxContainer.ALIGNMENT_CENTER
	dugmeler.add_theme_constant_override("separation", 12)
	ic.add_child(dugmeler)

	_bitis_dugme = _yedek_dugme_yap(dugmeler, "Yeniden Oyna")
	_bitis_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		get_tree().paused = false
		get_tree().reload_current_scene()
	)

	var gecis := _yedek_dugme_yap(dugmeler, "Çağ Geçişi")
	gecis.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		get_tree().paused = false
		if ResourceLoader.exists("res://scenes/cag_gecisi.tscn"):
			get_tree().change_scene_to_file("res://scenes/cag_gecisi.tscn")
	)

	var menu := _yedek_dugme_yap(dugmeler, "Ana Menü")
	menu.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ana_menu.tscn")
	)


func _yedek_dugme_yap(ebeveyn: Control, metin: String) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(132.0, 42.0)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.14, 0.10, 0.08, 0.94)
	n.border_color = RENK_BRONZ
	n.set_border_width_all(2)
	n.set_corner_radius_all(4)
	n.content_margin_left = 14.0
	n.content_margin_right = 14.0
	n.content_margin_top = 8.0
	n.content_margin_bottom = 8.0
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.24, 0.17, 0.11, 0.96)
	h.border_color = RENK_ALTIN
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", n)
	b.add_theme_color_override("font_color", RENK_METIN)
	b.add_theme_font_size_override("font_size", 15)
	ebeveyn.add_child(b)
	return b


# ---------------------------------------------------------------------------
# AÇIK API — TÜM KONTRAKTLAR
# ---------------------------------------------------------------------------

func can_guncelle(can: int, azami: int = A.OYUNCU_CAN) -> void:
	if _can_aktif == null:
		return
	var guvenli_azami := maxi(azami, 1)
	var guvenli_can := clampi(can, 0, guvenli_azami)
	var oran := float(guvenli_can) / float(guvenli_azami)
	var hedef_w := CAN_CUBUK_W * oran

	_can_etiket.text = "%d / %d" % [guvenli_can, guvenli_azami]

	var hasar_aldi := guvenli_can < _son_can
	var iyilesti := guvenli_can > _son_can
	_son_can = guvenli_can

	_dusuk_can_aktif = oran > 0.0 and oran <= 0.28
	if not _dusuk_can_aktif and _portre_stili != null:
		_portre_stili.border_color = RENK_BRONZ

	if is_instance_valid(_can_aktif_tw):
		_can_aktif_tw.kill()
	if is_instance_valid(_can_iz_tw):
		_can_iz_tw.kill()

	if hasar_aldi:
		# Aktif çubuk hızla iner, sarı-beyaz hasar izi 0.35 sn bekleyip süzülür
		_can_aktif_tw = create_tween()
		_can_aktif_tw.tween_property(_can_aktif, "size:x", hedef_w, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		_can_iz.size.x = maxf(_can_iz.size.x, hedef_w)
		_can_iz_tw = create_tween()
		_can_iz_tw.tween_interval(0.35)
		_can_iz_tw.tween_property(_can_iz, "size:x", hedef_w, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif iyilesti:
		_can_aktif_tw = create_tween()
		_can_aktif_tw.tween_property(_can_aktif, "size:x", hedef_w, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_can_iz_tw = create_tween()
		_can_iz_tw.tween_property(_can_iz, "size:x", hedef_w, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_can_aktif.color = Color(0.95, 0.45, 0.26, 1.0)
		_can_aktif_tw.parallel().tween_property(_can_aktif, "color", RENK_KIRMIZI, 0.35)
	else:
		_can_aktif.size.x = hedef_w
		_can_iz.size.x = hedef_w


func cirit_guncelle(mevcut: int, azami: int = A.CIRIT_AZAMI, dolum_orani: float = 0.0) -> void:
	if _cirit_ikonlari.is_empty():
		return
	var toplam := mini(azami, _cirit_ikonlari.size())
	var guvenli_mevcut := clampi(mevcut, 0, toplam)
	var oran := clampf(dolum_orani, 0.0, 1.0)
	var yeni_doldu := guvenli_mevcut > _son_cirit
	_son_cirit = guvenli_mevcut

	for i in _cirit_ikonlari.size():
		var ikon := _cirit_ikonlari[i]
		var cubuk := _cirit_dolum_cubuklari[i]
		if i >= toplam:
			ikon.visible = false
			continue
		ikon.visible = true
		if i < guvenli_mevcut:
			ikon.dolu = true
			cubuk.size.x = 28.0
			cubuk.color = RENK_ALTIN
			if yeni_doldu and i == guvenli_mevcut - 1:
				ikon.parlama = 1.0
				var tw := create_tween()
				tw.tween_property(ikon, "parlama", 0.0, 0.35)
		elif i == guvenli_mevcut:
			ikon.dolu = false
			cubuk.size.x = 28.0 * oran
			cubuk.color = Color(0.94, 0.72, 0.30, 0.92)
		else:
			ikon.dolu = false
			cubuk.size.x = 0.0


func dash_guncelle(deger: Variant, azami: float = -1.0) -> void:
	if _dash_ikonu == null:
		return
	var oran: float = 1.0
	if deger is bool:
		oran = 1.0 if bool(deger) else 0.0
	elif azami > 0.0:
		oran = clampf(float(deger) / azami, 0.0, 1.0)
	else:
		oran = clampf(float(deger), 0.0, 1.0)

	_dash_ikonu.dolum = oran
	var hazir := oran >= 0.99
	if hazir and not _dash_hazir_parlama:
		_dash_ikonu.modulate = Color(1.35, 1.35, 1.45, 1.0)
		var tw := create_tween()
		tw.tween_property(_dash_ikonu, "modulate", Color.WHITE, 0.25)
	_dash_hazir_parlama = hazir


func hasar_nabiz_tetikle(siddet: float = 0.85) -> void:
	if _vinyet_mat != null:
		if is_instance_valid(_nabiz_tw):
			_nabiz_tw.kill()
		var baslangic := clampf(siddet / 26.0, 0.45, 1.0) if siddet > 1.5 else clampf(siddet, 0.25, 1.0)
		_vinyet_mat.set_shader_parameter("hasar_nabiz", baslangic)
		_nabiz_tw = create_tween()
		_nabiz_tw.tween_method(
			func(v: float) -> void:
				if _vinyet_mat != null:
					_vinyet_mat.set_shader_parameter("hasar_nabiz", v),
			baslangic,
			0.0,
			0.48
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if _portre_stili != null:
		_portre_stili.border_color = Color(1.0, 0.26, 0.18, 1.0)
		var ptw := create_tween()
		ptw.tween_property(_portre_stili, "border_color", RENK_BRONZ, 0.38)


func olum_perdesi_goster() -> void:
	if _olum_perde == null:
		return
	_giris_kartini_kapat(0.15)
	if is_instance_valid(_olum_tw):
		_olum_tw.kill()
	_olum_perde.visible = true
	_olum_tw = create_tween()
	_olum_tw.tween_property(_olum_perde, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func olum_perdesi_gizle() -> void:
	if _olum_perde == null:
		return
	if is_instance_valid(_olum_tw):
		_olum_tw.kill()
	_olum_tw = create_tween()
	_olum_tw.tween_property(_olum_perde, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_olum_tw.tween_callback(func() -> void:
		_olum_perde.visible = false
	)


func bolge_basligi_goster(baslik: String, alt_baslik: String = "") -> void:
	if _bolge_kutu == null:
		return
	if is_instance_valid(_bolge_tw):
		_bolge_tw.kill()

	_bolge_baslik_l.text = baslik.replace("i", "İ").to_upper()  # Türkçe büyük harf
	_bolge_alt_l.text = alt_baslik
	_bolge_alt_l.visible = alt_baslik != ""

	_bolge_kutu.visible = true
	_bolge_kutu.modulate.a = 0.0
	_bolge_kutu.position.y = 36.0

	_bolge_tw = create_tween()
	_bolge_tw.set_parallel(true)
	_bolge_tw.tween_property(_bolge_kutu, "modulate:a", 1.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bolge_tw.tween_property(_bolge_kutu, "position:y", 26.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bolge_tw.set_parallel(false)
	_bolge_tw.tween_interval(2.4)
	_bolge_tw.tween_property(_bolge_kutu, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_SINE)
	_bolge_tw.tween_callback(func() -> void:
		_bolge_kutu.visible = false
	)


func kontrol_noktasi_goster(metin: String = "KONTROL NOKTASI KAYDEDİLDİ") -> void:
	_bildirim_goster("✦  " + metin, RENK_ALTIN, Color(0.99, 0.90, 0.62, 1.0), 2.1)


func ipucu_goster(metin: String, sure: float = 3.8) -> void:
	_bildirim_goster(metin, RENK_LACIVERT_PARLAK, RENK_METIN, clampf(sure, 1.5, 8.0))


func _bildirim_goster(metin: String, kenar_renk: Color, yazi_renk: Color, bekleme: float) -> void:
	if _bildirim_merkez == null:
		return
	if is_instance_valid(_bildirim_tw):
		_bildirim_tw.kill()

	_bildirim_stili.border_color = kenar_renk
	_bildirim_l.add_theme_color_override("font_color", yazi_renk)
	_bildirim_l.text = metin
	_bildirim_l.custom_minimum_size = Vector2(minf(680.0, maxf(240.0, float(metin.length()) * 8.6)), 0.0)

	_bildirim_merkez.visible = true
	_bildirim_merkez.modulate.a = 0.0
	_bildirim_merkez.position.y = 144.0

	_bildirim_tw = create_tween()
	_bildirim_tw.set_parallel(true)
	_bildirim_tw.tween_property(_bildirim_merkez, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD)
	_bildirim_tw.tween_property(_bildirim_merkez, "position:y", 136.0, 0.24).set_trans(Tween.TRANS_QUAD)
	_bildirim_tw.set_parallel(false)
	_bildirim_tw.tween_interval(bekleme)
	_bildirim_tw.tween_property(_bildirim_merkez, "modulate:a", 0.0, 0.60).set_trans(Tween.TRANS_SINE)
	_bildirim_tw.tween_callback(func() -> void:
		_bildirim_merkez.visible = false
	)


func boss_cubugu_ac(ad: String, can: int, azami: int) -> void:
	if _boss_kutu == null:
		return
	_giris_kartini_kapat(0.20)
	if is_instance_valid(_boss_giris_tw):
		_boss_giris_tw.kill()

	_boss_ad_l.text = ad.replace("i", "İ").to_upper()
	_boss_azami_can = maxi(azami, 1)
	_boss_son_can = clampi(can, 0, _boss_azami_can)
	_boss_faz_rozet.visible = false
	_boss_panel_stili.border_color = Color(0.82, 0.62, 0.30, 0.95)
	_boss_aktif.color = Color(0.74, 0.14, 0.14, 1.0)

	var oran := float(_boss_son_can) / float(_boss_azami_can)
	_boss_aktif.size.x = BOSS_CUBUK_W * oran
	_boss_iz.size.x = BOSS_CUBUK_W * oran
	_boss_can_l.text = "%d / %d" % [_boss_son_can, _boss_azami_can]

	_boss_kutu.visible = true
	_boss_kutu.modulate.a = 0.0
	_boss_kutu.position.y = 735.0

	_boss_giris_tw = create_tween().set_parallel(true)
	_boss_giris_tw.tween_property(_boss_kutu, "position:y", 616.0, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_boss_giris_tw.tween_property(_boss_kutu, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_QUAD)


func boss_can_guncelle(can: int, azami: int) -> void:
	if _boss_aktif == null:
		return
	var guvenli_azami := maxi(azami, 1)
	var guvenli_can := clampi(can, 0, guvenli_azami)
	var oran := float(guvenli_can) / float(guvenli_azami)
	var hedef_w := BOSS_CUBUK_W * oran
	var hasar_aldi := guvenli_can < _boss_son_can
	_boss_son_can = guvenli_can
	_boss_azami_can = guvenli_azami

	_boss_can_l.text = "%d / %d" % [guvenli_can, guvenli_azami]

	if is_instance_valid(_boss_aktif_tw):
		_boss_aktif_tw.kill()
	if is_instance_valid(_boss_iz_tw):
		_boss_iz_tw.kill()

	if hasar_aldi:
		_boss_aktif_tw = create_tween()
		_boss_aktif_tw.tween_property(_boss_aktif, "size:x", hedef_w, 0.08).set_trans(Tween.TRANS_QUAD)
		_boss_iz.size.x = maxf(_boss_iz.size.x, hedef_w)
		_boss_iz_tw = create_tween()
		_boss_iz_tw.tween_interval(0.32)
		_boss_iz_tw.tween_property(_boss_iz, "size:x", hedef_w, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_boss_aktif.size.x = hedef_w
		_boss_iz.size.x = hedef_w


func boss_faz_goster(faz: int) -> void:
	if _boss_faz_rozet == null:
		return
	if faz >= 2:
		_boss_faz_l.text = "FAZ %d" % faz if faz > 2 else "FAZ II"
		_boss_faz_rozet.visible = true
		_boss_faz_rozet.modulate = Color(1.6, 1.3, 1.0, 1.0)
		_boss_panel_stili.border_color = Color(0.98, 0.44, 0.18, 1.0)
		_boss_aktif.color = Color(0.86, 0.22, 0.12, 1.0)
		var tw := create_tween()
		tw.tween_property(_boss_faz_rozet, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_QUAD)
	else:
		_boss_faz_rozet.visible = false


func boss_cubugu_kapat() -> void:
	if _boss_kutu == null or not _boss_kutu.visible:
		return
	if is_instance_valid(_boss_giris_tw):
		_boss_giris_tw.kill()
	_boss_giris_tw = create_tween().set_parallel(true)
	_boss_giris_tw.tween_property(_boss_kutu, "position:y", 730.0, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_boss_giris_tw.tween_property(_boss_kutu, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD)
	_boss_giris_tw.set_parallel(false)
	_boss_giris_tw.tween_callback(func() -> void:
		_boss_kutu.visible = false
	)


func bitis_goster() -> void:
	if _bitis_kutu == null:
		return
	_giris_kartini_kapat(0.10)
	_bitis_kutu.visible = true
	_bitis_kutu.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_bitis_kutu, "modulate:a", 1.0, 0.35)
	if _bitis_dugme != null:
		_bitis_dugme.grab_focus()


# ---------------------------------------------------------------------------
# YARDIMCILAR
# ---------------------------------------------------------------------------

func _metin_golgele(l: Label, x_kayma: int, y_kayma: int) -> void:
	l.add_theme_color_override("font_shadow_color", RENK_GOLGE)
	l.add_theme_constant_override("shadow_offset_x", x_kayma)
	l.add_theme_constant_override("shadow_offset_y", y_kayma)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02, 0.88))
	l.add_theme_constant_override("outline_size", 2)


func _doku_yukle(yol: String) -> Texture2D:
	if ResourceLoader.exists(yol):
		var res: Resource = load(yol)
		if res is Texture2D:
			return res as Texture2D
	var mutlak := ProjectSettings.globalize_path(yol)
	if FileAccess.file_exists(mutlak):
		var img := Image.load_from_file(mutlak)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null


func _shader_yukle(yol: String) -> Shader:
	if ResourceLoader.exists(yol):
		var res: Resource = load(yol)
		if res is Shader:
			return res as Shader
	return null


func _ses_cal(ad: String) -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.call("cal", ad)
