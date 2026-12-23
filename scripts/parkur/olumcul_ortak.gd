extends RefCounted
# Babil V0.4 — "öldüren" nesnelerin ortak dili (tasarım §3.1) ve küçük yardımcılar.
# Can götürenler bronz/ahşap ve sivri uçludur; öldürenler kızıl-siyah zikzak şerit taşır.

const N = preload("res://scripts/parkur/nesne_ortak.gd")

const KIZIL := Color("9e1b2f")
const KIZIL_ACIK := Color("d6364a")
const MUREKKEP := Color(0.11, 0.08, 0.07, 1.0)
const DIS := 16.0       # zikzak diş genişliği
const PAY := 6.0        # ölümcül alan görünen biçimden her yanda bu kadar küçüktür
const TASMA := 24.0     # şerit ölümcül alanın iki yanından en az bu kadar taşar
const NABIZ := 1.2      # parlaklık nabzı (sn)


# Gövdenin dünya dikdörtgeni. CarpismaSekli yoksa ayakta oyuncu ölçüsü varsayılır.
static func govde(b: Node2D) -> Rect2:
	var cs := b.get_node_or_null(^"CarpismaSekli") as CollisionShape2D
	if cs != null:
		var kutu := cs.shape as RectangleShape2D
		if kutu != null:
			return Rect2(cs.global_position - kutu.size * 0.5, kutu.size)
	return Rect2(b.global_position - Vector2(14, 36), Vector2(28, 72))


static func oyuncu(n: Node) -> Node2D:
	return n.get_tree().get_first_node_in_group(&"oyuncu") as Node2D


# true: ölüm bu çağrıyla başladı (oyuncu zaten ölüyorsa false).
static func oldur(b: Object, neden: String) -> bool:
	if b != null and b.has_method("oldur"):
		var sonuc: Variant = b.call("oldur", neden)
		return true if sonuc == null else bool(sonuc)
	return false


# Perdesi ayarlanmış tek ses kanalı (SesYoneticisi sabit perde vermediği için).
static func calici(n: Node, ad: String, perde: float, db := -3.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/ses/%s.wav" % ad)
	p.pitch_scale = perde
	p.volume_db = db
	n.add_child(p)
	return p


static func cal(p: AudioStreamPlayer) -> void:
	if p != null and p.is_inside_tree() and DisplayServer.get_name() != "headless":
		p.play()


# Yatay zikzak şerit: y üst kenar, 16 px dişler. Bir kez çizilir; nabız self_modulate iledir.
# Dişlerin tümü tek çokgen + tek çizgidir (diş başına çizim çağrısı olmaz).
static func serit(c: CanvasItem, x0: float, x1: float, y: float, kalin := 12.0) -> void:
	c.draw_rect(Rect2(x0 - 2.0, y - 2.0, x1 - x0 + 4.0, kalin + 4.0), MUREKKEP)
	var uc := PackedVector2Array()
	var dip := y + kalin - 1.0   # dipler tabandan 1 px yukarıda: çokgen kendine değmez
	uc.append(Vector2(x0, dip))
	var x := x0
	while x < x1 - 0.5:
		var w := minf(DIS, x1 - x)
		uc.append(Vector2(x + w * 0.5, y))
		uc.append(Vector2(x + w, dip))
		x += DIS
	_zikzak(c, uc, Vector2(x1, y + kalin), Vector2(x0, y + kalin), 1.6)


# Dikey zikzak (uçurum yüzü): x duvar çizgisi, yon dişlerin baktığı taraf (+1 sağ).
static func serit_dik(c: CanvasItem, x: float, y0: float, y1: float, yon: float, kalin := 9.0) -> void:
	c.draw_rect(Rect2(x - (kalin + 1.0 if yon < 0 else 1.0), y0, kalin + 2.0, y1 - y0), MUREKKEP)
	var uc := PackedVector2Array()
	var dip := x + yon
	uc.append(Vector2(dip, y0))
	var y := y0
	while y < y1 - 0.5:
		var h := minf(DIS, y1 - y)
		uc.append(Vector2(x + kalin * yon, y + h * 0.5))
		uc.append(Vector2(dip, y + h))
		y += DIS
	_zikzak(c, uc, Vector2(x, y1), Vector2(x, y0), 1.4)


static func _zikzak(c: CanvasItem, uc: PackedVector2Array, taban_son: Vector2, taban_bas: Vector2, cizgi: float) -> void:
	var cokgen := uc.duplicate()
	cokgen.append(taban_son)
	cokgen.append(taban_bas)
	c.draw_colored_polygon(cokgen, KIZIL)
	c.draw_polyline(uc, KIZIL_ACIK, cizgi)


# Yalnız şeridin parlaklığı yavaşça atar (yeniden çizim gerektirmez).
static func nabiz(c: CanvasItem, t: float) -> void:
	var k := 1.0 + 0.3 * sin(TAU * t / NABIZ)
	c.self_modulate = Color(k, k, k)


static func cizim(ust: Node, ciz: Callable, z := 0) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(ciz.bind(n))
	ust.add_child(n)
	return n
