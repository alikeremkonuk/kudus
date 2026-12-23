extends Control

const A = preload("res://scripts/ayarlar.gd")

const SAHNE_V02 := "res://scenes/babil_v02.tscn"
const SAHNE_V04 := "res://scenes/babil_v04.tscn"
const V04 = preload("res://scripts/babil_v04_veri.gd")   # yalnız kontrol noktası ve mühür sayısı için

const RENK_PANEL := Color(0.09, 0.07, 0.06, 0.90)
const RENK_PANEL_KOYU := Color(0.06, 0.045, 0.04, 0.94)
const RENK_BRONZ := Color(0.78, 0.60, 0.30, 0.94)
const RENK_ALTIN_PARLAK := Color(0.98, 0.82, 0.42, 1.0)
const RENK_HOVER := Color(0.24, 0.17, 0.11, 0.96)
const RENK_BASILI := Color(0.16, 0.11, 0.07, 0.98)
const RENK_LACIVERT := Color(0.18, 0.38, 0.72, 0.95)
const RENK_METIN := Color(0.96, 0.91, 0.80, 1.0)
const RENK_METIN_SOLUK := Color(0.80, 0.71, 0.58, 1.0)
const RENK_GOLGE := Color(0.0, 0.0, 0.0, 0.85)

var _arkaplan: TextureRect
var _kontroller_modal: Control
var _kontroller_kapat_dugme: Button
var _kontroller_ac_dugme: Button
var _ilk_odak: Button
var _gecis_perdesi: ColorRect
var _gecis_suruyor := false


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ortam_baslat()
	_arkaplan_kur()
	_parcaciklar_kur()
	_atmosfer_karartma_kur()
	_menu_sutunu_kur()
	_alt_bilgi_kur()
	_kontroller_modali_kur()
	_gecis_perdesi_kur()

	if _ilk_odak != null:
		_ilk_odak.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _gecis_suruyor:
		return
	if _kontroller_modal != null and _kontroller_modal.visible:
		if event.is_action_pressed("duraklat") or event.is_action_pressed("ui_cancel"):
			_ses_cal("ui_tik")
			_kontroller_kapat()
			get_viewport().set_input_as_handled()


func _arkaplan_kur() -> void:
	var temel := ColorRect.new()
	temel.set_anchors_preset(Control.PRESET_FULL_RECT)
	temel.color = Color(0.05, 0.04, 0.04, 1.0)
	add_child(temel)

	var cerceve := Control.new()
	cerceve.set_anchors_preset(Control.PRESET_FULL_RECT)
	cerceve.clip_contents = true
	cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cerceve)

	_arkaplan = TextureRect.new()
	_arkaplan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arkaplan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arkaplan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_arkaplan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arkaplan.pivot_offset = Vector2(float(A.EKRAN_W) * 0.5, float(A.EKRAN_H) * 0.5)
	_arkaplan.scale = Vector2(1.02, 1.02)

	var doku: Texture2D = _doku_yukle("res://assets/gorsel/menu_arkaplan.png")
	if doku != null:
		_arkaplan.texture = doku
	else:
		# Görsel bulunamazsa gün batımı yedek arka plan
		var yedek := ColorRect.new()
		yedek.set_anchors_preset(Control.PRESET_FULL_RECT)
		yedek.color = Color(0.24, 0.14, 0.10, 1.0)
		cerceve.add_child(yedek)
	cerceve.add_child(_arkaplan)

	# Yavaş nefes alan Ken Burns yakınlaşma
	var tw := create_tween().set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_arkaplan, "scale", Vector2(1.065, 1.065), 11.0)
	tw.tween_property(_arkaplan, "scale", Vector2(1.015, 1.015), 11.0)


