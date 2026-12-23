extends Node2D
# Kudüs — Babil Demo V0.2: 4 Bölgeli Babil Kuşatması Seviyesi.
# Bölge 1: Babil Kuşatma Kampı (0..2200)
# Bölge 2: Zeytinlik Vadisi ve Kırık Su Kemeri (2200..4800) + Gizli Emanet Oyuğu
# Bölge 3: Dış Hendek ve Kuşatma Rampaları (4800..7600)
# Bölge 4: Dış Sur Kapısı Meydanı (7600..9600) — Sur Komutanı & Kudüs Kapısı

const A = preload("res://scripts/ayarlar.gd")
const DUSMAN = preload("res://scenes/dusman.tscn")
const YIKILABILIR = preload("res://scenes/yikilabilir.tscn")

const BG_GOKYUZU = preload("res://assets/gorsel/bg_gokyuzu.png")
const BG_SURLAR = preload("res://assets/gorsel/bg_surlar.png")
const DOKU_TAS = preload("res://assets/gorsel/doku_tas.png")
const DOKU_TOPRAK = preload("res://assets/gorsel/doku_toprak.png")
const DOKU_AHSAP = preload("res://assets/gorsel/doku_ahsap.png")
const ATES_SHADER = preload("res://assets/shader/ates_parilti.gdshader")

signal bitti_sinyali

var bitti: bool = false
var boss_yenildi: bool = false
var gizli_bulundu: bool = false
var otomatik_gecis: bool = true

var _gecen_sure: float = 0.0
var _yenilen_dusman: int = 0
var _aktif_kontrol_indeks: int = 0
var _boss_aktif: bool = false
var _kalkan_ipucu_verildi: bool = false
var _ziyaret_bolgeler: Array[bool] = [false, false, false, false]
var _anim_zaman: float = 0.0

var _hareketli_platformlar: Array[Dictionary] = []
var _kazik_alanlar: Array[Area2D] = []
var _sancaklar: Array[Dictionary] = []
var _mesale_alevleri: Array[Dictionary] = []
var _atmosfer_toz: Node2D = null

var _sol_kapi: Dictionary = {}
var _sag_kapi: Dictionary = {}

var _gizli_alan: Area2D = null
var _gizli_gorsel: Node2D = null
var _gizli_ipucu: Label = null
var _oyuncu_gizli_icinde: bool = false

@onready var oyuncu = $Oyuncu
@onready var hud = $HUD
@onready var duraklat = $DuraklatMenu
@onready var kn1 = $KontrolNoktasi1
@onready var kn2 = $KontrolNoktasi2
@onready var sur_komutani = $SurKomutani
@onready var cikis = $Cikis


func _ready() -> void:
	get_tree().paused = false
	_arka_plan_kur()
	_seviye_geometrisi_kur()
	_cevre_dekorlari_kur()
	_gizli_oyuk_kur()
	_arena_kapilari_kur()
	_yikilabilirler_kur()
	_dusmanlar_kur()
	_atmosfer_parcaciklari_kur()
	_sinyalleri_bagla()
	_kayit_devam_uygula()
	_ortam_sesi_baslat()

	# Başlangıç bölgesi başlığı
	var bas_bolge := _bolge_indeksi(oyuncu.global_position.x)
	for i in range(bas_bolge):
		_ziyaret_bolgeler[i] = true
	_bolge_tetikle(bas_bolge)


func _process(delta: float) -> void:
	_anim_zaman += delta
	if not bitti:
		_gizli_etkilesim_kontrol()
	_dekor_animasyonlari_guncelle()


func _physics_process(delta: float) -> void:
	_atmosfer_konum_guncelle()
	_hareketli_platformlari_guncelle(delta)
	_kazik_hasar_kontrol()
	if not bitti:
		_gecen_sure += delta
		_bolge_ve_tetikleyicileri_kontrol()


# ---------------------------------------------------------------------------
# SİNYAL BAĞLANTILARI VE KAYIT DEVAM
# ---------------------------------------------------------------------------

func _sinyalleri_bagla() -> void:
	if oyuncu != null:
		oyuncu.can_degisti.connect(hud.can_guncelle)
		if oyuncu.has_signal("cirit_degisti") and hud.has_method("cirit_guncelle"):
			oyuncu.cirit_degisti.connect(hud.cirit_guncelle)
		if oyuncu.has_signal("dash_degisti") and hud.has_method("dash_guncelle"):
			oyuncu.dash_degisti.connect(hud.dash_guncelle)
		if oyuncu.has_signal("hasar_alindi") and hud.has_method("hasar_nabiz_tetikle"):
			oyuncu.hasar_alindi.connect(func(miktar: int) -> void:
				hud.hasar_nabiz_tetikle(clampf(float(miktar) / 28.0, 0.45, 1.0))
			)
		if oyuncu.has_signal("oldu_basladi") and hud.has_method("olum_perdesi_goster"):
			oyuncu.oldu_basladi.connect(hud.olum_perdesi_goster)
		if oyuncu.has_signal("yeniden_dogdu"):
			oyuncu.yeniden_dogdu.connect(_on_oyuncu_yeniden_dogdu)
		hud.can_guncelle(oyuncu.can, A.OYUNCU_CAN)
		if hud.has_method("cirit_guncelle"):
			hud.cirit_guncelle(oyuncu.cirit, A.CIRIT_AZAMI, 1.0)
		if hud.has_method("dash_guncelle"):
			hud.dash_guncelle(1.0)

	if kn1 != null:
		kn1.etkinlesti.connect(_on_kontrol_noktasi_etkinlesti)
	if kn2 != null:
		kn2.etkinlesti.connect(_on_kontrol_noktasi_etkinlesti)

	if sur_komutani != null:
		if sur_komutani.has_signal("savas_basladi") and hud.has_method("boss_cubugu_ac"):
			sur_komutani.savas_basladi.connect(hud.boss_cubugu_ac)
		if sur_komutani.has_signal("can_degisti") and hud.has_method("boss_can_guncelle"):
			sur_komutani.can_degisti.connect(hud.boss_can_guncelle)
		if sur_komutani.has_signal("faz_degisti") and hud.has_method("boss_faz_goster"):
			sur_komutani.faz_degisti.connect(hud.boss_faz_goster)
		if sur_komutani.has_signal("yenildi"):
			sur_komutani.yenildi.connect(_on_boss_yenildi)

	if cikis != null:
		cikis.girildi.connect(_bitir)

	if duraklat != null and duraklat.has_signal("kontrol_noktasina_don"):
		duraklat.kontrol_noktasina_don.connect(_on_kontrol_noktasina_don)


