extends Node
# Процедурные текстуры без "квадратности": шум с интерполяцией, швы, трещины

var _cache := {}

func _noise_tex(w: int, h: int, scale: float, seed_v: int, col_a: Color, col_b: Color, contrast: float = 1.0) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = scale
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var v: float = clamp(n.get_noise_2d(x * 3.0, y * 3.0) * contrast + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, col_a.lerp(col_b, v))
	return ImageTexture.create_from_image(img)

func _planks(w: int, h: int, base: Color, dark: Color) -> ImageTexture:
	var n := FastNoiseLite.new(); n.seed = 7; n.frequency = 0.08
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rows := 5
	for y in h:
		for x in w:
			var v: float = clamp(n.get_noise_2d(x * 2.0, y * 2.0) * 0.5 + 0.5, 0.0, 1.0)
			var c := base.lerp(dark, v * 0.5)
			# волокно дерева
			c = c.darkened(0.06 * sin(float(x) * 0.6))
			# швы между досками
			if y % (h / rows) < 2 or x % (w / rows) == 0:
				c = c.darkened(0.45)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func get_tex(kind: String) -> Texture2D:
	if _cache.has(kind):
		return _cache[kind]
	var t: Texture2D
	match kind:
		"wood":
			t = _planks(128, 128, Color(0.36, 0.26, 0.16), Color(0.22, 0.15, 0.09))
		"bark":
			t = _noise_tex(128, 128, 0.25, 3, Color(0.20, 0.15, 0.10), Color(0.10, 0.07, 0.05), 1.4)
		"birch":
			t = _noise_tex(128, 128, 0.30, 11, Color(0.85, 0.84, 0.80), Color(0.55, 0.53, 0.48), 0.7)
		"stone":
			t = _noise_tex(128, 128, 0.18, 5, Color(0.42, 0.41, 0.38), Color(0.25, 0.24, 0.22), 1.2)
		"plaster":
			t = _noise_tex(128, 128, 0.22, 9, Color(0.50, 0.47, 0.40), Color(0.32, 0.29, 0.24), 1.0)
		"tile":
			t = _noise_tex(128, 128, 0.35, 13, Color(0.24, 0.22, 0.20), Color(0.14, 0.12, 0.11), 1.1)
		"rust":
			t = _noise_tex(128, 128, 0.28, 17, Color(0.42, 0.24, 0.14), Color(0.18, 0.11, 0.07), 1.3)
		"metal":
			t = _noise_tex(128, 128, 0.45, 21, Color(0.35, 0.35, 0.37), Color(0.18, 0.18, 0.20), 0.8)
		"cloth":
			t = _noise_tex(128, 128, 0.5, 25, Color(0.13, 0.17, 0.13), Color(0.07, 0.09, 0.07), 0.9)
		"gravel":
			t = _noise_tex(128, 128, 0.55, 29, Color(0.30, 0.28, 0.26), Color(0.16, 0.15, 0.14), 1.6)
		"paper":
			t = _noise_tex(128, 128, 0.4, 31, Color(0.72, 0.68, 0.58), Color(0.60, 0.56, 0.46), 0.5)
		_:
			t = _noise_tex(128, 128, 0.3, 1, Color.GRAY, Color.DIM_GRAY)
	_cache[kind] = t
	return t

func mat(kind: String, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = get_tex(kind)
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func triplanar(kind: String) -> StandardMaterial3D:
	var m := mat(kind)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.06, 0.06, 0.06)
	return m