func _parcaciklar_kur() -> void:
	var yumusak_doku: Texture2D = _yumusak_daire_dokusu(14)

	# Altın gün batımı toz zerreleri
	var toz := CPUParticles2D.new()
	toz.position = Vector2(540.0, 520.0)
	toz.amount = 34
	toz.lifetime = 8.5
	toz.preprocess = 4.0
	toz.texture = yumusak_doku
	toz.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	toz.emission_rect_extents = Vector2(640.0, 320.0)
	toz.direction = Vector2(0.65, -0.55)
	toz.spread = 32.0
	toz.gravity = Vector2(4.0, -6.0)
	toz.initial_velocity_min = 8.0
	toz.initial_velocity_max = 26.0
	toz.scale_amount_min = 0.28
	toz.scale_amount_max = 0.78
	var toz_grad := Gradient.new()
	toz_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	toz_grad.colors = PackedColorArray([
		Color(1.0, 0.86, 0.50, 0.0),
		Color(1.0, 0.84, 0.46, 0.52),
		Color(0.98, 0.72, 0.34, 0.36),
		Color(0.95, 0.60, 0.22, 0.0),
	])
	toz.color_ramp = toz_grad
	add_child(toz)

	# Kuşatma kampından yükselen sıcak kor kıvılcımları
	var kor := CPUParticles2D.new()
	kor.position = Vector2(260.0, 710.0)
	kor.amount = 18
	kor.lifetime = 5.2
	kor.preprocess = 2.5
	kor.texture = yumusak_doku
	kor.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	kor.emission_rect_extents = Vector2(280.0, 30.0)
	kor.direction = Vector2(0.45, -1.0)
	kor.spread = 24.0
	kor.gravity = Vector2(10.0, -18.0)
	kor.initial_velocity_min = 24.0
	kor.initial_velocity_max = 58.0
	kor.scale_amount_min = 0.22
	kor.scale_amount_max = 0.54
	var kor_grad := Gradient.new()
	kor_grad.offsets = PackedFloat32Array([0.0, 0.20, 0.70, 1.0])
	kor_grad.colors = PackedColorArray([
		Color(1.0, 0.68, 0.24, 0.0),
		Color(1.0, 0.56, 0.18, 0.78),
		Color(0.92, 0.32, 0.12, 0.45),
		Color(0.65, 0.16, 0.06, 0.0),
	])
	kor.color_ramp = kor_grad
	add_child(kor)


func _atmosfer_karartma_kur() -> void:
	# Sol taraftan sağa doğru eriyen dumanlı sepya örtü (Kudüs surları sağda tamamen açık kalır)
	var sol_grad := Gradient.new()
	sol_grad.offsets = PackedFloat32Array([0.0, 0.34, 0.54, 0.76, 1.0])
	sol_grad.colors = PackedColorArray([
		Color(0.05, 0.035, 0.03, 0.84),
		Color(0.06, 0.04, 0.04, 0.72),
		Color(0.06, 0.04, 0.04, 0.28),
		Color(0.06, 0.04, 0.04, 0.0),
		Color(0.06, 0.04, 0.04, 0.0),
	])
	var sol_doku := GradientTexture2D.new()
	sol_doku.gradient = sol_grad
	sol_doku.width = 512
	sol_doku.height = 16
	sol_doku.fill_from = Vector2(0.0, 0.5)
	sol_doku.fill_to = Vector2(1.0, 0.5)

	var sol_ortu := TextureRect.new()
	sol_ortu.set_anchors_preset(Control.PRESET_FULL_RECT)
	sol_ortu.texture = sol_doku
	sol_ortu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sol_ortu.stretch_mode = TextureRect.STRETCH_SCALE
	sol_ortu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sol_ortu)

	# Alt kenarda ince sinematik gölge
	var alt_grad := Gradient.new()
	alt_grad.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	alt_grad.colors = PackedColorArray([
		Color(0.04, 0.03, 0.03, 0.0),
		Color(0.04, 0.03, 0.03, 0.0),
		Color(0.04, 0.03, 0.03, 0.62),
	])
	var alt_doku := GradientTexture2D.new()
	alt_doku.gradient = alt_grad
	alt_doku.width = 16
	alt_doku.height = 256
	alt_doku.fill_from = Vector2(0.5, 0.0)
	alt_doku.fill_to = Vector2(0.5, 1.0)

	var alt_ortu := TextureRect.new()
	alt_ortu.set_anchors_preset(Control.PRESET_FULL_RECT)
	alt_ortu.texture = alt_doku
	alt_ortu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	alt_ortu.stretch_mode = TextureRect.STRETCH_SCALE
	alt_ortu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alt_ortu)