func _kayit_devam_uygula() -> void:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit == null:
		return
	if not bool(kayit.get("devam_yukle")):
		return
	kayit.set("devam_yukle", false)
	if not kayit.has_method("yukle"):
		return
	var veri: Dictionary = kayit.yukle()
	if veri.is_empty():
		return

	var kn_idx := clampi(int(veri.get("kontrol_noktasi", 0)), 0, A.KONTROL_NOKTALARI.size() - 1)
	if kn_idx > 0:
		_aktif_kontrol_indeks = kn_idx
		var hedef: Vector2 = A.KONTROL_NOKTALARI[kn_idx]
		oyuncu.global_position = hedef
		oyuncu.kontrol_noktasi_ayarla(hedef)
		oyuncu.kamera_konumunu_sifirla()
		if kn_idx >= 1 and kn1 != null and kn1.has_method("sessiz_aktif_et"):
			kn1.sessiz_aktif_et()
		if kn_idx >= 2 and kn2 != null and kn2.has_method("sessiz_aktif_et"):
			kn2.sessiz_aktif_et()

	if bool(veri.get("gizli_bulundu", false)):
		gizli_bulundu = true
		if _gizli_gorsel != null:
			_gizli_gorsel.modulate = Color(0.75, 0.72, 0.65, 0.65)
		if _gizli_ipucu != null:
			_gizli_ipucu.visible = false


func _ortam_sesi_baslat() -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("ortam_baslat"):
		ses.ortam_baslat("ortam_babil")


# ---------------------------------------------------------------------------
# ÇOK KATMANLI PARALAKS ARKA PLAN VE ATMOSFER
# ---------------------------------------------------------------------------

func _arka_plan_kur() -> void:
	var pb := ParallaxBackground.new()
	pb.name = "ParalaksArkaPlan"
	pb.layer = -20
	add_child(pb)

	# Katman 1: Uzak gün batımı gökyüzü (bg_gokyuzu.png)
	var kat_gok := ParallaxLayer.new()
	kat_gok.motion_scale = Vector2(0.06, 0.0)
	kat_gok.motion_mirroring = Vector2(1280.0, 0.0)
	pb.add_child(kat_gok)

	var gok_sp := Sprite2D.new()
	gok_sp.texture = BG_GOKYUZU
	gok_sp.centered = false
	gok_sp.position = Vector2.ZERO
	kat_gok.add_child(gok_sp)

	# Katman 2: Uzak-orta Kudüs kireçtaşı surları (bg_surlar.png, şeffaf gökyüzü)
	var kat_sur := ParallaxLayer.new()
	kat_sur.motion_scale = Vector2(0.22, 0.0)
	kat_sur.motion_mirroring = Vector2(1280.0, 0.0)
	pb.add_child(kat_sur)

	var sur_sp := Sprite2D.new()
	sur_sp.texture = BG_SURLAR
	sur_sp.centered = false
	sur_sp.position = Vector2(0.0, -18.0)
	sur_sp.modulate = Color(0.95, 0.87, 0.78, 0.94)
	kat_sur.add_child(sur_sp)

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


func _uzak_su_kemeri_ciz(ebeveyn: Node2D, bas_x: float, ust_y: float, adet: int, aralik: float, yuk: float, renk: Color) -> void:
	var toplam_w := adet * aralik
	var ust_serit := ColorRect.new()
	ust_serit.position = Vector2(bas_x, ust_y)
	ust_serit.size = Vector2(toplam_w, 24.0)
	ust_serit.color = renk
	ebeveyn.add_child(ust_serit)

	for i in range(adet + 1):
		var px := bas_x + i * aralik
		var ayak := ColorRect.new()
		ayak.position = Vector2(px - 12.0, ust_y + 20.0)
		ayak.size = Vector2(24.0, yuk)
		ayak.color = renk
		ebeveyn.add_child(ayak)
		if i < adet:
			# Kemer alınlığı
			var kemer := Polygon2D.new()
			kemer.polygon = PackedVector2Array([
				Vector2(px + 12.0, ust_y + 20.0),
				Vector2(px + aralik - 12.0, ust_y + 20.0),
				Vector2(px + aralik - 12.0, ust_y + 62.0),
				Vector2(px + aralik * 0.78, ust_y + 38.0),
				Vector2(px + aralik * 0.50, ust_y + 30.0),
				Vector2(px + aralik * 0.22, ust_y + 38.0),
				Vector2(px + 12.0, ust_y + 62.0),
			])
			kemer.color = renk
			ebeveyn.add_child(kemer)


func _uzak_kusatma_kulesi_ciz(ebeveyn: Node2D, x: float, taban_y: float, renk: Color) -> void:
	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(x - 36, taban_y), Vector2(x + 36, taban_y),
		Vector2(x + 24, taban_y - 195), Vector2(x - 24, taban_y - 195),
	])
	govde.color = renk
	ebeveyn.add_child(govde)
	var kopru := Polygon2D.new()
	kopru.polygon = PackedVector2Array([
		Vector2(x + 24, taban_y - 180), Vector2(x + 68, taban_y - 210),
		Vector2(x + 72, taban_y - 202), Vector2(x + 24, taban_y - 170),
	])
	kopru.color = renk
	ebeveyn.add_child(kopru)


func _servi_siluet(ebeveyn: Node2D, x: float, taban_y: float, boy: float, renk: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(x - 4, taban_y), Vector2(x + 4, taban_y),
		Vector2(x + 14, taban_y - boy * 0.22), Vector2(x + 11, taban_y - boy * 0.65),
		Vector2(x, taban_y - boy), Vector2(x - 11, taban_y - boy * 0.65),
		Vector2(x - 14, taban_y - boy * 0.22),
	])
	p.color = renk
	ebeveyn.add_child(p)


func _zeytin_siluet(ebeveyn: Node2D, x: float, taban_y: float, renk: Color) -> void:
	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(x - 6, taban_y), Vector2(x + 6, taban_y),
		Vector2(x + 10, taban_y - 38), Vector2(x - 9, taban_y - 36),
	])
	govde.color = renk
	ebeveyn.add_child(govde)
	var tac := Polygon2D.new()
	tac.polygon = PackedVector2Array([
		Vector2(x - 44, taban_y - 38), Vector2(x - 32, taban_y - 68),
		Vector2(x - 6, taban_y - 80), Vector2(x + 26, taban_y - 72),
		Vector2(x + 46, taban_y - 44), Vector2(x + 28, taban_y - 28),
		Vector2(x - 28, taban_y - 28),
	])
	tac.color = renk
	ebeveyn.add_child(tac)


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


func _atmosfer_konum_guncelle() -> void:
	if _atmosfer_toz != null and oyuncu != null:
		_atmosfer_toz.position.x = clampf(oyuncu.global_position.x, 640.0, float(A.SEVIYE_GENISLIK) - 640.0)


# ---------------------------------------------------------------------------
# BOYALI DOKULU GEOMETRİ YARDIMCILARI
# ---------------------------------------------------------------------------

