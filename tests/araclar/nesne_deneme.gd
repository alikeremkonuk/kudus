extends Node2D
# Yalnız deneme sahneleri için sabit kameralı, oynanabilir kısa parkur.
const N = preload("res://scripts/parkur/nesne_ortak.gd")
const GOK = preload("res://assets/gorsel/bg_gokyuzu.png")
const SUR = preload("res://assets/gorsel/bg_surlar.png")
const TAS = preload("res://assets/gorsel/doku_tas.png")

@export var tur: String
@export var baslik: String
@export var ipucu: String

var _zeminler: Array[Rect2] = []


func _ready() -> void:
	match tur:
		"coken_karo":
			_zemin(Rect2(0, 500, 544, 220))
			_zemin(Rect2(544, 560, 192, 160))
			_zemin(Rect2(736, 500, 544, 220))
		"emniyet_noktasi", "olum_cukuru":
			_zemin(Rect2(0, 500, 634, 220))
			_zemin(Rect2(762, 500, 518, 220))
		"kutuk_kaynagi":
			_zemin(Rect2(0, 500, 1280, 220))
			_zemin(Rect2(821, 364, 90, 22))
		"hareketli_platform":
			_zemin(Rect2(0, 500, 492, 220))
			_zemin(Rect2(492, 566, 360, 154))
			_zemin(Rect2(852, 430, 428, 290))
		_:
			_zemin(Rect2(0, 500, 1280, 220))
	for x in [280, 980]:
		_carpisma(Rect2(x, 100, 20, 550))
	var o = preload("res://scenes/oyuncu.tscn").instantiate()
	o.position = Vector2(415, 462)
	o.get_node("Kamera").enabled = false
	o.collision_mask |= N.P.KATMAN_ITILEBILIR
	if "parkur_acik" in o:
		o.parkur_acik = true
	add_child(o)
	if o.has_method("emniyet_ayarla"):
		o.emniyet_ayarla(o.position)
	var kam := Camera2D.new()
	kam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	kam.position = Vector2(640, 423)
	kam.zoom = Vector2(1.7, 1.7)
	add_child(kam)
	kam.make_current()
	var baslik_alani := Node2D.new()
	baslik_alani.z_index = 50
	baslik_alani.draw.connect(_baslik_ciz.bind(baslik_alani))
	add_child(baslik_alani)
	get_node("/root/EfektYoneticisi").kamera_kaydet(kam)


func _zemin(r: Rect2) -> void:
	_zeminler.append(r)
	_carpisma(r)


func _carpisma(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = r.size
	b.position = r.get_center()
	b.add_child(cs)
	add_child(b)


func _draw() -> void:
	var ekran := Rect2(263, 211, 754, 424)
	draw_texture_rect(GOK, ekran, false)
	draw_texture_rect(SUR, ekran, false, Color(1, 1, 1, 0.65))
	draw_rect(ekran, Color(0.97, 0.69, 0.42, 0.17))
	for r in _zeminler:
		draw_texture_rect(TAS, r, true, Color("a4866d"))
		draw_rect(r, N.M, false, 2)
		for i in range(0, int(r.size.x), 78):
			N.levha(self, Rect2(r.position.x + i, r.position.y, minf(78, r.size.x - i), 16), N.TAS)


func _baslik_ciz(n: Node2D) -> void:
	n.draw_rect(Rect2(263, 211, 754, 62), Color("291e1a"))
	n.draw_line(Vector2(263, 273), Vector2(1017, 273), N.ALTIN, 2)
	n.draw_string(ThemeDB.fallback_font, Vector2(288, 237), baslik, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, N.ALTIN)
	n.draw_string(ThemeDB.fallback_font, Vector2(288, 259), ipucu, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, N.KREM)