func _menu_sutunu_kur() -> void:
	var dis := MarginContainer.new()
	dis.position = Vector2(72.0, 62.0)
	dis.size = Vector2(468.0, 600.0)
	dis.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(dis)

	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 10)
	sutun.alignment = BoxContainer.ALIGNMENT_BEGIN
	dis.add_child(sutun)

	# Stüdyo üst başlığı
	var ust_yazi := Label.new()
	ust_yazi.text = "CLADIO POLIS STUDIO"
	ust_yazi.add_theme_font_size_override("font_size", 13)
	ust_yazi.add_theme_color_override("font_color", Color(0.86, 0.69, 0.40, 0.95))
	_metin_golgele(ust_yazi, 1, 2)
	sutun.add_child(ust_yazi)

	# Ana başlık: KUDÜS
	var baslik := Label.new()
	baslik.text = "KUDÜS"
	baslik.add_theme_font_size_override("font_size", 76)
	baslik.add_theme_color_override("font_color", Color(0.99, 0.87, 0.52, 1.0))
	baslik.add_theme_color_override("font_outline_color", Color(0.14, 0.08, 0.04, 0.96))
	baslik.add_theme_constant_override("outline_size", 6)
	baslik.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	baslik.add_theme_constant_override("shadow_offset_x", 3)
	baslik.add_theme_constant_override("shadow_offset_y", 5)
	sutun.add_child(baslik)

	# Süslü bronz-altın ayırıcı çizgi
	sutun.add_child(_altin_ayirici_yap(390.0))

	# Alt başlık
	var alt_baslik := Label.new()
	alt_baslik.text = "BÖLÜM I · BABİL KUŞATMASI · MÖ 587"
	alt_baslik.add_theme_font_size_override("font_size", 16)
	alt_baslik.add_theme_color_override("font_color", RENK_METIN)
	_metin_golgele(alt_baslik, 2, 3)
	sutun.add_child(alt_baslik)

	# Sürüm rozeti
	var rozet_kutu := HBoxContainer.new()
	rozet_kutu.add_theme_constant_override("separation", 8)
	sutun.add_child(rozet_kutu)

	var rozet := PanelContainer.new()
	var rozet_st := StyleBoxFlat.new()
	rozet_st.bg_color = Color(0.11, 0.14, 0.22, 0.82)
	rozet_st.border_color = Color(0.76, 0.58, 0.30, 0.85)
	rozet_st.set_border_width_all(1)
	rozet_st.border_width_left = 3
	rozet_st.set_corner_radius_all(3)
	rozet_st.content_margin_left = 12.0
	rozet_st.content_margin_right = 12.0
	rozet_st.content_margin_top = 4.0
	rozet_st.content_margin_bottom = 4.0
	rozet.add_theme_stylebox_override("panel", rozet_st)
	rozet_kutu.add_child(rozet)

	var rozet_yazi := Label.new()
	rozet_yazi.text = "Demo V0.4 — Oynanabilir Kesit"
	rozet_yazi.add_theme_font_size_override("font_size", 13)
	rozet_yazi.add_theme_color_override("font_color", Color(0.95, 0.83, 0.52, 1.0))
	_metin_golgele(rozet_yazi, 1, 2)
	rozet.add_child(rozet_yazi)

	# Başlık ile düğmeler arası nefes boşluğu
	var bosluk := Control.new()
	bosluk.custom_minimum_size = Vector2(0.0, 26.0)
	sutun.add_child(bosluk)

	# Düğme listesi
	var dugme_kutusu := VBoxContainer.new()
	dugme_kutusu.add_theme_constant_override("separation", 12)
	sutun.add_child(dugme_kutusu)

	var kayit_var: bool = _kayit_var_mi()
	var anim_sira := 0

	if kayit_var:
		var devam_sarmal := VBoxContainer.new()
		devam_sarmal.add_theme_constant_override("separation", 4)
		dugme_kutusu.add_child(devam_sarmal)

		var devam := _dugme_olustur(devam_sarmal, "Devam Et (Kayıttan)", true)
		devam.pressed.connect(_devam_basildi)
		_ilk_odak = devam

		var ozet_metin: String = _kayit_alt_bilgisi()
		if ozet_metin != "":
			var kayit_alt := Label.new()
			kayit_alt.text = "   ✦  " + ozet_metin
			kayit_alt.add_theme_font_size_override("font_size", 12)
			kayit_alt.add_theme_color_override("font_color", Color(0.92, 0.78, 0.46, 0.92))
			_metin_golgele(kayit_alt, 1, 2)
			devam_sarmal.add_child(kayit_alt)

		_giris_animasyonu(devam_sarmal, anim_sira)
		anim_sira += 1

	# Eski sürümün kaydı silinmez, yalnız haber verilir.
	if _v03_kaydi_var():
		var eski_not := Label.new()
		eski_not.text = "   V0.3 kaydıyla bu sürümde devam edilemez."
		eski_not.add_theme_font_size_override("font_size", 12)
		eski_not.add_theme_color_override("font_color", RENK_METIN_SOLUK)
		_metin_golgele(eski_not, 1, 2)
		dugme_kutusu.add_child(eski_not)

	var yeni_oyun := _dugme_olustur(dugme_kutusu, "Yeni Oyun", not kayit_var)
	yeni_oyun.pressed.connect(_yeni_oyun_basildi)
	if _ilk_odak == null:
		_ilk_odak = yeni_oyun
	_giris_animasyonu(yeni_oyun, anim_sira)
	anim_sira += 1

	_kontroller_ac_dugme = _dugme_olustur(dugme_kutusu, "Kontroller", false)
	_kontroller_ac_dugme.pressed.connect(_kontroller_ac)
	_giris_animasyonu(_kontroller_ac_dugme, anim_sira)
	anim_sira += 1

	var eski := _dugme_olustur(dugme_kutusu, "Eski Demo (V0.2)", false)
	eski.pressed.connect(_eski_demo_basildi)
	_giris_animasyonu(eski, anim_sira)
	anim_sira += 1

	# Tarayıcıda oyun kendi sekmesini kapatamaz; düğme gösterilmez.
	if not OS.has_feature("web"):
		var cikis := _dugme_olustur(dugme_kutusu, "Çıkış", false)
		cikis.pressed.connect(_cikis_basildi)
		_giris_animasyonu(cikis, anim_sira)