func _zemin_blok(x: float, y: float, w: float, h: float) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = Vector2(x + w * 0.5, y + h * 0.5)
	b.collision_layer = A.KATMAN_DUNYA
	b.collision_mask = 0

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	b.add_child(cs)

	var hw := w * 0.5
	var hh := h * 0.5

	# Ana Yahuda kızıl-toprak katmanı (doku_toprak.png)
	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
	])
	govde.texture = DOKU_TOPRAK
	govde.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	govde.texture_scale = Vector2(1.4, 1.4)
	govde.color = Color(0.92, 0.84, 0.76)
	b.add_child(govde)

	# Üst kireçtaşı döşeme şeridi (doku_tas.png)
	var kapak_h := minf(22.0, h * 0.45)
	var kapak := Polygon2D.new()
	kapak.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh),
		Vector2(hw, -hh + kapak_h), Vector2(-hw, -hh + kapak_h),
	])
	kapak.texture = DOKU_TAS
	kapak.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	kapak.texture_scale = Vector2(1.5, 1.5)
	kapak.color = Color(0.98, 0.92, 0.84)
	b.add_child(kapak)

	# Üst ışık pahı ve kapak altı gölgesi
	var pah := ColorRect.new()
	pah.position = Vector2(-hw, -hh)
	pah.size = Vector2(w, 4.0)
	pah.color = Color(0.98, 0.89, 0.72, 0.82)
	b.add_child(pah)

	var golge := ColorRect.new()
	golge.position = Vector2(-hw, -hh + kapak_h)
	golge.size = Vector2(w, 6.0)
	golge.color = Color(0.14, 0.09, 0.07, 0.48)
	b.add_child(golge)

	# Keskin mürekkep dış çizgi
	_ink_cerceve(b, w, h, 2.5)
	var ayirici := Line2D.new()
	ayirici.points = PackedVector2Array([Vector2(-hw, -hh + kapak_h), Vector2(hw, -hh + kapak_h)])
	ayirici.width = 1.8
	ayirici.default_color = Color(0.14, 0.10, 0.08, 0.85)
	b.add_child(ayirici)

	add_child(b)
	return b


func _tas_blok(x: float, y: float, w: float, h: float, mazgal: bool = false) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = Vector2(x + w * 0.5, y + h * 0.5)
	b.collision_layer = A.KATMAN_DUNYA
	b.collision_mask = 0

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	b.add_child(cs)

	var hw := w * 0.5
	var hh := h * 0.5

	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
	])
	govde.texture = DOKU_TAS
	govde.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	govde.texture_scale = Vector2(1.45, 1.45)
	govde.color = Color(0.96, 0.90, 0.82)
	b.add_child(govde)

	# Üst taş pervaz pahı + alt/sağ derinlik gölgesi
	var ust := ColorRect.new()
	ust.position = Vector2(-hw, -hh)
	ust.size = Vector2(w, 5.0)
	ust.color = Color(1.0, 0.93, 0.78, 0.78)
	b.add_child(ust)

	var alt := ColorRect.new()
	alt.position = Vector2(-hw, hh - 7.0)
	alt.size = Vector2(w, 7.0)
	alt.color = Color(0.16, 0.11, 0.09, 0.44)
	b.add_child(alt)

	_ink_cerceve(b, w, h, 2.5)

	# İsteğe bağlı sur mazgalları (dekoratif, arka planda)
	if mazgal:
		var mx := -hw + 6.0
		while mx + 18.0 <= hw - 4.0:
			var m := Polygon2D.new()
			m.z_index = -1
			m.polygon = PackedVector2Array([
				Vector2(mx, -hh), Vector2(mx + 18.0, -hh),
				Vector2(mx + 18.0, -hh - 14.0), Vector2(mx, -hh - 14.0),
			])
			m.texture = DOKU_TAS
			m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			m.texture_scale = Vector2(1.6, 1.6)
			m.color = Color(0.92, 0.85, 0.76)
			b.add_child(m)
			_ink_kapali(b, m.polygon, 2.0, -1)
			mx += 32.0

	add_child(b)
	return b


func _ahsap_platform(x: float, y: float, w: float, destek_taban_y: float = 0.0) -> StaticBody2D:
	var h := 18.0
	var b := StaticBody2D.new()
	b.position = Vector2(x + w * 0.5, y + h * 0.5)
	b.collision_layer = A.KATMAN_TEK_YON
	b.collision_mask = 0

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	cs.one_way_collision = true
	cs.one_way_collision_margin = 6.0
	b.add_child(cs)

	var hw := w * 0.5
	var hh := h * 0.5

	# İsteğe bağlı ahşap iskele dikmeleri ve çapraz payandalar
	if destek_taban_y > y + h + 8.0:
		var direk_h := destek_taban_y - (y + h)
		for dx in [-hw + 14.0, hw - 14.0]:
			var direk := Polygon2D.new()
			direk.z_index = -3
			direk.polygon = PackedVector2Array([
				Vector2(dx - 5.0, hh), Vector2(dx + 5.0, hh),
				Vector2(dx + 5.0, hh + direk_h), Vector2(dx - 5.0, hh + direk_h),
			])
			direk.color = Color(0.36, 0.23, 0.14)
			b.add_child(direk)
			_ink_kapali(b, direk.polygon, 1.8, -3)
		# Çapraz ahşap kuşak
		var capraz := Line2D.new()
		capraz.z_index = -3
		capraz.points = PackedVector2Array([
			Vector2(-hw + 14.0, hh + 8.0), Vector2(hw - 14.0, hh + minf(direk_h, 74.0))
		])
		capraz.width = 5.5
		capraz.default_color = Color(0.32, 0.20, 0.12)
		b.add_child(capraz)

	# Destek kiriş dirsekleri
	for sx in [-hw + 18.0, hw - 18.0]:
		var yon := 1.0 if sx < 0.0 else -1.0
		var destek := Line2D.new()
		destek.z_index = -2
		destek.points = PackedVector2Array([Vector2(sx, hh + 20.0), Vector2(sx + yon * 20.0, hh)])
		destek.width = 5.0
		destek.default_color = Color(0.34, 0.22, 0.13)
		b.add_child(destek)

	# Sedir ahşap platform döşemesi (doku_ahsap.png)
	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
	])
	govde.texture = DOKU_AHSAP
	govde.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	govde.texture_scale = Vector2(1.7, 1.7)
	govde.color = Color(0.98, 0.92, 0.84)
	b.add_child(govde)

	# Üst kenar sıcak vurgu & uç halat bağları
	var ust := ColorRect.new()
	ust.position = Vector2(-hw, -hh)
	ust.size = Vector2(w, 3.0)
	ust.color = Color(0.86, 0.69, 0.45, 0.78)
	b.add_child(ust)

	for hx in [-hw + 14.0, hw - 14.0]:
		var halat := ColorRect.new()
		halat.position = Vector2(hx - 4.0, -hh)
		halat.size = Vector2(8.0, h)
		halat.color = Color(0.68, 0.53, 0.32, 0.92)
		b.add_child(halat)

	_ink_cerceve(b, w, h, 2.2)
	add_child(b)
	return b


func _tuzak_kazik(x: float, y: float, w: float) -> Area2D:
	var a := Area2D.new()
	a.position = Vector2(x + w * 0.5, y)
	a.collision_layer = 0
	a.collision_mask = A.KATMAN_OYUNCU

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w - 8.0, 26.0)
	cs.position = Vector2(0.0, -13.0)
	cs.shape = rect
	a.add_child(cs)

	# Yatay bağlama kirişi
	var kiris := ColorRect.new()
	kiris.position = Vector2(-w * 0.5, -10.0)
	kiris.size = Vector2(w, 8.0)
	kiris.color = Color(0.32, 0.20, 0.12)
	a.add_child(kiris)

	# Sivri kuşatma kazıkları
	var aralik := 18.0
	var sx := -w * 0.5 + 8.0
	var idx := 0
	while sx <= w * 0.5 - 8.0:
		var boy := 28.0 + (4.0 if idx % 2 == 0 else -2.0)
		var egim := 3.0 if idx % 2 == 0 else -3.0
		var kazik := Polygon2D.new()
		kazik.polygon = PackedVector2Array([
			Vector2(sx - 5.5, 0.0),
			Vector2(sx + 5.5, 0.0),
			Vector2(sx + egim, -boy),
		])
		kazik.color = Color(0.46, 0.30, 0.18)
		a.add_child(kazik)

		# Sivri uç vurgusu
		var uc := Polygon2D.new()
		uc.polygon = PackedVector2Array([
			Vector2(sx + egim * 0.55 - 2.4, -boy + 9.0),
			Vector2(sx + egim * 0.55 + 2.4, -boy + 9.0),
			Vector2(sx + egim, -boy),
		])
		uc.color = Color(0.70, 0.24, 0.18)
		a.add_child(uc)

		_ink_kapali(a, kazik.polygon, 1.8, 0)
		sx += aralik
		idx += 1

	add_child(a)
	_kazik_alanlar.append(a)
	return a


