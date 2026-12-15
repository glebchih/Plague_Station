extends Node
# Синтез звуков в WAV (44100 Гц, 16 бит, моно)

var _cache := {}
const SR := 44100

func _env(i: int, n: int, a: float) -> float:
	var t := float(i) / n
	return min(t / (a * n + 0.001), 1.0) * pow(1.0 - t, 1.5)

func _tone(f: float, dur: float, vol: float, wave: String = "sin", noise: float = 0.0) -> PackedByteArray:
	var n := int(dur * SR)
	var buf := PackedByteArray(); buf.resize(n * 2)
	var ph := 0.0
	for i in n:
		ph += f / SR
		var s: float
		match wave:
			"saw": s = fmod(ph, 1.0) * 2.0 - 1.0
			"square": s = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			_: s = sin(ph * TAU)
		s += (randf() * 2.0 - 1.0) * noise
		buf.encode_s16(i * 2, int(clamp(s * _env(i, n, 0.08), -1, 1) * 32000 * vol))
	return buf

func _play(buf: PackedByteArray, vol_db: float = 0.0) -> void:
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = SR
	st.data = buf
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = vol_db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func sfx(kind: String) -> void:
	if _cache.has(kind) and randf() < 0.3:
		pass
	match kind:
		"hit": _play(_tone(90, 0.25, 0.9, "square", 0.4))
		"crunch": _play(_tone(70, 0.3, 0.8, "saw", 0.7))
		"scream": _play(_tone(700, 0.7, 0.7, "saw", 0.2))
		"sparks": _play(_tone(2400, 0.12, 0.35, "square", 0.9))
		"siren":
			var n := int(2.0 * SR); var buf := PackedByteArray(); buf.resize(n * 2)
			for i in n:
				var f := 500.0 + 350.0 * sin(float(i) / SR * PI * 2.0 / 2.0)
				buf.encode_s16(i * 2, int(sin(fmod(f / SR, 1.0) * TAU) * _env(i, n, 0.2) * 26000))
			_play(buf, -2.0)
		"whistle": _play(_tone(420, 1.4, 0.8, "square", 0.1))
		"mor":
			var n := int(1.2 * SR); var buf := PackedByteArray(); buf.resize(n * 2)
			for i in n:
				var s := sin(float(i) / SR * 110.0 * TAU) + 0.5 * sin(float(i) / SR * 55.0 * TAU)
				buf.encode_s16(i * 2, int(s * _env(i, n, 0.05) * 28000))
			_play(buf, 2.0)
		"heartbeat": _play(_tone(55, 0.5, 1.0, "sin", 0.05))
		"stun": _play(_tone(1600, 0.6, 0.5, "saw", 0.5))
		"check": _play(_tone(880, 0.08, 0.4))
		"check_good": _play(_tone(1320, 0.12, 0.5))
		"check_bad": _play(_tone(200, 0.4, 0.7, "square", 0.3))
		"hook": _play(_tone(120, 0.4, 0.9, "saw", 0.3))
		"step": _play(_tone(100, 0.07, 0.25, "square", 0.5))
		"power": _play(_tone(220, 1.0, 0.9, "saw", 0.2))
		"jump": _play(_tone(300, 0.2, 0.4, "sin", 0.1))