func _alt_bilgi_kur() -> void:
	var alt := Label.new()
	alt.text = "MÖ 587 Kudüs Kuşatması · Tarihî Bağlam & Kurgu Anlatı"
	alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	alt.position = Vector2(640.0, float(A.EKRAN_H) - 36.0)
	alt.size = Vector2(604.0, 24.0)
	alt.add_theme_font_size_override("font_size", 12)
	alt.add_theme_color_override("font_color", Color(0.84, 0.74, 0.58, 0.78))
	_metin_golgele(alt, 1, 2)
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alt)


func _kontroller_modali_kur() -> void:
	_kontroller_modal = Control.new()
	_kontroller_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kontroller_modal.visible = false
	add_child(_kontroller_modal)

	var karartma := ColorRect.new()
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	karartma.color = Color(0.03, 0.02, 0.02, 0.74)
	karartma.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_ses_cal("ui_tik")
			_kontroller_kapat()
	)
	_kontroller_modal.add_child(karartma)

	var merkez := CenterContainer.new()
	merkez.set_anchors_preset(Control.PRESET_FULL_RECT)
	merkez.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kontroller_modal.add_child(merkez)

	var kart := PanelContainer.new()
	kart.custom_minimum_size = Vector2(1120.0, 0.0)
	kart.add_theme_stylebox_override("panel", _panel_stili(RENK_PANEL_KOYU, RENK_BRONZ, 2, 28.0, 24.0))
	merkez.add_child(kart)

	var ic := VBoxContainer.new()
	ic.add_theme_constant_override("separation", 12)
	kart.add_child(ic)

	var ust := Label.new()
	ust.text = "SAVAŞ VE HAREKET KILAVUZU"
	ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ust.add_theme_font_size_override("font_size", 12)
	ust.add_theme_color_override("font_color", Color(0.84, 0.68, 0.38, 0.92))
	ic.add_child(ust)

	var baslik := Label.new()
	baslik.text = "KONTROLLER"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 28)
	baslik.add_theme_color_override("font_color", RENK_ALTIN_PARLAK)
	_metin_golgele(baslik, 2, 3)
	ic.add_child(baslik)

	var cizgi_sarmal := CenterContainer.new()
	cizgi_sarmal.add_child(_altin_ayirici_yap(440.0))
	ic.add_child(cizgi_sarmal)

	var tablo := GridContainer.new()
	tablo.columns = 2
	tablo.add_theme_constant_override("h_separation", 10)
	tablo.add_theme_constant_override("v_separation", 8)
	ic.add_child(tablo)

	var satirlar: Array = [
		["A / D  ·  ← / →", "Hareket"],
		["W  ·  ↑", "Zıpla · Kenara ve halata tutun, tırman"],
		["S  ·  ↓", "Koşarken kay · Dururken çömel"],
		["Kenarda S basılı", "Sarkıp in"],
		["S + W", "Ahşap platformdan aşağı in"],
		["Halatta yön + W", "Yana atla (S: aşağı in)"],
		["Duvara yaslan + W", "Ahşap kaplı duvardan karşıya zıpla"],
		["Halkada A / D, W", "Salın, hızlan · W: bırakıp ileri uç"],
		["Oklu duvarda yön", "Koşarak zıpla: duvarda koş · W: ayrıl"],
		["Bezde W basılı", "Gerili bezden yükseğe fırla"],
		["Boşluk · Sol Tık · J", "3'lü kılıç kombosu (Khopesh)"],
		["Havada S + Boşluk", "Dalış saldırısı"],
		["Kayarken Boşluk", "Tekme: kalkanın dengesini bozar"],
		["Q · Sağ Tık · K", "Babil ciriti (3'lü sadak)"],
		["Shift · L", "Hızlı atılma, kısa dokunulmazlık"],
		["F", "Şalter çek / Yazıt oku"],
		["Esc", "Duraklat"],
	]

	for satir in satirlar:
		tablo.add_child(_kontrol_satiri_yap(str(satir[0]), str(satir[1])))

	var ara := Control.new()
	ara.custom_minimum_size = Vector2(0.0, 8.0)
	ic.add_child(ara)

	var alt_satir := CenterContainer.new()
	ic.add_child(alt_satir)

	_kontroller_kapat_dugme = _dugme_olustur(alt_satir, "Kapat", false, 200.0)
	_kontroller_kapat_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_kontroller_kapat()
	)


