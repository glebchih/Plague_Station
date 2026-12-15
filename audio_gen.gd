extends Node
# Синтез звуков через AudioStreamWAV
var cache := {}
const RATE := 22050

func _tone(freq:float, dur:float, vol:float=0.5, decay:float=6.0, noise:=0.0) -> AudioStreamWAV:
	var n := int(dur*RATE)
	var data := PackedByteArray()
	data.resize(n*2)
	for i in n:
		var t := float(i)/RATE
		var v := sin(TAU*freq*t) * exp(-decay*t) * vol
		if noise > 0: v += randf_range(-1,1)*noise*exp(-decay*t*2)*vol
		var s := int(clamp(v,-1,1)*32767)
		data.encode_s16(i*2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _dur(freq:float, dur:float, vol:float=0.5) -> AudioStreamWAV:
	var n := int(dur*RATE)
	var data := PackedByteArray()
	data.resize(n*2)
	for i in n:
		var t := float(i)/RATE
		var v := sin(TAU*freq*t)*vol
		var s := int(clamp(v,-1,1)*32767)
		data.encode_s16(i*2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func get_sound(key:String) -> AudioStream:
	if cache.has(key): return cache[key]
	var s: AudioStream
	match key:
		"hit": s = _tone(120, 0.4, 0.8, 12, 0.3)
		"scream": s = _tone(600, 0.8, 0.5, 4, 0.1)
		"sparks": s = _tone(2200, 0.3, 0.3, 14, 0.5)
		"siren": s = _dur(440, 2.0, 0.4)
		"whistle": s = _tone(180, 1.2, 0.6, 3)
		"mor": s = _tone(60, 2.0, 0.9, 2, 0.2)
		"heartbeat": s = _tone(70, 0.25, 0.7, 8)
		"ding": s = _tone(880, 0.3, 0.5, 10)
		"bad": s = _tone(200, 0.5, 0.6, 8)
		"hook": s = _tone(300, 0.6, 0.7, 10, 0.2)
		"pallet": s = _tone(90, 0.5, 0.8, 10, 0.4)
		"gen_done": s = _tone(523, 1.0, 0.5, 4)
		"stun": s = _tone(1400, 0.4, 0.5, 12, 0.3)
		"zap": s = _tone(900, 0.4, 0.6, 12, 0.4)
		"teleport": s = _tone(200, 0.5, 0.5, 6, 0.2)
		_: s = _tone(440, 0.3)
	cache[key] = s
	return s

func play(key:String, parent:Node, vol_db:=0.0):
	var p := AudioStreamPlayer.new()
	p.stream = get_sound(key)
	p.volume_db = vol_db
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func play3d(key:String, pos:Vector3, parent:Node, vol_db:=0.0):
	var p := AudioStreamPlayer3D.new()
	p.stream = get_sound(key)
	p.volume_db = vol_db
	p.max_distance = 80
	parent.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)