func _hareketli_platform(x1: float, y1: float, x2: float, y2: float, w: float, sure: float, faz: float = 0.0) -> AnimatableBody2D:
	var h := 22.0
	var p := AnimatableBody2D.new()
	p.position = Vector2(x1, y1)
	p.collision_layer = A.KATMAN_DUNYA
	p.collision_mask = 0
	p.sync_to_physics = true

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	cs.shape = rect
	p.add_child(cs)

	var hw := w * 0.5
	var hh := h * 0.5

	# Sedir kuşatma asansörü tablası (doku_ahsap.png + bronz köşebentler)
	var govde := Polygon2D.new()
	govde.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
	])
	govde.texture = DOKU_AHSAP
	govde.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	govde.texture_scale = Vector2(1.5, 1.5)
	govde.color = Color(1.0, 0.92, 0.80)
	p.add_child(govde)

	for bx in [-hw + 6.0, hw - 14.0]:
		var bant := ColorRect.new()
		bant.position = Vector2(bx, -hh)
		bant.size = Vector2(8.0, h)
		bant.color = Color(0.32, 0.28, 0.26)
		p.add_child(bant)

	var ust := ColorRect.new()
	ust.position = Vector2(-hw, -hh)
	ust.size = Vector2(w, 4.0)
	ust.color = A.RENK_ALTIN
	p.add_child(ust)
	_ink_cerceve(p, w, h, 2.4)

	# Üst kılavuz makara zinciri çizgisi
	var ray_cizgi := Line2D.new()
	ray_cizgi.z_index = -4
	ray_cizgi.points = PackedVector2Array([Vector2(x1, y1 + 4.0), Vector2(x2, y2 + 4.0)])
	ray_cizgi.width = 4.0
	ray_cizgi.default_color = Color(0.24, 0.20, 0.18, 0.72)
	add_child(ray_cizgi)

	add_child(p)
	_hareketli_platformlar.append({
		"node": p,
		"bas": Vector2(x1, y1),
		"son": Vector2(x2, y2),
		"sure": maxf(sure, 0.8),
		"t": faz,
	})
	return p


func _hareketli_platformlari_guncelle(delta: float) -> void:
	for item in _hareketli_platformlar:
		item["t"] = float(item["t"]) + delta
		var oran := 0.5 - 0.5 * cos(float(item["t"]) * TAU / float(item["sure"]))
		var node := item["node"] as AnimatableBody2D
		if node != null:
			node.position = (item["bas"] as Vector2).lerp(item["son"] as Vector2, oran)


func _kazik_hasar_kontrol() -> void:
	if oyuncu == null or oyuncu.oluyor:
		return
	for alan in _kazik_alanlar:
		for b in alan.get_overlapping_bodies():
			if b == oyuncu:
				oyuncu.hasar_al(15, alan.global_position.x, 0.9)
				return


# ---------------------------------------------------------------------------
# 4 BÖLGELİ SEVİYE GEOMETRİSİ
# ---------------------------------------------------------------------------

func _seviye_geometrisi_kur() -> void:
	var zy := A.ZEMIN_Y

	# Sol ve sağ seviye sınır kaleleri
	_tas_blok(-120.0, -120.0, 120.0, 920.0)
	_tas_blok(float(A.SEVIYE_GENISLIK), -120.0, 140.0, 920.0)

	# =========================================================
	# BÖLGE 1: Babil Kuşatma Kampı (0 .. 2200)
	# =========================================================
	_zemin_blok(-40.0, zy, 2390.0, 220.0)

	# Ahşap kuşatma iskelesi rampası (1480 .. 2180)
	_ahsap_platform(1480.0, 500.0, 180.0, zy)
	_ahsap_platform(1710.0, 424.0, 310.0, zy)
	_ahsap_platform(2050.0, 504.0, 130.0, zy)

	# =========================================================
	# BÖLGE 2: Zeytinlik Vadisi ve Kırık Su Kemeri (2200 .. 4800)
	# =========================================================
	# Kırık su kemeri vadisi (2350 .. 3260) — her boşluk <= 125px, her basamak <= 62px!
	_tas_blok(2475.0, 530.0, 130.0, 310.0)
	_ahsap_platform(2665.0, 468.0, 150.0, 740.0)
	_tas_blok(2890.0, 420.0, 150.0, 420.0)
	_ahsap_platform(3100.0, 495.0, 145.0, 740.0)

	# Yüksek gizli yol: 2890(y=420) -> 2942(y=342, +78px, ayakları taş sütuna oturur) -> sola dash-zıpla -> 2660..2915(y=268, +74px)!
	_ahsap_platform(2942.0, 342.0, 96.0, 420.0)
	_tas_blok(2660.0, 268.0, 256.0, 30.0)

	# Zeytinlik avlusu (3260 .. 4950)
	_zemin_blok(3260.0, zy, 1690.0, 220.0)

	# Avlu yüksek okçu terası + çıkış rampası (4140 .. 4460)
	_ahsap_platform(4140.0, 506.0, 130.0, zy)
	_tas_blok(4300.0, 442.0, 160.0, 138.0, true)

	# =========================================================
	# BÖLGE 3: Dış Hendek ve Kuşatma Rampaları (4800 .. 7600)
	# =========================================================
	# Dış hendek tabanı (84px aşağıda — düşen oyuncu kazık hasarı alır ama asla sıkışmaz!)
	_zemin_blok(4950.0, 664.0, 770.0, 156.0)
	_tuzak_kazik(5000.0, 664.0, 270.0)
	_tuzak_kazik(5475.0, 664.0, 210.0)

	# Karşı ağırlıklı hareketli kuşatma platformları + orta taş payanda
	_hareketli_platform(5045.0, 558.0, 5245.0, 558.0, 132.0, 3.6, 0.0)
	_tas_blok(5320.0, 542.0, 140.0, 130.0)
	_hareketli_platform(5545.0, 558.0, 5630.0, 512.0, 126.0, 3.2, 1.1)

	# Kuşatma rampası ve Bölge 4 ana zemini (5720 .. 9680)
	_zemin_blok(5720.0, zy, 3960.0, 220.0)

	# İki katlı tabya iskeleleri ve taş kemer köprü
	_ahsap_platform(6020.0, 496.0, 160.0, zy)
	_ahsap_platform(6230.0, 420.0, 260.0, zy)
	_ahsap_platform(6550.0, 468.0, 190.0, zy)
	_ahsap_platform(6840.0, 508.0, 150.0, zy)
	# Altından rahatça geçilebilen yüksek taş siper (altı y=476 -> 104px boşluk!)
	_tas_blok(7020.0, 450.0, 210.0, 26.0, true)