func _kontrol_satiri_yap(tus: String, aciklama: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.10, 0.08, 0.72)
	st.border_color = Color(0.52, 0.40, 0.22, 0.45)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 6.0
	st.content_margin_bottom = 6.0
	p.add_theme_stylebox_override("panel", st)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)

	var tus_panel := PanelContainer.new()
	tus_panel.custom_minimum_size = Vector2(176.0, 0.0)
	var tst := StyleBoxFlat.new()
	tst.bg_color = Color(0.19, 0.14, 0.09, 0.94)
	tst.border_color = Color(0.82, 0.64, 0.32, 0.85)
	tst.set_border_width_all(1)
	tst.border_width_bottom = 2
	tst.set_corner_radius_all(3)
	tst.content_margin_left = 8.0
	tst.content_margin_right = 8.0
	tst.content_margin_top = 3.0
	tst.content_margin_bottom = 3.0
	tus_panel.add_theme_stylebox_override("panel", tst)
	h.add_child(tus_panel)

	var tus_l := Label.new()
	tus_l.text = tus
	tus_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tus_l.add_theme_font_size_override("font_size", 13)
	tus_l.add_theme_color_override("font_color", RENK_ALTIN_PARLAK)
	tus_panel.add_child(tus_l)

	var acik_l := Label.new()
	acik_l.text = aciklama
	acik_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acik_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	acik_l.add_theme_font_size_override("font_size", 14)
	acik_l.add_theme_color_override("font_color", RENK_METIN)
	h.add_child(acik_l)

	return p


