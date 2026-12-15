extends Node
# Процедурные "неквадратные" текстуры: шум, волокна, трещины
var cache := {}
var rng := RandomNumberGenerator.new()

func _img(size:int, col:Color, noise:float, streaks:int=0, crack:float=0.0) -> Image:
	rng.seed = hash(col.to_html())
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var n := rng.randf_range(-noise, noise)
			var c := Color(col.r+n, col.g+n, col.b+n, col.a)
			# вертикальные волокна/швы
			if streaks > 0:
				for s in streaks:
					var sx := int(float(s+0.5)/streaks*size) + int(sin(float(y)/size*6.28+s)*3)
					if abs(x - sx % size) < 2: c = c.darkened(0.25)
			# трещины
			if crack > 0 and rng.randf() < crack*0.003:
				c = c.darkened(0.5)
			img.set_pixel(x, y, c)
	return img

func tex(key:String) -> Texture2D:
	if cache.has(key): return cache[key]
	var t: Texture2D
	match key:
		"wood": t = ImageTexture.create_from_image(_img(128, Color(0.45,0.3,0.18), 0.04, 6))
		"bark": t = ImageTexture.create_from_image(_img(128, Color(0.3,0.22,0.15), 0.08, 9))
		"birch": t = ImageTexture.create_from_image(_img(128, Color(0.85,0.83,0.78), 0.03, 3, 0.05))
		"stone": t = ImageTexture.create_from_image(_img(128, Color(0.42,0.42,0.45), 0.07, 0, 0.15))
		"gravel": t = ImageTexture.create_from_image(_img(128, Color(0.25,0.24,0.22), 0.12))
		"grass": t = ImageTexture.create_from_image(_img(128, Color(0.16,0.2,0.1), 0.08))
		"rust": t = ImageTexture.create_from_image(_img(128, Color(0.35,0.18,0.1), 0.09, 2))
		"metal": t = ImageTexture.create_from_image(_img(128, Color(0.2,0.21,0.23), 0.04, 2))
		"cloth": t = ImageTexture.create_from_image(_img(128, Color(0.2,0.18,0.15), 0.05, 8))
		"tile": t = ImageTexture.create_from_image(_img(128, Color(0.3,0.28,0.25), 0.06, 4))
		"plaster": t = ImageTexture.create_from_image(_img(128, Color(0.5,0.48,0.42), 0.06, 0, 0.2))
		"paper": t = ImageTexture.create_from_image(_img(128, Color(0.75,0.72,0.6), 0.04, 1))
		_: t = ImageTexture.create_from_image(_img(128, Color(0.5,0.5,0.5), 0.05))
	cache[key] = t
	return t

func mat(key:String, rough:=0.9, metal:=0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.roughness = rough
	m.metallic = metal
	if key == "stone" or key == "plaster":
		m.uv1_triplanar = true
	return m

func triplanar_mat(key:String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(key)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.5,0.5,0.5)
	m.roughness = 1.0
	return m