# ---------------------------------------------------------------------------
# ÇEVRE DEKORLARI, MİMARİ KEMERLER, MEŞALELER, SANCAKLAR VE İPUÇLARI
# ---------------------------------------------------------------------------

func _cevre_dekorlari_kur() -> void:
	var zy := A.ZEMIN_Y

	# --- Bölge 1: Babil Kuşatma Kampı ---
	_babil_cadiri(68.0, zy, 134.0, 94.0, Color(0.56, 0.25, 0.20), true)
	_babil_cadiri(302.0, zy, 98.0, 74.0, Color(0.66, 0.52, 0.34), false)
	_babil_cadiri(620.0, zy, 126.0, 88.0, Color(0.19, 0.30, 0.48), true)
	_babil_cadiri(780.0, zy, 96.0, 70.0, Color(0.60, 0.34, 0.24), false)

	# Silahlık ve erzak yığınları
	_silahlik_dekor(472.0, zy)
	_silahlik_dekor(985.0, zy)

	# Dalgalanan lacivert-altın Babil sancakları
	for sx in [145.0, 485.0, 925.0, 1410.0, 4560.0, 5770.0, 7400.0]:
		_sancak_ekle(sx, zy)

	# Sıcak titreyen meşale/ateş çanakları (ates_parilti.gdshader)
	for mx in [245.0, 710.0, 1260.0, 2120.0, 3490.0, 4520.0, 5390.0, 5950.0, 6780.0, 7380.0, 7840.0, 8180.0, 8680.0, 9020.0]:
		var my := 542.0 if is_equal_approx(mx, 5390.0) else zy
		_dekor_mesale(mx, my)

	# Yontma taş üzerinde diegetik kontrol ipuçları (Bölge 1 — anfora/sandıkla çakışmayacak boşluklarda)
	_tas_kitabe_ipucu(268.0, zy, "A / D", "Hareket")
	_tas_kitabe_ipucu(420.0, zy, "Boşluk · Sol Tık", "3'lü Kılıç")
	_tas_kitabe_ipucu(920.0, zy, "Q · Sağ Tık", "Babil Ciriti")
	_tas_kitabe_ipucu(1415.0, zy, "W · S+W", "Zıpla / İn")
	_tas_kitabe_ipucu(1665.0, zy, "Shift", "Hızlı Atılma")

	# Bölge 1 -> 2 geçiş taş kemeri
	_mimari_kemer(2255.0, zy, 120.0, 185.0)

	# --- Bölge 2: Kırık Su Kemeri ve Zeytinlik ---
	# Vadi arkasında kırık antik su kemeri ayakları
	_arka_kemer_kalintisi(2400.0, 450.0, 290.0)
	_arka_kemer_kalintisi(2720.0, 298.0, 440.0)
	_arka_kemer_kalintisi(3040.0, 390.0, 350.0)

	# Gizli oyuk altında taş sütun desteği (sağ sütun 2890 taş ayağına tam oturur)
	_dekor_tas_sutun(2682.0, 298.0, 172.0)
	_dekor_tas_sutun(2890.0, 298.0, 124.0)

	# Zeytin ağaçları (z_index = -3)
	for zx in [3340.0, 3580.0, 3940.0, 4490.0, 4750.0]:
		_zeytin_agaci_dekor(zx, zy)

	# --- Bölge 3: Taş Köprü Sütunları & Kuşatma Geçidi ---
	_dekor_tas_sutun(7038.0, 476.0, 104.0)
	_dekor_tas_sutun(7198.0, 476.0, 104.0)
	_mimari_kemer(7650.0, zy, 138.0, 210.0)

	# --- Bölge 4: Kudüs Dış Sur Kapısı Meydanı (Arka Plan Surları) ---
	_meydan_surlari_kur()

	# Zemin üstü ince çalı/taş detayları
	for tx in [190.0, 660.0, 1040.0, 1360.0, 3310.0, 3780.0, 4210.0, 4820.0, 5840.0, 6430.0, 7280.0, 8040.0, 8520.0, 9220.0]:
		_yer_detayi(tx, zy)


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
	_sancaklar.append({"node": kumas, "faz": x * 0.013})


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
	_mesale_alevleri.append({"node": alev, "faz": x * 0.031})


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


func _arka_kemer_kalintisi(x: float, y: float, h: float) -> void:
	var p := Polygon2D.new()
	p.position = Vector2(x, y)
	p.z_index = -5
	p.polygon = PackedVector2Array([
		Vector2(-18, 0), Vector2(18, 0), Vector2(22, h), Vector2(-22, h)
	])
	p.texture = DOKU_TAS
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(1.6, 1.6)
	p.color = Color(0.56, 0.46, 0.39, 0.85)
	add_child(p)


func _dekor_tas_sutun(x: float, y: float, h: float) -> void:
	var p := Polygon2D.new()
	p.position = Vector2(x, y)
	p.z_index = -3
	p.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(24, 0), Vector2(26, h), Vector2(-2, h)
	])
	p.texture = DOKU_TAS
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(1.6, 1.6)
	p.color = Color(0.76, 0.68, 0.59)
	add_child(p)
	_ink_kapali(p, p.polygon, 2.0, 0)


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
	var zy := A.ZEMIN_Y
	var kok := Node2D.new()
	kok.name = "MeydanSurlari"
	kok.z_index = -4
	add_child(kok)

	# 7720 .. 9580 arasında yükselen anıtsal Kudüs sur duvarı
	var sur := Polygon2D.new()
	sur.polygon = PackedVector2Array([
		Vector2(7720, zy), Vector2(9580, zy),
		Vector2(9580, 290), Vector2(7720, 290),
	])
	sur.texture = DOKU_TAS
	sur.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sur.texture_scale = Vector2(1.5, 1.5)
	sur.color = Color(0.52, 0.44, 0.37, 0.92)
	kok.add_child(sur)

	# Üst mazgallar ve gözetleme burçları
	var mx := 7730.0
	while mx < 9550.0:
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

	for bx in [7800.0, 8420.0, 9060.0]:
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


func _dekor_animasyonlari_guncelle() -> void:
	for s in _sancaklar:
		var node := s["node"] as Polygon2D
		var faz := float(s["faz"])
		if node != null:
			node.skew = sin(_anim_zaman * 3.1 + faz) * 0.11
			node.scale.x = 0.95 + 0.07 * sin(_anim_zaman * 4.4 + faz)
	for m in _mesale_alevleri:
		var node := m["node"] as Node2D
		var faz := float(m["faz"])
		if node != null:
			node.scale = Vector2(
				0.96 + 0.08 * sin(_anim_zaman * 9.5 + faz),
				0.94 + 0.14 * sin(_anim_zaman * 12.2 + faz * 1.3)
			)
			node.skew = sin(_anim_zaman * 7.8 + faz) * 0.08


