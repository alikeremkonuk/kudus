extends Node
# Kudüs — Babil Demo V0.2: Havuzlu SFX ve dikişsiz ortam sesi yöneticisi.

const HAVUZ_BOYUTU := 10
const ORTAM_TABAN_DB := -11.0

var _havuz: Array[AudioStreamPlayer] = []
var _sonraki_slot: int = 0
var _ortam_oynatici: AudioStreamPlayer
var _ortam_aktif: bool = false
var _ortam_ad: String = ""
var _genel_db: float = 0.0
var _onbellek: Dictionary = {}
var _headless: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_headless = DisplayServer.get_name() == "headless"

	for i in HAVUZ_BOYUTU:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx_%d" % i
		add_child(p)
		_havuz.append(p)

	_ortam_oynatici = AudioStreamPlayer.new()
	_ortam_oynatici.name = "OrtamOynatici"
	_ortam_oynatici.finished.connect(_on_ortam_bitti)
	add_child(_ortam_oynatici)

	# Kısa efektlerin ilk dosya okuması hareket veya vuruş karesine kalmasın.
	if not _headless:
		for dosya in ResourceLoader.list_directory("res://assets/ses"):
			if dosya.ends_with(".wav") and not dosya.begins_with("ortam_"):
				_akisi_al(dosya.get_basename())


func _akisi_al(ad: String) -> AudioStream:
	if ad.is_empty():
		return null
	if _onbellek.has(ad):
		return _onbellek[ad] as AudioStream
	var yol := "res://assets/ses/%s.wav" % ad
	if not ResourceLoader.exists(yol):
		_onbellek[ad] = null
		return null
	var akis := load(yol) as AudioStream
	_onbellek[ad] = akis
	return akis


func cal(ad: String, pitch_sapma: float = 0.08, db: float = 0.0) -> void:
	if _headless or _havuz.is_empty():
		return
	var akis := _akisi_al(ad)
	if akis == null:
		return

	var secilen: AudioStreamPlayer = null
	for i in HAVUZ_BOYUTU:
		var idx := (_sonraki_slot + i) % HAVUZ_BOYUTU
		if not _havuz[idx].playing:
			secilen = _havuz[idx]
			_sonraki_slot = (idx + 1) % HAVUZ_BOYUTU
			break
	if secilen == null:
		secilen = _havuz[_sonraki_slot]
		_sonraki_slot = (_sonraki_slot + 1) % HAVUZ_BOYUTU

	secilen.stream = akis
	secilen.volume_db = db + _genel_db
	var sapma := absf(pitch_sapma)
	if sapma > 0.0001:
		secilen.pitch_scale = clampf(1.0 + _rng.randf_range(-sapma, sapma), 0.5, 2.0)
	else:
		secilen.pitch_scale = 1.0
	secilen.play()


func ortam_baslat(ad: String = "ortam_babil") -> void:
	if _headless or _ortam_oynatici == null:
		_ortam_aktif = true
		_ortam_ad = ad
		return
	if _ortam_aktif and _ortam_ad == ad and _ortam_oynatici.playing:
		return
	var akis := _akisi_al(ad)
	if akis == null:
		return

	var calinacak: AudioStream = akis
	if akis is AudioStreamWAV:
		var kopya := akis.duplicate() as AudioStreamWAV
		if kopya != null:
			kopya.loop_mode = AudioStreamWAV.LOOP_FORWARD
			kopya.loop_begin = 0
			var ornek_sayisi := int(round(kopya.get_length() * float(kopya.mix_rate)))
			if ornek_sayisi > 0:
				kopya.loop_end = ornek_sayisi
			calinacak = kopya

	_ortam_ad = ad
	_ortam_aktif = true
	_ortam_oynatici.stream = calinacak
	_ortam_oynatici.volume_db = ORTAM_TABAN_DB + _genel_db
	_ortam_oynatici.pitch_scale = 1.0
	_ortam_oynatici.play()


func ortam_durdur() -> void:
	_ortam_aktif = false
	_ortam_ad = ""
	if _ortam_oynatici != null and _ortam_oynatici.playing:
		_ortam_oynatici.stop()


func ses_seviyesi_ayarla(db: float) -> void:
	_genel_db = clampf(db, -60.0, 6.0)
	if _ortam_oynatici != null:
		_ortam_oynatici.volume_db = ORTAM_TABAN_DB + _genel_db
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, _genel_db)


func _on_ortam_bitti() -> void:
	if _ortam_aktif and not _headless and _ortam_oynatici != null and _ortam_oynatici.stream != null:
		_ortam_oynatici.play()
