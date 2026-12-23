class_name TirmanmaHalati
extends Area2D
# Halat / zincir (M2). Düğümün global_position.x'i halat eksenidir; y_ust / y_alt DÜNYA y koordinatıdır.
# Alan 24 px genişliğindedir. Yalnız oyuncu sorgular (katman PARKUR). Görsel _draw() ile bir kez çizilir,
# yalnız uzama sırasında yeniden çizilir.

signal uzadi

const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const HALAT_ANA := Color(0.62, 0.46, 0.26, 1.0)
const HALAT_ACIK := Color(0.82, 0.66, 0.40, 1.0)
const ZINCIR_ANA := Color(0.46, 0.44, 0.42, 1.0)
const ZINCIR_ACIK := Color(0.74, 0.70, 0.62, 1.0)
const GENISLIK := 24.0
const UZAMA_SURE := 1.0

enum Tur { HALAT, ZINCIR }

@export var y_ust: float = 0.0:
	set(v):
		y_ust = v
		_guncelle()
@export var y_alt: float = 100.0:
	set(v):
		y_alt = v
		_guncelle()
@export var tur: int = Tur.HALAT:
	set(v):
		tur = v
		queue_redraw()
@export var uzatilmis_ust: float = NAN
@export var uzatilmis_alt: float = NAN
@export var kayit_anahtari: String = ""

var _uzama_tween: Tween = null
var _uzatildi: bool = false
var _cs: CollisionShape2D = null


func _ready() -> void:
	add_to_group("tirmanma_halati")
	add_to_group("kalici_acilir")
	collision_layer = P.KATMAN_PARKUR
	collision_mask = 0
	monitoring = false
	monitorable = true
	_guncelle()


func x_konum() -> float:
	return global_position.x


func uzatildi_mi() -> bool:
	return _uzatildi


# Şalter çekilince NAN olmayan uca 1,0 sn içinde uzar.
func kalici_ac() -> void:
	if _uzatildi:
		return
	_uzatildi = true
	var hedef_ust: float = y_ust if is_nan(uzatilmis_ust) else uzatilmis_ust
	var hedef_alt: float = y_alt if is_nan(uzatilmis_alt) else uzatilmis_alt
	if not is_inside_tree():
		y_ust = hedef_ust
		y_alt = hedef_alt
		return
	if _uzama_tween != null and _uzama_tween.is_valid():
		_uzama_tween.kill()
	_uzama_tween = create_tween()
	_uzama_tween.set_parallel(true)
	_uzama_tween.tween_property(self, "y_ust", hedef_ust, UZAMA_SURE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_uzama_tween.tween_property(self, "y_alt", hedef_alt, UZAMA_SURE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_uzama_tween.chain().tween_callback(func() -> void: uzadi.emit())


# Kayıttan yüklemede animasyonsuz uzatır.
func kalici_ac_aninda() -> void:
	if _uzama_tween != null and _uzama_tween.is_valid():
		_uzama_tween.kill()
	_uzatildi = true
	if not is_nan(uzatilmis_ust):
		y_ust = uzatilmis_ust
	if not is_nan(uzatilmis_alt):
		y_alt = uzatilmis_alt
	uzadi.emit()


func _guncelle() -> void:
	if not is_inside_tree():
		return
	if _cs == null:
		_cs = get_node_or_null("CollisionShape2D") as CollisionShape2D
		if _cs == null:
			_cs = CollisionShape2D.new()
			_cs.name = "CollisionShape2D"
			add_child(_cs)
		# Paylaşılan sahne kaynağı değişmesin: her halat kendi şeklini taşır.
		_cs.shape = RectangleShape2D.new()
	(_cs.shape as RectangleShape2D).size = Vector2(GENISLIK, maxf(y_alt - y_ust, 4.0))
	_cs.position = Vector2(0.0, (y_ust + y_alt) * 0.5 - global_position.y)
	queue_redraw()


func _draw() -> void:
	var ust: float = y_ust - global_position.y
	var alt: float = y_alt - global_position.y
	if alt - ust < 2.0:
		return
	var ana: Color = HALAT_ANA if tur == Tur.HALAT else ZINCIR_ANA
	var acik: Color = HALAT_ACIK if tur == Tur.HALAT else ZINCIR_ACIK
	if tur == Tur.HALAT:
		# İki bükümlü halat: mürekkep kontur, ana renk, bükümü gösteren çapraz çentikler
		draw_line(Vector2(0.0, ust), Vector2(0.0, alt), MUREKKEP, 7.0)
		draw_line(Vector2(0.0, ust), Vector2(0.0, alt), ana, 4.2)
		var y: float = ust + 3.0
		while y < alt - 2.0:
			draw_line(Vector2(-2.2, y + 3.0), Vector2(2.2, y), acik, 1.4)
			y += 7.0
		# Tepede bağlama düğümü
		draw_circle(Vector2(0.0, ust), 4.0, MUREKKEP)
		draw_circle(Vector2(0.0, ust), 2.6, ana)
	else:
		# Zincir: dönüşümlü dikey ve yatay halkalar
		var y2: float = ust + 2.0
		var dikey: bool = true
		while y2 < alt - 4.0:
			if dikey:
				draw_rect(Rect2(-2.6, y2, 5.2, 9.0), MUREKKEP, false, 2.4)
				draw_rect(Rect2(-1.4, y2 + 1.0, 2.8, 7.0), acik, false, 1.0)
			else:
				draw_rect(Rect2(-4.4, y2 + 2.0, 8.8, 4.0), MUREKKEP, false, 2.4)
				draw_rect(Rect2(-3.2, y2 + 3.0, 6.4, 2.0), ana, false, 1.0)
			dikey = not dikey
			y2 += 7.0
		draw_rect(Rect2(-5.0, ust - 3.0, 10.0, 6.0), MUREKKEP)
		draw_rect(Rect2(-3.6, ust - 2.0, 7.2, 4.0), ZINCIR_ACIK)
