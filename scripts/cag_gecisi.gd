extends Control

const A = preload("res://scripts/ayarlar.gd")

enum Asama { BABIL, GECIS, OZET }

const RENK_PANEL := Color(0.075, 0.06, 0.055, 0.90)
const RENK_PANEL_IC := Color(0.11, 0.088, 0.075, 0.84)
const RENK_BRONZ := Color(0.78, 0.60, 0.30, 0.94)
const RENK_ALTIN := Color(0.98, 0.82, 0.42, 1.0)
const RENK_GUMUS := Color(0.84, 0.90, 0.98, 1.0)
const RENK_HOVER := Color(0.24, 0.17, 0.11, 0.96)
const RENK_BASILI := Color(0.16, 0.11, 0.07, 0.98)
const RENK_METIN := Color(0.96, 0.91, 0.80, 1.0)
const RENK_SOLUK := Color(0.80, 0.72, 0.60, 1.0)
const RENK_GOLGE := Color(0.0, 0.0, 0.0, 0.88)

var _asama: Asama = Asama.BABIL
var _sahne_cerceve: Control
var _babil_gorsel: TextureRect
var _helenistik_gorsel: TextureRect
var _zaman_isilti: ColorRect
var _parcaciklar: CPUParticles2D
var _donem_damga: Label
var _atla_dugme: Button
var _altyazi_ana: Label
var _altyazi_alt: Label
var _ozet_kart: PanelContainer
var _yeniden_dugme: Button
var _gecis_perdesi: ColorRect

var _asama_tw: Tween
var _zoom_tw: Tween
var _altyazi_tw: Tween
var _gecis_suruyor: bool = false
var _giris_koruma: float = 0.45


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ortam_calistir()
	_duvar_resimleri_kur()
	_parcaciklar_kur()
	_sinema_seritleri_kur()
	_ozet_karti_kur()
	_acilis_perdesi_kur()
	_babil_asamasini_baslat()


func _process(delta: float) -> void:
	if _giris_koruma > 0.0:
		_giris_koruma = maxf(0.0, _giris_koruma - delta)


func _unhandled_input(event: InputEvent) -> void:
	if _gecis_suruyor or _giris_koruma > 0.0:
		return
	if _asama == Asama.OZET:
		return
	var atla := false
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("saldiri"):
		atla = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		atla = true
	if atla:
		_ses_cal("ui_tik")
		_ileri_atla()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# SAHNE KURULUMU
# ---------------------------------------------------------------------------

func _duvar_resimleri_kur() -> void:
	var temel := ColorRect.new()
	temel.set_anchors_preset(Control.PRESET_FULL_RECT)
	temel.color = Color(0.03, 0.025, 0.03, 1.0)
	add_child(temel)

	var kirpma := Control.new()
	kirpma.set_anchors_preset(Control.PRESET_FULL_RECT)
	kirpma.clip_contents = true
	kirpma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kirpma)

	_sahne_cerceve = Control.new()
	_sahne_cerceve.position = Vector2.ZERO
	_sahne_cerceve.size = Vector2(float(A.EKRAN_W), float(A.EKRAN_H))
	_sahne_cerceve.pivot_offset = Vector2(float(A.EKRAN_W) * 0.5, float(A.EKRAN_H) * 0.5)
	_sahne_cerceve.scale = Vector2(1.0, 1.0)
	_sahne_cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kirpma.add_child(_sahne_cerceve)

	_babil_gorsel = TextureRect.new()
	_babil_gorsel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_babil_gorsel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_babil_gorsel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_babil_gorsel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var babil_doku := _doku_yukle("res://assets/gorsel/gecis_kapi_babil.png")
	if babil_doku != null:
		_babil_gorsel.texture = babil_doku
	_sahne_cerceve.add_child(_babil_gorsel)

	_helenistik_gorsel = TextureRect.new()
	_helenistik_gorsel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_helenistik_gorsel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_helenistik_gorsel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_helenistik_gorsel.modulate.a = 0.0
	_helenistik_gorsel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var helen_doku := _doku_yukle("res://assets/gorsel/gecis_kapi_helenistik.png")
	if helen_doku != null:
		_helenistik_gorsel.texture = helen_doku
	_sahne_cerceve.add_child(_helenistik_gorsel)

	# Yüzyılların geçişini vurgulayan çok hafif ay-altın parıltı katmanı
	_zaman_isilti = ColorRect.new()
	_zaman_isilti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zaman_isilti.color = Color(0.92, 0.88, 0.78, 1.0)
	_zaman_isilti.modulate.a = 0.0
	_zaman_isilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kirpma.add_child(_zaman_isilti)