func _gecis_perdesi_kur() -> void:
	_gecis_perdesi = ColorRect.new()
	_gecis_perdesi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gecis_perdesi.color = Color(0.03, 0.02, 0.02, 1.0)
	_gecis_perdesi.modulate.a = 1.0
	_gecis_perdesi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gecis_perdesi)

	# Açılışta yumuşak perde kalkışı
	var tw := create_tween()
	tw.tween_property(_gecis_perdesi, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)


func _devam_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		kayit.set("devam_yukle", true)
	# V0.4 kaydı varsa oraya, yalnız V0.2 kaydı varsa eski demoya dön.
	_sahneye_gec(SAHNE_V04 if _v04_kaydi_var() or not _v02_kaydi_var() else SAHNE_V02)


func _yeni_oyun_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		kayit.set("devam_yukle", false)
	_sahneye_gec(SAHNE_V04)


func _eski_demo_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		kayit.set("devam_yukle", _v02_kaydi_var())
	_sahneye_gec(SAHNE_V02)


func _kontroller_ac() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	_kontroller_modal.visible = true
	_kontroller_modal.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_kontroller_modal, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD)
	if _kontroller_kapat_dugme != null:
		_kontroller_kapat_dugme.grab_focus()


func _kontroller_kapat() -> void:
	if _kontroller_modal == null or not _kontroller_modal.visible:
		return
	var tw := create_tween()
	tw.tween_property(_kontroller_modal, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_kontroller_modal.visible = false
		if _kontroller_ac_dugme != null:
			_kontroller_ac_dugme.grab_focus()
	)


func _cikis_basildi() -> void:
	if _gecis_suruyor:
		return
	_ses_cal("ui_tik")
	get_tree().quit()


func _sahneye_gec(yol: String) -> void:
	_gecis_suruyor = true
	var hedef := yol
	if not ResourceLoader.exists(hedef) and ResourceLoader.exists("res://scenes/babil_v01.tscn"):
		hedef = "res://scenes/babil_v01.tscn"
	var tw := create_tween()
	tw.tween_property(_gecis_perdesi, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(hedef)
	)


func _giris_animasyonu(kontrol: Control, sira: int) -> void:
	kontrol.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.10 + float(sira) * 0.08)
	tw.tween_property(kontrol, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _dugme_olustur(ebeveyn: Control, metin: String, vurgu: bool, genislik: float = 312.0) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(genislik, 48.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if genislik > 240.0 else HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.09, 0.07, 0.90) if not vurgu else Color(0.16, 0.11, 0.08, 0.93)
	normal.border_color = RENK_BRONZ if not vurgu else Color(0.92, 0.73, 0.36, 0.98)
	normal.set_border_width_all(2)
	normal.border_width_left = 4 if vurgu else 2
	normal.border_width_bottom = 3
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 22.0
	normal.content_margin_right = 22.0
	normal.content_margin_top = 10.0
	normal.content_margin_bottom = 10.0
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0.0, 3.0)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = RENK_HOVER
	hover.border_color = RENK_ALTIN_PARLAK
	hover.border_width_left = 5
	hover.shadow_color = Color(0.95, 0.72, 0.28, 0.25)
	hover.shadow_size = 8

	var basili := normal.duplicate() as StyleBoxFlat
	basili.bg_color = RENK_BASILI
	basili.border_color = Color(0.90, 0.70, 0.32, 1.0)
	basili.border_width_left = 5
	basili.shadow_size = 2

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", basili)

	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", RENK_METIN if not vurgu else Color(0.99, 0.90, 0.64, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.72, 1.0))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.72, 1.0))
	b.add_theme_color_override("font_pressed_color", RENK_ALTIN_PARLAK)
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.9))
	b.add_theme_constant_override("outline_size", 2)

	ebeveyn.add_child(b)
	return b


