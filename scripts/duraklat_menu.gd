extends CanvasLayer

signal kontrol_noktasina_don

const A = preload("res://scripts/ayarlar.gd")

const RENK_PANEL := Color(0.085, 0.065, 0.055, 0.94)
const RENK_BRONZ := Color(0.78, 0.60, 0.30, 0.94)
const RENK_ALTIN := Color(0.98, 0.82, 0.42, 1.0)
const RENK_HOVER := Color(0.24, 0.17, 0.11, 0.96)
const RENK_BASILI := Color(0.16, 0.11, 0.07, 0.98)
const RENK_METIN := Color(0.96, 0.91, 0.80, 1.0)
const RENK_SOLUK := Color(0.80, 0.70, 0.56, 1.0)
const RENK_GOLGE := Color(0.0, 0.0, 0.0, 0.85)

var kilitli: bool = false

var _kok: Control
var _ana_kart: PanelContainer
var _kontroller_kart: PanelContainer
var _ilk_dugme: Button
var _kontroller_dugme: Button
var _geri_dugme: Button
var _anim_tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20

	_kok = Control.new()
	_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.visible = false
	_kok.modulate.a = 0.0
	add_child(_kok)

	var karartma := ColorRect.new()
	karartma.set_anchors_preset(Control.PRESET_FULL_RECT)
	karartma.color = Color(0.03, 0.02, 0.02, 0.74)
	_kok.add_child(karartma)

	var merkez := CenterContainer.new()
	merkez.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.add_child(merkez)

	_ana_karti_kur(merkez)
	_kontroller_kartini_kur(merkez)


func _ana_karti_kur(ebeveyn: Control) -> void:
	_ana_kart = PanelContainer.new()
	_ana_kart.custom_minimum_size = Vector2(408.0, 0.0)
	_ana_kart.add_theme_stylebox_override("panel", _kart_stili(28.0, 26.0))
	ebeveyn.add_child(_ana_kart)

	var sutun := VBoxContainer.new()
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 10)
	_ana_kart.add_child(sutun)

	var ust := Label.new()
	ust.text = "KUDÜS · BABİL KUŞATMASI · MÖ 587"
	ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ust.add_theme_font_size_override("font_size", 11)
	ust.add_theme_color_override("font_color", Color(0.84, 0.68, 0.38, 0.92))
	_metin_golgele(ust, 1, 1)
	sutun.add_child(ust)

	var baslik := Label.new()
	baslik.text = "DURAKLATILDI"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 30)
	baslik.add_theme_color_override("font_color", RENK_ALTIN)
	_metin_golgele(baslik, 2, 3)
	sutun.add_child(baslik)

	var ayirici_m := CenterContainer.new()
	ayirici_m.add_child(_altin_ayirici_yap(280.0))
	sutun.add_child(ayirici_m)

	var ara := Control.new()
	ara.custom_minimum_size = Vector2(0.0, 6.0)
	sutun.add_child(ara)

	_ilk_dugme = _dugme_olustur(sutun, "Devam Et", true)
	_ilk_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_devam()
	)

	var kn := _dugme_olustur(sutun, "Son Kontrol Noktası", false)
	kn.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_devam()
		kontrol_noktasina_don.emit()
	)

	_kontroller_dugme = _dugme_olustur(sutun, "Kontroller", false)
	_kontroller_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_kontroller_gorunumunu_ac()
	)

	var yeniden := _dugme_olustur(sutun, "Bölümü Yeniden Başlat", false)
	yeniden.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		var kayit := get_node_or_null("/root/KayitYoneticisi")
		if kayit != null:
			kayit.set("devam_yukle", false)
		_kok.visible = false
		get_tree().paused = false
		get_tree().reload_current_scene()
	)

	var ana_menu := _dugme_olustur(sutun, "Ana Menü", false)
	ana_menu.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_kok.visible = false
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ana_menu.tscn")
	)


func _kontroller_kartini_kur(ebeveyn: Control) -> void:
	_kontroller_kart = PanelContainer.new()
	_kontroller_kart.custom_minimum_size = Vector2(1100.0, 0.0)
	_kontroller_kart.visible = false
	_kontroller_kart.add_theme_stylebox_override("panel", _kart_stili(26.0, 22.0))
	ebeveyn.add_child(_kontroller_kart)

	var sutun := VBoxContainer.new()
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 9)
	_kontroller_kart.add_child(sutun)

	var baslik := Label.new()
	baslik.text = "KONTROLLER"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 26)
	baslik.add_theme_color_override("font_color", RENK_ALTIN)
	_metin_golgele(baslik, 2, 3)
	sutun.add_child(baslik)

	var ayirici_m := CenterContainer.new()
	ayirici_m.add_child(_altin_ayirici_yap(360.0))
	sutun.add_child(ayirici_m)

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
		["Esc", "Duraklat / Devam et"],
	]
	var tablo := GridContainer.new()
	tablo.columns = 2
	tablo.add_theme_constant_override("h_separation", 10)
	tablo.add_theme_constant_override("v_separation", 8)
	sutun.add_child(tablo)
	for s in satirlar:
		tablo.add_child(_kontrol_satiri(str(s[0]), str(s[1])))

	var ara := Control.new()
	ara.custom_minimum_size = Vector2(0.0, 6.0)
	sutun.add_child(ara)

	var alt := CenterContainer.new()
	sutun.add_child(alt)

	_geri_dugme = _dugme_olustur(alt, "Geri Dön", false, 220.0)
	_geri_dugme.pressed.connect(func() -> void:
		_ses_cal("ui_tik")
		_kontroller_gorunumunu_kapat()
	)