func _parcaciklar_kur() -> void:
	_parcaciklar = CPUParticles2D.new()
	_parcaciklar.position = Vector2(float(A.EKRAN_W) * 0.5, 420.0)
	_parcaciklar.amount = 28
	_parcaciklar.lifetime = 7.5
	_parcaciklar.preprocess = 3.5
	_parcaciklar.texture = _yumusak_daire_dokusu(12)
	_parcaciklar.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_parcaciklar.emission_rect_extents = Vector2(620.0, 240.0)
	_parcaciklar.direction = Vector2(0.25, -1.0)
	_parcaciklar.spread = 38.0
	_parcaciklar.gravity = Vector2(3.0, -7.0)
	_parcaciklar.initial_velocity_min = 6.0
	_parcaciklar.initial_velocity_max = 20.0
	_parcaciklar.scale_amount_min = 0.24
	_parcaciklar.scale_amount_max = 0.65
	_parcaciklar.modulate = Color(1.0, 0.78, 0.44, 0.62)
	add_child(_parcaciklar)


func _sinema_seritleri_kur() -> void:
	# Üst sinema şeridi (64px)
	var ust_bar := ColorRect.new()
	ust_bar.position = Vector2.ZERO
	ust_bar.size = Vector2(float(A.EKRAN_W), 64.0)
	ust_bar.color = Color(0.03, 0.024, 0.025, 0.96)
	add_child(ust_bar)

	var ust_cizgi := ColorRect.new()
	ust_cizgi.position = Vector2(0.0, 63.0)
	ust_cizgi.size = Vector2(float(A.EKRAN_W), 1.0)
	ust_cizgi.color = Color(0.78, 0.60, 0.30, 0.48)
	ust_cizgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ust_cizgi)

	_donem_damga = Label.new()
	_donem_damga.text = "MÖ 587 · BABİL KUŞATMASI · KUDÜS DIŞ KAPISI"
	_donem_damga.position = Vector2(34.0, 18.0)
	_donem_damga.size = Vector2(640.0, 28.0)
	_donem_damga.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_donem_damga.add_theme_font_size_override("font_size", 14)
	_donem_damga.add_theme_color_override("font_color", RENK_ALTIN)
	_metin_golgele(_donem_damga, 1, 2)
	add_child(_donem_damga)

	_atla_dugme = Button.new()
	_atla_dugme.text = "İleri / Atla  ▸"
	_atla_dugme.position = Vector2(float(A.EKRAN_W) - 186.0, 14.0)
	_atla_dugme.size = Vector2(154.0, 36.0)
	_atla_dugme.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var atla_n := StyleBoxFlat.new()
	atla_n.bg_color = Color(0.12, 0.09, 0.07, 0.85)
	atla_n.border_color = Color(0.78, 0.60, 0.30, 0.78)
	atla_n.set_border_width_all(1)
	atla_n.set_corner_radius_all(3)
	atla_n.content_margin_left = 12.0
	atla_n.content_margin_right = 12.0
	var atla_h := atla_n.duplicate() as StyleBoxFlat
	atla_h.bg_color = RENK_HOVER
	atla_h.border_color = RENK_ALTIN
	_atla_dugme.add_theme_stylebox_override("normal", atla_n)
	_atla_dugme.add_theme_stylebox_override("hover", atla_h)
	_atla_dugme.add_theme_stylebox_override("focus", atla_h)
	_atla_dugme.add_theme_stylebox_override("pressed", atla_n)
	_atla_dugme.add_theme_font_size_override("font_size", 13)
	_atla_dugme.add_theme_color_override("font_color", RENK_METIN)
	_atla_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_ileri_atla()
	)
	add_child(_atla_dugme)

	# Alt sinema şeridi (92px) — altyazılar için
	var alt_bar := ColorRect.new()
	alt_bar.position = Vector2(0.0, float(A.EKRAN_H) - 92.0)
	alt_bar.size = Vector2(float(A.EKRAN_W), 92.0)
	alt_bar.color = Color(0.03, 0.024, 0.025, 0.96)
	alt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alt_bar)

	var alt_cizgi := ColorRect.new()
	alt_cizgi.position = Vector2(0.0, float(A.EKRAN_H) - 92.0)
	alt_cizgi.size = Vector2(float(A.EKRAN_W), 1.0)
	alt_cizgi.color = Color(0.78, 0.60, 0.30, 0.48)
	alt_cizgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alt_cizgi)

	var yazi_kutu := VBoxContainer.new()
	yazi_kutu.position = Vector2(80.0, float(A.EKRAN_H) - 84.0)
	yazi_kutu.size = Vector2(float(A.EKRAN_W) - 160.0, 76.0)
	yazi_kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	yazi_kutu.add_theme_constant_override("separation", 4)
	yazi_kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(yazi_kutu)

	_altyazi_ana = Label.new()
	_altyazi_ana.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altyazi_ana.add_theme_font_size_override("font_size", 21)
	_altyazi_ana.add_theme_color_override("font_color", RENK_METIN)
	_metin_golgele(_altyazi_ana, 1, 2)
	_altyazi_ana.modulate.a = 0.0
	_altyazi_ana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yazi_kutu.add_child(_altyazi_ana)

	_altyazi_alt = Label.new()
	_altyazi_alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altyazi_alt.add_theme_font_size_override("font_size", 13)
	_altyazi_alt.add_theme_color_override("font_color", RENK_SOLUK)
	_metin_golgele(_altyazi_alt, 1, 1)
	_altyazi_alt.modulate.a = 0.0
	_altyazi_alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yazi_kutu.add_child(_altyazi_alt)