# ---------------------------------------------------------------------------
# GİZLİ EMANET OYUĞU (BÖLGE 2 YÜKSEK SU KEMERİ: x = 2780, y = 268)
# ---------------------------------------------------------------------------

func _gizli_oyuk_kur() -> void:
	_gizli_alan = Area2D.new()
	_gizli_alan.name = "GizliEmanet"
	_gizli_alan.position = Vector2(2780.0, 268.0)
	_gizli_alan.collision_layer = 0
	_gizli_alan.collision_mask = A.KATMAN_OYUNCU
	add_child(_gizli_alan)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(74.0, 88.0)
	cs.position = Vector2(0.0, -44.0)
	cs.shape = rect
	_gizli_alan.add_child(cs)

	_gizli_gorsel = Node2D.new()
	_gizli_gorsel.z_index = -1
	_gizli_alan.add_child(_gizli_gorsel)

	# Altın-lacivert kadim parıltı halesi
	var hale := ColorRect.new()
	hale.position = Vector2(-84.0, -132.0)
	hale.size = Vector2(168.0, 168.0)
	hale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ATES_SHADER
	mat.set_shader_parameter("tint", Color(0.98, 0.80, 0.34, 0.45))
	mat.set_shader_parameter("hiz", 2.6)
	hale.material = mat
	_gizli_gorsel.add_child(hale)

	# Oyma tarihî yazıt tableti (kireçtaşı + lacivert oyma hat)
	var tablet_pts := PackedVector2Array([
		Vector2(-24, 0), Vector2(24, 0), Vector2(22, -52),
		Vector2(14, -66), Vector2(0, -72), Vector2(-14, -66), Vector2(-22, -52),
	])
	var tablet := Polygon2D.new()
	tablet.polygon = tablet_pts
	tablet.texture = DOKU_TAS
	tablet.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tablet.texture_scale = Vector2(2.0, 2.0)
	tablet.color = Color(0.98, 0.90, 0.72)
	_gizli_gorsel.add_child(tablet)
	_ink_kapali(_gizli_gorsel, tablet_pts, 2.2, 0)

	# Çivi/İbrani benzeri stilize oyma satırları
	for sy in [-52.0, -40.0, -28.0, -16.0]:
		var satir := Line2D.new()
		satir.points = PackedVector2Array([Vector2(-13.0, sy), Vector2(13.0, sy)])
		satir.width = 2.4
		satir.default_color = A.RENK_LACIVERT
		_gizli_gorsel.add_child(satir)

	# Yükselen altın parıltı zerreleri
	var p := CPUParticles2D.new()
	p.position = Vector2(0.0, -42.0)
	p.amount = 14
	p.lifetime = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(22.0, 24.0)
	p.direction = Vector2(0.0, -1.0)
	p.spread = 30.0
	p.gravity = Vector2(0.0, -14.0)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 36.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = A.RENK_ALTIN
	_gizli_gorsel.add_child(p)

	_gizli_ipucu = Label.new()
	_gizli_ipucu.text = "[F] Tarihî Yazıt"
	_gizli_ipucu.position = Vector2(-72.0, -102.0)
	_gizli_ipucu.size = Vector2(144.0, 22.0)
	_gizli_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gizli_ipucu.add_theme_font_size_override("font_size", 12)
	_gizli_ipucu.add_theme_color_override("font_color", A.RENK_ALTIN)
	_gizli_ipucu.add_theme_color_override("font_outline_color", Color.BLACK)
	_gizli_ipucu.add_theme_constant_override("outline_size", 3)
	_gizli_ipucu.visible = false
	_gizli_alan.add_child(_gizli_ipucu)

	_gizli_alan.body_entered.connect(func(b: Node) -> void:
		if b == oyuncu:
			_oyuncu_gizli_icinde = true
			if not gizli_bulundu:
				_gizli_al()
	)
	_gizli_alan.body_exited.connect(func(b: Node) -> void:
		if b == oyuncu:
			_oyuncu_gizli_icinde = false
			if _gizli_ipucu != null:
				_gizli_ipucu.visible = false
	)


func _gizli_etkilesim_kontrol() -> void:
	if _oyuncu_gizli_icinde and not gizli_bulundu and Input.is_action_just_pressed("etkilesim"):
		_gizli_al()


func _gizli_al() -> void:
	if gizli_bulundu:
		return
	gizli_bulundu = true
	if _gizli_ipucu != null:
		_gizli_ipucu.visible = false
	if _gizli_gorsel != null:
		var tw := create_tween()
		tw.tween_property(_gizli_gorsel, "modulate", Color(1.4, 1.3, 1.0, 1.0), 0.18)
		tw.tween_property(_gizli_gorsel, "modulate", Color(0.80, 0.76, 0.68, 0.72), 0.45)

	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.cal("iyiles", 0.02, 1.0)
	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null and ef.has_method("kivilcim"):
		ef.kivilcim(self, Vector2(2780.0, 232.0), A.RENK_ALTIN, 18, Vector2.UP)
	if hud != null and hud.has_method("kontrol_noktasi_goster"):
		hud.kontrol_noktasi_goster("GİZLİ EMANET BULUNDU — KUŞATMA YAZITI")
	_ilerleme_kaydet(false)


# ---------------------------------------------------------------------------
# BOSS ARENA DEMİR PARMAKLIK KAPILARI (7760 ve 9100)
# ---------------------------------------------------------------------------

func _arena_kapilari_kur() -> void:
	_sol_kapi = _demir_kapi_olustur(7760.0)
	_sag_kapi = _demir_kapi_olustur(9100.0)


func _demir_kapi_olustur(x: float) -> Dictionary:
	var zy := A.ZEMIN_Y
	var kapi_h := 220.0
	var kapi_w := 26.0

	# Üst taş kapı yuvası (sabit)
	var yuva := Polygon2D.new()
	yuva.z_index = 4
	yuva.polygon = PackedVector2Array([
		Vector2(x - 24.0, zy - kapi_h - 32.0), Vector2(x + 24.0, zy - kapi_h - 32.0),
		Vector2(x + 24.0, zy - kapi_h + 6.0), Vector2(x - 24.0, zy - kapi_h + 6.0),
	])
	yuva.texture = DOKU_TAS
	yuva.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	yuva.texture_scale = Vector2(1.6, 1.6)
	yuva.color = Color(0.84, 0.77, 0.68)
	add_child(yuva)
	_ink_kapali(self, yuva.polygon, 2.2, 4)

	# Hareketli demir parmaklık gövdesi (başlangıçta yukarıda ve açık)
	var body := StaticBody2D.new()
	var acik_y := zy - kapi_h - 10.0
	var kapali_y := zy
	body.position = Vector2(x, acik_y)
	body.collision_layer = A.KATMAN_DUNYA
	body.collision_mask = 0
	body.z_index = 2

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(kapi_w, kapi_h)
	cs.position = Vector2(0.0, -kapi_h * 0.5)
	cs.shape = rect
	cs.disabled = true
	body.add_child(cs)

	# Dövme demir dikey çubuklar, yatay kuşaklar ve alt dişler
	for bx in [-9.0, 0.0, 9.0]:
		var cubuk := ColorRect.new()
		cubuk.position = Vector2(bx - 2.5, -kapi_h)
		cubuk.size = Vector2(5.0, kapi_h - 10.0)
		cubuk.color = Color(0.20, 0.19, 0.21)
		body.add_child(cubuk)
		var dis := Polygon2D.new()
		dis.polygon = PackedVector2Array([
			Vector2(bx - 3.0, -10.0), Vector2(bx + 3.0, -10.0), Vector2(bx, 0.0)
		])
		dis.color = Color(0.34, 0.32, 0.34)
		body.add_child(dis)

	for by in [-28.0, -88.0, -148.0, -206.0]:
		var bant := ColorRect.new()
		bant.position = Vector2(-13.0, by)
		bant.size = Vector2(26.0, 7.0)
		bant.color = Color(0.26, 0.24, 0.26)
		body.add_child(bant)

	body.visible = false
	add_child(body)
	return {
		"body": body,
		"sekil": cs,
		"acik_y": acik_y,
		"kapali_y": kapali_y,
	}