func _panel_stili(dolgu: Color, kenar: Color, kenar_kalinlik: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = dolgu
	st.border_color = kenar
	st.set_border_width_all(kenar_kalinlik)
	st.set_corner_radius_all(5)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	st.shadow_size = 14
	st.shadow_offset = Vector2(0.0, 6.0)
	return st


func _altin_ayirici_yap(genislik: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(genislik, 8.0)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	h.add_theme_constant_override("separation", 6)

	var sol := ColorRect.new()
	sol.custom_minimum_size = Vector2(genislik * 0.44, 2.0)
	sol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sol.color = Color(0.84, 0.66, 0.34, 0.92)
	h.add_child(sol)

	var elmas := ColorRect.new()
	elmas.custom_minimum_size = Vector2(6.0, 6.0)
	elmas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elmas.color = RENK_LACIVERT.lightened(0.25)
	h.add_child(elmas)

	var sag := ColorRect.new()
	sag.custom_minimum_size = Vector2(genislik * 0.44, 1.0)
	sag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sag.color = Color(0.76, 0.58, 0.28, 0.55)
	h.add_child(sag)

	return h


func _metin_golgele(l: Label, x_kayma: int, y_kayma: int) -> void:
	l.add_theme_color_override("font_shadow_color", RENK_GOLGE)
	l.add_theme_constant_override("shadow_offset_x", x_kayma)
	l.add_theme_constant_override("shadow_offset_y", y_kayma)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.85))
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


func _kayit_var_mi() -> bool:
	return _v04_kaydi_var() or _v02_kaydi_var()


func _v04_kaydi_var() -> bool:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	return kayit != null and bool(kayit.kayit_var_mi_yol(kayit.KAYIT_YOLU_V04))


func _v03_kaydi_var() -> bool:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	return kayit != null and bool(kayit.kayit_var_mi_yol(kayit.KAYIT_YOLU_V03))


func _v02_kaydi_var() -> bool:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	return kayit != null and bool(kayit.kayit_var_mi_yol(kayit.KAYIT_YOLU))


func _kayit_alt_bilgisi() -> String:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit == null:
		return ""
	var veri: Dictionary = {}
	var v04 := _v04_kaydi_var()
	if v04:
		veri = kayit.yukle_yol(kayit.KAYIT_YOLU_V04)
	elif kayit.has_method("kayit_oku"):
		var okunan: Variant = kayit.call("kayit_oku")
		if okunan is Dictionary:
			veri = okunan as Dictionary
	elif kayit.has_method("yukle"):
		var okunan2: Variant = kayit.call("yukle")
		if okunan2 is Dictionary:
			veri = okunan2 as Dictionary
	else:
		var v: Variant = kayit.get("son_kayit")
		if v is Dictionary:
			veri = v as Dictionary

	if veri.is_empty():
		return "Kayıtlı ilerleme bulundu"

	# V0.4: kalıcı başarı ile sürmekte olan koşu ayrıdır; satır, Devam Et'in açacağı koşuyu anlatır.
	var tamamlandi: bool = kayit.kosu_tamam_mi(veri) if v04 else bool(veri.get("bolum_tamamlandi", veri.get("tamamlandi", false)))
	var en_iyi := float(veri.get("en_iyi_sure", 0.0))
	var en_iyi_metin := " · En İyi %02d:%02d" % [int(en_iyi) / 60, int(en_iyi) % 60] if en_iyi > 0.0 else ""
	if tamamlandi:
		if en_iyi > 0.0:
			return "Bölüm Tamamlandı" + en_iyi_metin
		return "Bölüm Tamamlandı · Tekrar Ziyaret Et"

	var kn_val: Variant = veri.get("kontrol_noktasi", veri.get("kontrol_noktasi_indeks", 0))
	var kn_idx := int(kn_val)
	if v04:
		var yer := "V0.4 · Kontrol Noktası %d / %d" % [kn_idx, V04.KONTROL_NOKTALARI.size()] if kn_idx > 0 else "V0.4 · Babil Ordugâhı"
		return yer + en_iyi_metin
	if kn_idx > 0:
		return "Kontrol Noktası %d · Kuşatma Hattı" % (kn_idx + 1)
	return "Babil Kuşatma Kampı · Kayıt Hazır"


func _ses_cal(ad: String) -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.call("cal", ad)


func _ortam_baslat() -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("ortam_baslat"):
		ses.call("ortam_baslat", "ortam_babil")