func _ozet_karti_kur() -> void:
	_ozet_kart = PanelContainer.new()
	_ozet_kart.position = Vector2(768.0, 78.0)
	_ozet_kart.custom_minimum_size = Vector2(472.0, 0.0)
	_ozet_kart.size = Vector2(472.0, 470.0)
	_ozet_kart.visible = false
	_ozet_kart.modulate.a = 0.0

	var kart_st := StyleBoxFlat.new()
	kart_st.bg_color = RENK_PANEL
	kart_st.border_color = RENK_BRONZ
	kart_st.set_border_width_all(2)
	kart_st.border_width_left = 4
	kart_st.set_corner_radius_all(5)
	kart_st.content_margin_left = 20.0
	kart_st.content_margin_right = 20.0
	kart_st.content_margin_top = 14.0
	kart_st.content_margin_bottom = 14.0
	kart_st.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	kart_st.shadow_size = 16
	kart_st.shadow_offset = Vector2(-4.0, 6.0)
	# Bütün mühürler toplandıysa kart altın çerçeve alır.
	var ozet: Dictionary = _kosu_ozeti_oku()
	var altin_cerceve := int(ozet.get("muhur_toplam", 0)) > 0 and int(ozet.get("muhur_sayi", 0)) >= int(ozet.get("muhur_toplam", 0))
	if altin_cerceve:
		kart_st.border_color = RENK_ALTIN
		kart_st.set_border_width_all(5)
		kart_st.shadow_color = Color(0.98, 0.74, 0.30, 0.42)
	_ozet_kart.add_theme_stylebox_override("panel", kart_st)
	add_child(_ozet_kart)

	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 8)
	_ozet_kart.add_child(sutun)

	var ust_etiket := Label.new()
	ust_etiket.text = "DEMO %s · BÖLÜM I TAMAMLANDI%s" % [_surum(), " · BÜTÜN MÜHÜRLER ✦" if altin_cerceve else ""]
	ust_etiket.add_theme_font_size_override("font_size", 12)
	ust_etiket.add_theme_color_override("font_color", RENK_ALTIN)
	_metin_golgele(ust_etiket, 1, 1)
	sutun.add_child(ust_etiket)

	var baslik := Label.new()
	baslik.text = "SIRADAKİ DÖNEM:\nHELENİSTİK KUDÜS · MÖ 2. YÜZYIL"
	baslik.add_theme_font_size_override("font_size", 18)
	baslik.add_theme_color_override("font_color", RENK_GUMUS)
	_metin_golgele(baslik, 1, 2)
	sutun.add_child(baslik)

	var ayirici := ColorRect.new()
	ayirici.custom_minimum_size = Vector2(0.0, 2.0)
	ayirici.color = Color(0.78, 0.60, 0.30, 0.72)
	sutun.add_child(ayirici)

	# Koşu özeti istatistikleri (V0.2: 2x2, V0.4: 3x2 ızgara)
	var sure_sn: float = float(_ozet_al(ozet, ["sure", "sure_sn", "gecen_sure", "sure_saniye"], 0.0))
	var dakika: int = int(sure_sn) / 60
	var saniye: int = int(sure_sn) % 60
	var sure_yazi := "%02d:%02d" % [dakika, saniye]

	var alinan_hasar: int = int(_ozet_al(ozet, ["hasar_alindi", "alinan_hasar", "hasar", "toplam_hasar"], 0))
	var yenilen: int = int(_ozet_al(ozet, ["dusman_yenildi", "yenilen_savunucu", "yenilen_dusman", "dusman_sayisi", "oldurulen", "yenilen"], 0))
	var yazit_var: Variant = _ozet_al(ozet, ["gizli_bulundu", "gizli_yazit", "yazit_bulundu", "gizli", "sir_bulundu"], false)
	var yazit_bulundu: bool = bool(yazit_var)

	var ist_baslik := Label.new()
	ist_baslik.text = "KOŞU ÖZETİ"
	ist_baslik.add_theme_font_size_override("font_size", 12)
	ist_baslik.add_theme_color_override("font_color", RENK_SOLUK)
	sutun.add_child(ist_baslik)

	var izgara := GridContainer.new()
	izgara.columns = 3 if ozet.has("muhur_toplam") else 2
	izgara.add_theme_constant_override("h_separation", 10)
	izgara.add_theme_constant_override("v_separation", 10)
	sutun.add_child(izgara)

	izgara.add_child(_stat_kutu_yap("Süre", sure_yazi, RENK_METIN))
	izgara.add_child(_stat_kutu_yap("Alınan Hasar", str(alinan_hasar), Color(0.95, 0.62, 0.50, 1.0) if alinan_hasar > 0 else RENK_ALTIN))
	izgara.add_child(_stat_kutu_yap("Yenilen Savunucu", str(yenilen), RENK_METIN))
	izgara.add_child(_stat_kutu_yap(
		"Gizli Yazıt",
		"%d / %d" % [ozet["gizli_sayi"], ozet["gizli_toplam"]] if ozet.has("gizli_sayi") else "Bulundu ✦" if yazit_bulundu else "Keşfedilmedi",
		RENK_ALTIN if yazit_bulundu else RENK_SOLUK
	))
	if ozet.has("muhur_toplam"):
		var muhur := int(ozet.get("muhur_sayi", 0))
		izgara.add_child(_stat_kutu_yap("Mühür", "%d / %d%s" % [muhur, int(ozet["muhur_toplam"]), " ✦" if altin_cerceve else ""], RENK_ALTIN if muhur > 0 else RENK_SOLUK))
		var olum := int(ozet.get("olum_sayisi", 0))
		izgara.add_child(_stat_kutu_yap("Ölüm", str(olum), RENK_METIN if olum > 0 else RENK_ALTIN))

	# H1 / H2 Tarihî ve Kurgu Notu kutusu
	var not_kutu := PanelContainer.new()
	var n_st := StyleBoxFlat.new()
	n_st.bg_color = Color(0.11, 0.085, 0.07, 0.88)
	n_st.border_color = Color(0.68, 0.52, 0.28, 0.72)
	n_st.set_border_width_all(1)
	n_st.border_width_left = 3
	n_st.set_corner_radius_all(4)
	n_st.content_margin_left = 12.0
	n_st.content_margin_right = 12.0
	n_st.content_margin_top = 10.0
	n_st.content_margin_bottom = 10.0
	not_kutu.add_theme_stylebox_override("panel", n_st)
	sutun.add_child(not_kutu)

	var not_ic := VBoxContainer.new()
	not_ic.add_theme_constant_override("separation", 5)
	not_kutu.add_child(not_ic)

	var not_baslik := Label.new()
	not_baslik.text = "TARİHÎ BAĞLAM VE KURGU NOTU"
	not_baslik.add_theme_font_size_override("font_size", 11)
	not_baslik.add_theme_color_override("font_color", RENK_ALTIN)
	not_ic.add_child(not_baslik)

	var not_metin := Label.new()
	not_metin.text = "Tarihî Bağlam: Babil Kralı II. Nebukadnezar'ın MÖ 587/586 Kudüs kuşatması tarihî bir olaydır.\nKurgu: Oynanan adsız asker, Sur Komutanı karşılaşması ve ara çatışmalar oyun anlatısı için kurgulanmıştır."
	not_metin.custom_minimum_size = Vector2(400.0, 0.0)
	not_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	not_metin.add_theme_font_size_override("font_size", 11)
	not_metin.add_theme_color_override("font_color", Color(0.88, 0.82, 0.72, 0.96))
	not_ic.add_child(not_metin)

	var bos := Control.new()
	bos.custom_minimum_size = Vector2(0.0, 4.0)
	sutun.add_child(bos)

	# Eylem düğmeleri
	var dugmeler := HBoxContainer.new()
	dugmeler.add_theme_constant_override("separation", 12)
	dugmeler.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_child(dugmeler)

	_yeniden_dugme = _dugme_olustur(dugmeler, "Bölümü Yeniden Oyna", true)
	_yeniden_dugme.pressed.connect(_yeniden_oyna_basildi)

	var ana_menu := _dugme_olustur(dugmeler, "Ana Menü", false)
	ana_menu.pressed.connect(_ana_menu_basildi)