func _kontrol_satiri(tus: String, aciklama: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.10, 0.08, 0.72)
	st.border_color = Color(0.54, 0.42, 0.24, 0.45)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 5.0
	st.content_margin_bottom = 5.0
	p.add_theme_stylebox_override("panel", st)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)

	var tus_l := Label.new()
	tus_l.text = tus
	tus_l.custom_minimum_size = Vector2(190.0, 0.0)
	tus_l.add_theme_font_size_override("font_size", 13)
	tus_l.add_theme_color_override("font_color", RENK_ALTIN)
	h.add_child(tus_l)

	var acik_l := Label.new()
	acik_l.text = aciklama
	acik_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acik_l.add_theme_font_size_override("font_size", 14)
	acik_l.add_theme_color_override("font_color", RENK_METIN)
	h.add_child(acik_l)
	return p


func _duraklat_ac() -> void:
	_ana_kart.visible = true
	_kontroller_kart.visible = false
	_kok.visible = true
	get_tree().paused = true
	if is_instance_valid(_anim_tw):
		_anim_tw.kill()
	_kok.modulate.a = 0.0
	_anim_tw = create_tween()
	_anim_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_anim_tw.tween_property(_kok, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD)
	if _ilk_dugme != null:
		_ilk_dugme.grab_focus()


func _devam() -> void:
	if is_instance_valid(_anim_tw):
		_anim_tw.kill()
	_kontroller_kart.visible = false
	_ana_kart.visible = true
	_kok.visible = false
	_kok.modulate.a = 0.0
	get_tree().paused = false


func _kontroller_gorunumunu_ac() -> void:
	_ana_kart.visible = false
	_kontroller_kart.visible = true
	if _geri_dugme != null:
		_geri_dugme.grab_focus()


func _kontroller_gorunumunu_kapat() -> void:
	_kontroller_kart.visible = false
	_ana_kart.visible = true
	if _kontroller_dugme != null:
		_kontroller_dugme.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if kilitli or not event.is_action_pressed("duraklat"):
		return
	if get_tree().paused:
		_ses_cal("ui_tik")
		if _kontroller_kart.visible:
			_kontroller_gorunumunu_kapat()
		else:
			_devam()
	else:
		_ses_cal("ui_tik")
		_duraklat_ac()
	get_viewport().set_input_as_handled()


func _dugme_olustur(ebeveyn: Control, metin: String, vurgu: bool, genislik: float = 316.0) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(genislik, 44.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.095, 0.075, 0.92) if not vurgu else Color(0.18, 0.125, 0.085, 0.95)
	normal.border_color = RENK_BRONZ if not vurgu else Color(0.92, 0.74, 0.36, 0.98)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 3
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 18.0
	normal.content_margin_right = 18.0
	normal.content_margin_top = 8.0
	normal.content_margin_bottom = 8.0
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0.0, 2.0)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = RENK_HOVER
	hover.border_color = RENK_ALTIN
	hover.shadow_color = Color(0.95, 0.72, 0.28, 0.22)
	hover.shadow_size = 7

	var basili := normal.duplicate() as StyleBoxFlat
	basili.bg_color = RENK_BASILI
	basili.border_color = Color(0.88, 0.68, 0.30, 1.0)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", basili)

	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", RENK_METIN if not vurgu else Color(1.0, 0.91, 0.66, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.76, 1.0))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.76, 1.0))
	b.add_theme_color_override("font_pressed_color", RENK_ALTIN)
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.88))
	b.add_theme_constant_override("outline_size", 2)

	ebeveyn.add_child(b)
	return b


func _kart_stili(pad_x: float, pad_y: float) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = RENK_PANEL
	st.border_color = RENK_BRONZ
	st.set_border_width_all(2)
	st.border_width_bottom = 3
	st.set_corner_radius_all(5)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.70)
	st.shadow_size = 16
	st.shadow_offset = Vector2(0.0, 6.0)
	return st


func _altin_ayirici_yap(genislik: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(genislik, 8.0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)

	var sol := ColorRect.new()
	sol.custom_minimum_size = Vector2(genislik * 0.44, 1.5)
	sol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sol.color = Color(0.84, 0.66, 0.34, 0.85)
	h.add_child(sol)

	var elmas := ColorRect.new()
	elmas.custom_minimum_size = Vector2(6.0, 6.0)
	elmas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elmas.color = RENK_ALTIN
	h.add_child(elmas)

	var sag := ColorRect.new()
	sag.custom_minimum_size = Vector2(genislik * 0.44, 1.5)
	sag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sag.color = Color(0.84, 0.66, 0.34, 0.85)
	h.add_child(sag)
	return h


func _metin_golgele(l: Label, x_kayma: int, y_kayma: int) -> void:
	l.add_theme_color_override("font_shadow_color", RENK_GOLGE)
	l.add_theme_constant_override("shadow_offset_x", x_kayma)
	l.add_theme_constant_override("shadow_offset_y", y_kayma)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.88))
	l.add_theme_constant_override("outline_size", 2)


func _ses_cal(ad: String) -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.call("cal", ad)