func _kapi_durumu_ayarla(kapi: Dictionary, kapali: bool, animasyonlu: bool) -> void:
	if kapi.is_empty():
		return
	var body := kapi["body"] as StaticBody2D
	var cs := kapi["sekil"] as CollisionShape2D
	var hedef_y := float(kapi["kapali_y"]) if kapali else float(kapi["acik_y"])

	cs.set_deferred("disabled", not kapali)
	if kapali:
		body.visible = true

	if animasyonlu:
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BOUNCE if kapali else Tween.TRANS_CUBIC)
		tw.set_ease(Tween.EASE_OUT if kapali else Tween.EASE_IN_OUT)
		tw.tween_property(body, "position:y", hedef_y, 0.36 if kapali else 0.55)
		if not kapali:
			tw.tween_callback(func() -> void: body.visible = false)
	else:
		body.position.y = hedef_y
		body.reset_physics_interpolation()
		body.visible = kapali


# ---------------------------------------------------------------------------
# YIKILABİLİR ANFORALAR, SANDIKLAR VE BARİKATLAR
# ---------------------------------------------------------------------------

func _yikilabilir_koy(x: float, zemin_y: float, cesit: int = 0, can_dusur: bool = false) -> void:
	var y := YIKILABILIR.instantiate()
	y.position = Vector2(x, zemin_y - 24.0)
	y.cesit = cesit
	y.can_dusur = can_dusur
	add_child(y)


func _yikilabilirler_kur() -> void:
	var zy := A.ZEMIN_Y
	# Bölge 1: Başlangıçta hemen tatmin edici dövüş geri bildirimi
	_yikilabilir_koy(500.0, zy, 0, false)
	_yikilabilir_koy(545.0, zy, 0, false)
	_yikilabilir_koy(590.0, zy, 1, false)
	_yikilabilir_koy(1320.0, zy, 0, true)
	_yikilabilir_koy(1580.0, zy, 2, false)
	_yikilabilir_koy(1830.0, 424.0, 0, false)
	_yikilabilir_koy(2160.0, zy, 1, false)

	# Bölge 2: Gizli oyukta garantili şifa anforası + zeytinlik avlusu
	_yikilabilir_koy(2710.0, 268.0, 0, true)
	_yikilabilir_koy(3410.0, zy, 0, false)
	_yikilabilir_koy(3455.0, zy, 0, false)
	_yikilabilir_koy(3880.0, zy, 1, true)
	_yikilabilir_koy(4020.0, zy, 0, false)
	_yikilabilir_koy(4420.0, 442.0, 0, true)

	# Bölge 3: Orta hendek payandası + kuşatma rampaları
	_yikilabilir_koy(5355.0, 542.0, 0, true)
	_yikilabilir_koy(5830.0, zy, 0, false)
	_yikilabilir_koy(5885.0, zy, 2, false)
	_yikilabilir_koy(6200.0, zy, 0, true)
	_yikilabilir_koy(6680.0, zy, 1, false)
	_yikilabilir_koy(6740.0, zy, 2, false)
	_yikilabilir_koy(7020.0, zy, 0, true)
	_yikilabilir_koy(7355.0, zy, 0, true)

	# Bölge 4: Boss meydanı kenarlarında taktiksel anforalar
	_yikilabilir_koy(7910.0, zy, 0, true)
	_yikilabilir_koy(8955.0, zy, 0, false)


# ---------------------------------------------------------------------------
# DÜŞMAN YERLEŞİMİ (4 BÖLGELİ RİTİM VE SAVAŞ ÖĞRETİSİ)
# ---------------------------------------------------------------------------

func _dusman_koy(x: float, zemin_y: float, tip: int, devriye: float) -> void:
	var d := DUSMAN.instantiate()
	d.position = Vector2(x, zemin_y - 38.0)
	d.tip = tip
	d.devriye = devriye
	if d.has_signal("oldu"):
		d.oldu.connect(_on_dusman_oldu)
	add_child(d)


func _dusmanlar_kur() -> void:
	var zy := A.ZEMIN_Y
	# Tip sabitleri: 0 = MIZRAKLI, 1 = KALKANLI, 2 = OKCU

	# Bölge 1: Öncü mızraklı + iskelede okçu ve altta mızraklı
	_dusman_koy(1100.0, zy, 0, 150.0)
	_dusman_koy(1750.0, zy, 0, 140.0)
	_dusman_koy(1920.0, 424.0, 2, 55.0)

	# Bölge 2: Kalkanlı tanıtımı + kalkanlı & yüksek okçu ikilisi
	_dusman_koy(3650.0, zy, 1, 125.0)
	_dusman_koy(4120.0, zy, 1, 115.0)
	_dusman_koy(4375.0, 442.0, 2, 45.0)

	# Bölge 3: İki katlı kuşatma rampası (2 mızraklı, 1 kalkanlı, 2 okçu)
	_dusman_koy(6050.0, zy, 0, 140.0)
	_dusman_koy(6350.0, 420.0, 2, 70.0)
	_dusman_koy(6550.0, zy, 1, 130.0)
	_dusman_koy(6850.0, zy, 0, 140.0)
	_dusman_koy(7120.0, 450.0, 2, 60.0)


func _on_dusman_oldu(_dusman: Node = null) -> void:
	_yenilen_dusman += 1


# ---------------------------------------------------------------------------
# BÖLGE TETİKLEYİCİLERİ, KONTROL NOKTALARI, BOSS VE BİTİŞ AKIŞI
# ---------------------------------------------------------------------------

func _bolge_indeksi(x: float) -> int:
	if x >= 7600.0:
		return 3
	if x >= 4800.0:
		return 2
	if x >= 2200.0:
		return 1
	return 0


func _bolge_tetikle(idx: int) -> void:
	if idx < 0 or idx >= _ziyaret_bolgeler.size() or _ziyaret_bolgeler[idx]:
		return
	_ziyaret_bolgeler[idx] = true
	if hud == null or not hud.has_method("bolge_basligi_goster"):
		return
	match idx:
		0:
			hud.bolge_basligi_goster("Bölge I — Babil Kuşatma Kampı", "MÖ 587 · Kudüs Surları Önü")
		1:
			hud.bolge_basligi_goster("Bölge II — Zeytinlik Vadisi", "Kırık Su Kemeri ve Yamaç Hattı")
		2:
			hud.bolge_basligi_goster("Bölge III — Dış Hendek ve Rampalar", "Kuşatma Köprüleri ve Sur Tabyası")
		3:
			hud.bolge_basligi_goster("Bölge IV — Dış Sur Kapısı Meydanı", "Seçkin Savunucunun Hükmü")


