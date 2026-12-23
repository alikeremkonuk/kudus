class_name GergiBezi
extends Area2D
# Gergi bezi (M8). Konum = üst yüzeyin ORTASI. Üstüne düşen oyuncuyu oyuncu.firlat(vy) ile fırlatır.
# Üstünde yürümek fırlatmaz; düşmanlar etkilenmez; katı gövdesi yoktur.

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const O = preload("res://scripts/parkur/olumcul_ortak.gd")

signal firlatti(vy: float)

const VY_ZIPLA := -860.0
const VY_BOS := -420.0
const VY_DALIS := -980.0
const DUSME_ESIGI := 60.0
const COKME_SURE := 0.18
const COKME_ACI := 0.30      # rad; kumaş yarımlarının en büyük sarkması
const BOSTA_ACI := 0.025

@export var genislik: float = 96.0

var _sol := Node2D.new()
var _sag := Node2D.new()
var _cokme_t := 0.0
var _cokme_guc := 0.0
var _bekleme := 0.0
var _onceki_ayak := INF
var _onceki_vy := 0.0


func _ready() -> void:
	var s := RectangleShape2D.new()
	s.size = Vector2(genislik, 24)
	$CarpismaSekli.shape = s
	$CarpismaSekli.position = Vector2(0, -12)
	monitoring = false   # algılama ayak yüksekliğiyle yapılır
	_sol.position = Vector2(-genislik * 0.5, -10)
	_sag.position = Vector2(genislik * 0.5, -10)
	_sol.rotation = BOSTA_ACI
	_sag.rotation = -BOSTA_ACI
	_sol.draw.connect(_ciz_kumas.bind(_sol, 1.0))
	_sag.draw.connect(_ciz_kumas.bind(_sag, -1.0))
	add_child(_sol)
	add_child(_sag)


func _physics_process(d: float) -> void:
	_bekleme = maxf(_bekleme - d, 0.0)
	if _cokme_t > 0.0:
		_cokme_t = maxf(_cokme_t - d, 0.0)
		var u := 1.0 - _cokme_t / COKME_SURE
		var aci := BOSTA_ACI + COKME_ACI * _cokme_guc * sin(u * PI) * (1.0 - u * 0.3)
		_sol.rotation = aci
		_sag.rotation = -aci
	var o := O.oyuncu(self) as CharacterBody2D
	if o == null or o.get("oluyor") == true:
		_onceki_ayak = INF
		return
	var g := O.govde(o)
	var yari := genislik * 0.5
	if g.end.x <= global_position.x - yari or g.position.x >= global_position.x + yari:
		_onceki_ayak = INF
		return
	var ust := global_position.y
	var ayak := g.end.y
	var vy := o.velocity.y
	if _bekleme <= 0.0:
		# Yere değmeden bir kare önce yakala: iniş karesinde vy sıfırlanır ve zıplama tamponu araya girebilirdi.
		var yaklasiyor := vy > DUSME_ESIGI and not o.is_on_floor() and ayak <= ust + 8.0 and ayak + vy * d >= ust - 1.0
		var indi := _onceki_vy > DUSME_ESIGI and _onceki_ayak < ust - 3.0 and ayak >= ust - 3.0 and ayak <= ust + 8.0
		if yaklasiyor or indi:
			_firlat(o, maxf(vy, _onceki_vy))
	_onceki_ayak = ayak
	_onceki_vy = vy


func _firlat(o: CharacterBody2D, dusus_hizi: float) -> void:
	if not o.has_method("firlat"):
		return
	var vy := VY_BOS
	if o.has_method("dalista_mi") and o.dalista_mi():
		vy = VY_DALIS
	elif o.has_method("zipla_basili_mi") and o.zipla_basili_mi():
		vy = VY_ZIPLA
	_bekleme = 0.15
	_cokme_t = COKME_SURE
	_cokme_guc = clampf(dusus_hizi / 700.0, 0.45, 1.0)
	o.firlat(vy)
	N.ses(self, "parkur_yay")
	N.toz(self, global_position + Vector2(0, -4), 5)
	firlatti.emit(vy)


# Kazıklar ve bağ ipleri (durağan).
func _draw() -> void:
	var yari := genislik * 0.5
	for yon in [-1.0, 1.0]:
		var x: float = yon * (yari + 4.0)
		N.levha(self, Rect2(x - 4.0, -20.0, 8.0, 24.0), N.SEDIR)
		N.levha(self, Rect2(x - 5.0, -23.0, 10.0, 5.0), N.BRONZ)
		draw_line(Vector2(x, -12.0), Vector2(x + yon * 9.0, 2.0), N.M, 3.0)
		draw_line(Vector2(x, -12.0), Vector2(x + yon * 9.0, 2.0), N.KREM, 1.4)


# Yarım kumaş: kazıktan ortaya doğru, lacivert-krem çizgili; sarkma düğüm döndürülerek verilir.
func _ciz_kumas(c: Node2D, yon: float) -> void:
	var boy := genislik * 0.5 + 1.0
	var serit_w := boy / 4.0
	for i in 4:
		var x0 := yon * serit_w * i
		var r := Rect2(minf(x0, x0 + yon * serit_w), 0.0, serit_w, 12.0)
		c.draw_rect(r, N.A.RENK_LACIVERT if i % 2 == 0 else N.KREM)
	c.draw_line(Vector2.ZERO, Vector2(yon * boy, 0), N.M, 2.0)
	c.draw_line(Vector2(0, 12), Vector2(yon * boy, 12), N.M, 2.5)
	c.draw_line(Vector2(0, 2), Vector2(yon * boy, 2), Color(1, 0.96, 0.82, 0.55), 1.2)
	N.percin(c, Vector2(yon * 4.0, 6.0))