func _stat_kutu_yap(baslik: String, deger: String, deger_renk: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = RENK_PANEL_IC
	st.border_color = Color(0.56, 0.43, 0.24, 0.56)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 6.0
	st.content_margin_bottom = 6.0
	p.add_theme_stylebox_override("panel", st)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)

	var b := Label.new()
	b.text = baslik
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", RENK_SOLUK)
	v.add_child(b)

	var d := Label.new()
	d.text = deger
	d.add_theme_font_size_override("font_size", 16)
	d.add_theme_color_override("font_color", deger_renk)
	_metin_golgele(d, 1, 2)
	v.add_child(d)
	return p


func _acilis_perdesi_kur() -> void:
	_gecis_perdesi = ColorRect.new()
	_gecis_perdesi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gecis_perdesi.color = Color(0.02, 0.02, 0.02, 1.0)
	_gecis_perdesi.modulate.a = 1.0
	_gecis_perdesi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gecis_perdesi)

	var tw := create_tween()
	tw.tween_property(_gecis_perdesi, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------------------
# SİNEMATİK ZAMAN AKIŞI
# ---------------------------------------------------------------------------

func _babil_asamasini_baslat() -> void:
	_asama = Asama.BABIL
	_altyazi_goster(
		"MÖ 587 — Dış surlar düştü. Şehir sessizliğe büründü...",
		"Devam etmek için Boşluk, Enter veya tıklama ile atlayabilirsin"
	)

	# Yavaş Ken Burns yakınlaşma (1.00 -> 1.055)
	_zoom_tw = create_tween()
	_zoom_tw.tween_property(_sahne_cerceve, "scale", Vector2(1.055, 1.055), 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_asama_tw = create_tween()
	_asama_tw.tween_interval(3.0)
	_asama_tw.tween_callback(_gecis_baslat)


func _gecis_baslat() -> void:
	if _asama != Asama.BABIL:
		return
	_asama = Asama.GECIS
	if is_instance_valid(_asama_tw):
		_asama_tw.kill()

	_altyazi_goster(
		"Yüzyıllar geçer... Aynı taşlar, yeni bir çağın eşiğinde.",
		"MÖ 587  →  MÖ 2. YÜZYIL"
	)

	# 2.6 saniyelik duvar resmi çapraz geçişi (Babil -> Helenistik Kudüs)
	_asama_tw = create_tween()
	_asama_tw.set_parallel(true)
	_asama_tw.tween_property(_helenistik_gorsel, "modulate:a", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_asama_tw.tween_property(_parcaciklar, "modulate", Color(0.76, 0.86, 1.0, 0.56), 2.6).set_trans(Tween.TRANS_SINE)
	_asama_tw.tween_property(_donem_damga, "modulate:a", 0.0, 0.6)

	# Geçiş ortasında ince ay ışığı parıltısı
	var isilti_tw := create_tween()
	isilti_tw.tween_property(_zaman_isilti, "modulate:a", 0.14, 1.25).set_trans(Tween.TRANS_SINE)
	isilti_tw.tween_property(_zaman_isilti, "modulate:a", 0.0, 1.35).set_trans(Tween.TRANS_SINE)

	# Damgayı ve ikinci başlığı geçiş içinde güncelle
	var damga_tw := create_tween()
	damga_tw.tween_interval(0.75)
	damga_tw.tween_callback(func() -> void:
		_donem_damga.text = "MÖ 2. YÜZYIL · HELENİSTİK KUDÜS · AYNI KAPI"
		_donem_damga.add_theme_color_override("font_color", RENK_GUMUS)
	)
	damga_tw.tween_property(_donem_damga, "modulate:a", 1.0, 0.75)

	_asama_tw.set_parallel(false)
	_asama_tw.tween_callback(func() -> void:
		_altyazi_goster(
			"SIRADAKİ DÖNEM: HELENİSTİK KUDÜS · MÖ 2. YÜZYIL",
			"Aynı taşlar, yeni meşaleler altında yeniden yükseliyor..."
		)
	)
	_asama_tw.tween_interval(1.3)
	_asama_tw.tween_callback(_ozet_goster)


func _ozet_goster() -> void:
	if _asama == Asama.OZET:
		return
	_asama = Asama.OZET
	if is_instance_valid(_asama_tw):
		_asama_tw.kill()
	if is_instance_valid(_zoom_tw):
		_zoom_tw.kill()

	_helenistik_gorsel.modulate.a = 1.0
	_zaman_isilti.modulate.a = 0.0
	_donem_damga.text = "MÖ 2. YÜZYIL · HELENİSTİK KUDÜS"
	_donem_damga.add_theme_color_override("font_color", RENK_GUMUS)
	_donem_damga.modulate.a = 1.0
	_atla_dugme.visible = false

	_altyazi_goster(
		"SIRADAKİ DÖNEM: HELENİSTİK KUDÜS · MÖ 2. YÜZYIL",
		"Kudüs — Babil Demo %s oynadığın için teşekkürler" % _surum()
	)

	# Kapı kemerini sol odak noktasına nazikçe kaydır, sağda özet kartını aç
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_sahne_cerceve, "scale", Vector2(1.16, 1.16), 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sahne_cerceve, "position:x", -88.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_ozet_kart.visible = true
	_ozet_kart.reset_size()
	_ozet_kart.modulate.a = 0.0
	_ozet_kart.position.x = 804.0
	tw.tween_property(_ozet_kart, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_ozet_kart, "position:x", 768.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if _yeniden_dugme != null:
			_yeniden_dugme.grab_focus()
	)


func _ileri_atla() -> void:
	if _asama == Asama.BABIL:
		_gecis_baslat()
	elif _asama == Asama.GECIS:
		_ozet_goster()


func _altyazi_goster(ana: String, alt: String) -> void:
	if is_instance_valid(_altyazi_tw):
		_altyazi_tw.kill()
	_altyazi_tw = create_tween()
	_altyazi_tw.tween_property(_altyazi_ana, "modulate:a", 0.0, 0.22)
	_altyazi_tw.parallel().tween_property(_altyazi_alt, "modulate:a", 0.0, 0.22)
	_altyazi_tw.tween_callback(func() -> void:
		_altyazi_ana.text = ana
		_altyazi_alt.text = alt
	)
	_altyazi_tw.tween_property(_altyazi_ana, "modulate:a", 1.0, 0.45)
	_altyazi_tw.parallel().tween_property(_altyazi_alt, "modulate:a", 0.92, 0.45)


# ---------------------------------------------------------------------------
# DÜĞME EYLEMLERİ & YARDIMCILAR
# ---------------------------------------------------------------------------

func _yeniden_oyna_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		kayit.set("devam_yukle", false)
	_sahneye_gec(str(_kosu_ozeti_oku().get("sahne", "res://scenes/babil_v02.tscn")))


# Hangi demo bitirildiyse onun sürümü (V0.2 özeti bu alanı yazmaz).
func _surum() -> String:
	return str(_kosu_ozeti_oku().get("surum", "V0.2"))


func _ana_menu_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	_sahneye_gec("res://scenes/ana_menu.tscn")


func _sahneye_gec(yol: String) -> void:
	_gecis_suruyor = true
	var hedef := yol
	if not ResourceLoader.exists(hedef) and ResourceLoader.exists("res://scenes/babil_v01.tscn"):
		hedef = "res://scenes/babil_v01.tscn"
	var tw := create_tween()
	tw.tween_property(_gecis_perdesi, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(hedef)
	)


func _dugme_olustur(ebeveyn: Control, metin: String, vurgu: bool) -> Button:
	var b := Button.new()
	b.text = metin
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 44.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.10, 0.08, 0.92) if not vurgu else Color(0.19, 0.13, 0.085, 0.96)
	normal.border_color = RENK_BRONZ if not vurgu else Color(0.94, 0.76, 0.38, 1.0)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 3
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	normal.content_margin_top = 8.0
	normal.content_margin_bottom = 8.0

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = RENK_HOVER
	hover.border_color = RENK_ALTIN

	var basili := normal.duplicate() as StyleBoxFlat
	basili.bg_color = RENK_BASILI

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", basili)

	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", RENK_METIN if not vurgu else Color(1.0, 0.92, 0.68, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78, 1.0))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.78, 1.0))
	b.add_theme_color_override("font_pressed_color", RENK_ALTIN)
	ebeveyn.add_child(b)
	return b


func _kosu_ozeti_oku() -> Dictionary:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		var ozet: Variant = kayit.get("son_kosu_ozet")
		if ozet is Dictionary:
			return ozet as Dictionary
	return {}


func _ozet_al(ozet: Dictionary, anahtarlar: Array[String], varsayilan: Variant) -> Variant:
	for a in anahtarlar:
		if ozet.has(a):
			return ozet[a]
	return varsayilan


func _metin_golgele(l: Label, x_kayma: int, y_kayma: int) -> void:
	l.add_theme_color_override("font_shadow_color", RENK_GOLGE)
	l.add_theme_constant_override("shadow_offset_x", x_kayma)
	l.add_theme_constant_override("shadow_offset_y", y_kayma)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02, 0.88))
	l.add_theme_constant_override("outline_size", 2)


func _yumusak_daire_dokusu(boyut: int) -> Texture2D:
	var img := Image.create(boyut, boyut, false, Image.FORMAT_RGBA8)
	var merkez := float(boyut - 1) * 0.5
	var yaricap := maxf(merkez, 1.0)
	for y in boyut:
		for x in boyut:
			var d := Vector2(float(x) - merkez, float(y) - merkez).length() / yaricap
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(img)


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


func _ses_cal(ad: String) -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.call("cal", ad)


func _ortam_calistir() -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("ortam_baslat"):
		ses.call("ortam_baslat", "ortam_babil")
