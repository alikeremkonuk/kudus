extends Node2D
# Oyuncu parkur mekaniklerini elle ve otomatik denemek için küçük deneme sahnesi (Ajan A).
# Geometri kodla kurulur; sayılar tasarım belgesindeki ölçü diline göre seçilmiştir.
# Elle: Godot'ta scenes/parkur/deneme_oyuncu.tscn çalıştır. W zıpla/tırman, S çömel/kay/sarkıl, A/D yürü.

const A = preload("res://scripts/ayarlar.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const KENAR_SAHNE: PackedScene = preload("res://scenes/parkur/tutunma_kenari.tscn")
const HALAT_SAHNE: PackedScene = preload("res://scenes/parkur/tirmanma_halati.tscn")

const MUREKKEP := Color(0.10, 0.07, 0.06)
const TAS := Color(0.64, 0.52, 0.38)
const TAS_ACIK := Color(0.86, 0.74, 0.54)
const TOPRAK := Color(0.52, 0.34, 0.22)
const AHSAP := Color(0.56, 0.36, 0.20)

# Dünya yüzeyi ve deneme yerleri (testler de bunları kullanır)
const ZEMIN_Y := 580.0
const ERZAK := Rect2(400, 430, 220, 150)       # 150 px: zıplamayla aşılamaz, tutunma gerekir (kenar iki ucunda)
const BASAMAK120 := Rect2(760, 460, 120, 120)  # 120 px: kenar sekmesi bölgesi (tutunma olmadan çıkılır)
const HALAT_X := 940.0
const HALAT_UST := 300.0
const HALAT_ALT := 580.0
const TABLA := Rect2(1030, 340, 320, 16)       # tek yönlü tabla, üst yüzey y = 340
const ALCAK_TAVAN := Rect2(1700, 440, 320, 84) # alt yüzey 524: iç yükseklik 56
const BLOK_X := 2300.0                         # itilebilir blok merkez x
const CUKUR_SOL := 2700.0
const CUKUR_SAG := 2900.0
const EMNIYET := Vector2(2640, 542)

@onready var oyuncu: CharacterBody2D = $Oyuncu

var halat: Node2D = null
var blok: CharacterBody2D = null
var _dikdortgenler: Array = []   # [Rect2, Color, Color]
var _kenarlar: Array = []        # [Vector2, int]


class DenemeBlok extends CharacterBody2D:
	# Ajan B'nin ItilebilirBlok'unun yer tutucusu: itilebilir grubu, it() ve yerçekimi.
	func _ready() -> void:
		add_to_group("itilebilir")
		collision_layer = 64
		collision_mask = 81

	func it(yon: int, d: float) -> void:
		move_and_collide(Vector2(float(yon) * 110.0 * d, 0.0))

	func _physics_process(d: float) -> void:
		velocity.x = 0.0
		velocity.y = minf(velocity.y + 1520.0 * d, 820.0)
		move_and_slide()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.62, 0.74, 0.86))
	_zemin(-40.0, ZEMIN_Y, CUKUR_SOL + 40.0, 220.0)
	_zemin(CUKUR_SAG, ZEMIN_Y, 700.0, 220.0)
	_tas(Rect2(-80, -300, 40, 900))                    # sol sınır duvarı
	_tas(ERZAK)
	_kenar(ERZAK.position, 1)
	_kenar(Vector2(ERZAK.end.x, ERZAK.position.y), -1)
	_tas(BASAMAK120)
	_kenar(BASAMAK120.position, 1)
	_kenar(Vector2(BASAMAK120.end.x, BASAMAK120.position.y), -1)
	_ahsap(TABLA)
	_tas(ALCAK_TAVAN)
	_halat_kur()
	_blok_kur()
	oyuncu.parkur_acik = true
	oyuncu.collision_mask |= P.KATMAN_ITILEBILIR
	oyuncu.seviye_sinir_ayarla(Rect2(-200, -300, 3600, 1300))
	oyuncu.emniyet_ayarla(EMNIYET)
	oyuncu.kontrol_noktasi_ayarla(oyuncu.global_position)
	oyuncu.emniyet_ayarla(EMNIYET)
	move_child(oyuncu, get_child_count() - 1)   # oyuncu halat ve bloğun üstünde çizilsin
	queue_redraw()


func _draw() -> void:
	# Basit gökyüzü bandı (kamera sınırından büyük)
	draw_rect(Rect2(-300, -400, 4000, 1500), Color(0.62, 0.74, 0.86))
	draw_rect(Rect2(-300, 300, 4000, 300), Color(0.72, 0.80, 0.86))
	for r in _dikdortgenler:
		var rc: Rect2 = r[0]
		draw_rect(rc, r[1])
		draw_rect(Rect2(rc.position, Vector2(rc.size.x, minf(6.0, rc.size.y))), r[2])
		draw_rect(rc, MUREKKEP, false, 2.0)
	# Tutunulabilir kenar işareti: açık kumtaşı pervaz + çentik
	for k in _kenarlar:
		var p: Vector2 = k[0]
		var yon: int = k[1]
		draw_line(p + Vector2(0, -1), p + Vector2(float(yon) * 16.0, -1), TAS_ACIK, 4.0)
		draw_line(p + Vector2(float(yon) * 7.0, 0), p + Vector2(float(yon) * 7.0, 8.0), MUREKKEP, 2.0)
	# Yer işaretleri
	draw_rect(Rect2(CUKUR_SOL, ZEMIN_Y, CUKUR_SAG - CUKUR_SOL, 400), Color(0.18, 0.12, 0.10))


func _zemin(x: float, y: float, w: float, h: float) -> void:
	_govde(Rect2(x, y, w, h), 1, false)
	_dikdortgenler.append([Rect2(x, y, w, h), TOPRAK, Color(0.74, 0.60, 0.40)])


func _tas(r: Rect2) -> void:
	_govde(r, 1, false)
	_dikdortgenler.append([r, TAS, TAS_ACIK])


func _ahsap(r: Rect2) -> void:
	_govde(r, 16, true)
	_dikdortgenler.append([r, AHSAP, Color(0.76, 0.54, 0.30)])


func _govde(r: Rect2, katman: int, tek_yon: bool) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = r.position + r.size * 0.5
	b.collision_layer = katman
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	cs.one_way_collision = tek_yon
	b.add_child(cs)
	add_child(b)
	return b


func _kenar(konum: Vector2, yon: int) -> void:
	var k := KENAR_SAHNE.instantiate()
	k.tutunma_yonu = yon
	k.position = konum
	add_child(k)
	_kenarlar.append([konum, yon])


func _halat_kur() -> void:
	halat = HALAT_SAHNE.instantiate()
	halat.y_ust = HALAT_UST
	halat.y_alt = HALAT_ALT
	halat.position = Vector2(HALAT_X, 0.0)
	add_child(halat)


func _blok_kur() -> void:
	blok = DenemeBlok.new()
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(56, 56)
	cs.shape = s
	blok.add_child(cs)
	blok.position = Vector2(BLOK_X, ZEMIN_Y - 28.0 - 0.5)
	add_child(blok)
	var gorsel := Polygon2D.new()
	gorsel.polygon = PackedVector2Array([Vector2(-28, -28), Vector2(28, -28), Vector2(28, 28), Vector2(-28, 28)])
	gorsel.color = Color(0.58, 0.58, 0.54)
	blok.add_child(gorsel)
	var halka := Polygon2D.new()
	halka.polygon = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)])
	halka.color = Color(0.76, 0.54, 0.24)
	blok.add_child(halka)