func _bolge_ve_tetikleyicileri_kontrol() -> void:
	if oyuncu == null:
		return
	var ox: float = oyuncu.global_position.x
	_bolge_tetikle(_bolge_indeksi(ox))

	# Kalkanlı muhafız eğitim ipucu (Bölge 2)
	if not _kalkan_ipucu_verildi and ox >= 3400.0 and ox <= 3900.0:
		_kalkan_ipucu_verildi = true
		if hud != null and hud.has_method("ipucu_goster"):
			hud.ipucu_goster("Kalkanlı muhafız: Cirit (Q) ile kalkanı kır ya da Dash (Shift) ile arkasına geç", 5.0)

	# Boss karşılaşması tetiği (Bölge 4: x >= 7860)
	if not _boss_aktif and not boss_yenildi and ox >= 7860.0 and sur_komutani != null:
		_boss_savasini_baslat()


func _boss_savasini_baslat() -> void:
	_boss_aktif = true
	_kapi_durumu_ayarla(_sol_kapi, true, true)
	_kapi_durumu_ayarla(_sag_kapi, true, true)
	if oyuncu != null and oyuncu.has_method("kamera_sinir_ayarla"):
		oyuncu.kamera_sinir_ayarla(A.ARENA_SOL - 40.0, A.ARENA_SAG + 40.0, 0.0, float(A.EKRAN_H))

	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null:
		if ef.has_method("kamera_sars"):
			ef.kamera_sars(6.5, 0.24)
		if ef.has_method("toz"):
			ef.toz(self, Vector2(7760.0, A.ZEMIN_Y), 10)
			ef.toz(self, Vector2(9100.0, A.ZEMIN_Y), 10)

	if sur_komutani != null and sur_komutani.has_method("uyandir"):
		sur_komutani.uyandir(A.ARENA_SOL, A.ARENA_SAG)


func _on_boss_yenildi() -> void:
	if boss_yenildi:
		return
	boss_yenildi = true
	_boss_aktif = false
	_yenilen_dusman += 1

	_kapi_durumu_ayarla(_sol_kapi, false, true)
	_kapi_durumu_ayarla(_sag_kapi, false, true)

	if oyuncu != null and oyuncu.has_method("kamera_serbest_birak"):
		oyuncu.kamera_serbest_birak()
	if hud != null and hud.has_method("boss_cubugu_kapat"):
		hud.boss_cubugu_kapat()
	if cikis != null and cikis.has_method("kilidi_ac"):
		cikis.kilidi_ac()

	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null and ef.has_method("toz"):
		ef.toz(self, Vector2(9100.0, A.ZEMIN_Y), 12)
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.cal("zafer", 0.0, 0.0)
	if hud != null and hud.has_method("kontrol_noktasi_goster"):
		hud.kontrol_noktasi_goster("Dış Sur Kapısı açıldı — Kudüs surlarına ilerle")

	_ilerleme_kaydet(false)


func _on_kontrol_noktasi_etkinlesti(indeks: int, _konum: Vector2) -> void:
	_aktif_kontrol_indeks = maxi(_aktif_kontrol_indeks, indeks)
	if hud != null and hud.has_method("kontrol_noktasi_goster"):
		hud.kontrol_noktasi_goster("KONTROL NOKTASI %d — ATEŞ YANDI" % indeks)
	_ilerleme_kaydet(false)


func _on_oyuncu_yeniden_dogdu() -> void:
	if hud != null and hud.has_method("olum_perdesi_gizle"):
		hud.olum_perdesi_gizle()
	_boss_arenasini_sifirla()


func _on_kontrol_noktasina_don() -> void:
	_boss_arenasini_sifirla()
	if oyuncu != null and oyuncu.has_method("_yeniden_dog"):
		oyuncu._yeniden_dog()


func _boss_arenasini_sifirla() -> void:
	if _boss_aktif and not boss_yenildi:
		_boss_aktif = false
		_kapi_durumu_ayarla(_sol_kapi, false, false)
		_kapi_durumu_ayarla(_sag_kapi, false, false)
		if oyuncu != null and oyuncu.has_method("kamera_serbest_birak"):
			oyuncu.kamera_serbest_birak()
		if hud != null and hud.has_method("boss_cubugu_kapat"):
			hud.boss_cubugu_kapat()
		if sur_komutani != null and sur_komutani.has_method("sifirla"):
			sur_komutani.sifirla()


func _ilerleme_kaydet(tamamlandi: bool) -> void:
	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit == null or not kayit.has_method("kaydet"):
		return
	var veri := {
		"kontrol_noktasi": _aktif_kontrol_indeks,
		"gizli_bulundu": gizli_bulundu,
		"bolum_tamamlandi": tamamlandi,
	}
	if tamamlandi:
		veri["en_iyi_sure"] = _gecen_sure
	kayit.kaydet(veri)


func _bitir() -> void:
	if bitti:
		return
	bitti = true
	if oyuncu != null:
		oyuncu.kontrol_acik = false
	if duraklat != null:
		duraklat.kilitli = true

	_ilerleme_kaydet(true)

	var kayit := get_node_or_null("/root/KayitYoneticisi")
	if kayit != null:
		var hasar := int(oyuncu.toplam_hasar_alindi) if oyuncu != null else 0
		kayit.set("son_kosu_ozet", {
			"sure": _gecen_sure,
			"alinan_hasar": hasar,
			"yenilen_savunucu": _yenilen_dusman,
			"gizli_yazit": gizli_bulundu,
			"gizli_bulundu": gizli_bulundu,
			"boss_yenildi": boss_yenildi,
		})

	bitti_sinyali.emit()

	if not otomatik_gecis:
		return

	# Altın gün batımı geçiş perdesi -> Çağ Geçişi sahnesi
	var perde_kat := CanvasLayer.new()
	perde_kat.layer = 50
	add_child(perde_kat)
	var perde := ColorRect.new()
	perde.size = Vector2(float(A.EKRAN_W), float(A.EKRAN_H))
	perde.color = Color(0.96, 0.78, 0.42, 0.0)
	perde_kat.add_child(perde)

	var tw := create_tween()
	tw.tween_property(perde, "color:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if ResourceLoader.exists("res://scenes/cag_gecisi.tscn"):
			get_tree().change_scene_to_file("res://scenes/cag_gecisi.tscn")
		elif hud != null and hud.has_method("bitis_goster"):
			perde_kat.queue_free()
			hud.bitis_goster()
	)


# ---------------------------------------------------------------------------
# ÇİZİM YARDIMCILARI (MÜREKKEP DIŞ ÇİZGİLER)
# ---------------------------------------------------------------------------

func _ink_cerceve(ebeveyn: Node2D, w: float, h: float, kalinlik: float) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var pts := PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh), Vector2(-hw, -hh)
	])
	var l := Line2D.new()
	l.points = pts
	l.width = kalinlik
	l.default_color = A.RENK_MUREKKEP
	l.joint_mode = Line2D.LINE_JOINT_SHARP
	ebeveyn.add_child(l)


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
