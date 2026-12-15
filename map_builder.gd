extends Node3D
class_name MapBuilder
# Карта 124x124: вокзал, церковь, 3 хижины, 2 пути, 7 зон кайта, лес, кладбище, туман
const HALF := 62.0

func _ready():
	_environment()
	_ground()
	_tracks()
	_station()
	_church()
	_huts()
	_kite_zones()
	_forest()
	_cemetery()
	_lanterns()
	_place_generators()
	_place_hooks()

func _environment():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.02, 0.03, 0.06)
	mat.sky_horizon_color = Color(0.06, 0.08, 0.1)
	mat.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.25
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color(0.1, 0.13, 0.12)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.55, 0.65)
	moon.light_energy = 0.3
	moon.rotation = Vector3(-0.6, 0.5, 0)
	moon.shadow_enabled = true
	add_child(moon)

func _box(size:Vector3, pos:Vector3, mat:Material, parent:=self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos
	return mi

func _coll_box(size:Vector3, pos:Vector3, parent:=self):
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)
	sb.position = pos
	return sb

func _solid(size:Vector3, pos:Vector3, mat:Material, parent:=self) -> MeshInstance3D:
	var mi := _box(size, pos, mat, parent)
	_coll_box(size, pos, parent)
	return mi

func _ground():
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(HALF*2, HALF*2)
	gm.mesh = pm
	gm.material_override = TextureGen.triplanar_mat("grass")
	add_child(gm)
	# гравий вокруг путей
	var gr := MeshInstance3D.new()
	var grm := PlaneMesh.new(); grm.size = Vector2(HALF*2, 14)
	gr.mesh = grm
	gr.material_override = TextureGen.triplanar_mat("gravel")
	gr.position = Vector3(0, 0.02, 0)
	add_child(gr)

func _tracks():
	for dz in [-3.5, 3.5]:
		for i in 40:
			var tie := _box(Vector3(0.6, 0.12, 2.4), Vector3(-60 + i*3.0, 0.08, dz), TextureGen.mat("wood", 0.95))
		for rx in [-1.0, 1.0]:
			var rail := _box(Vector3(122, 0.15, 0.12), Vector3(0, 0.2, dz + rx), TextureGen.mat("metal", 0.4, 0.8))
	# поезда на путях
	var t1 := Train.new(); t1.position = Vector3(-15, 0, -3.5); add_child(t1)
	var t2 := Train.new(); t2.position = Vector3(30, 0, 3.5); t2.rotation.y = PI; add_child(t2)

func _station():
	# вокзал по референсу: длинное здание с тёплыми окнами, навес на столбах
	var z := -28.0
	_solid(Vector3(26, 4.2, 7), Vector3(0, 2.1, z), TextureGen.mat("plaster"))
	var roof := _box(Vector3(28, 0.3, 8.5), Vector3(0, 4.4, z), TextureGen.mat("tile"))
	_coll_box(Vector3(28, 0.3, 8.5), Vector3(0, 4.4, z))
	# тёплые оранжевые окна
	for i in 6:
		var win := _box(Vector3(1.4, 1.6, 0.1), Vector3(-10 + i*4, 2.4, z + 3.55), _warm_glass())
	# навес на столбах перед перроном
	for i in 5:
		var col := _solid(Vector3(0.25, 3.4, 0.25), Vector3(-12 + i*6, 1.7, z + 7), TextureGen.mat("wood", 0.95))
	var canopy := _box(Vector3(28, 0.25, 6), Vector3(0, 3.5, z + 9.5), TextureGen.mat("tile"))
	_coll_box(Vector3(28, 0.25, 6), Vector3(0, 3.5, z + 9.5))
	# интерьер: стойка, скамьи, лампа
	_solid(Vector3(6, 1.0, 0.8), Vector3(0, 0.5, z - 1.5), TextureGen.mat("wood", 0.9))
	_solid(Vector3(3, 0.45, 0.6), Vector3(-6, 0.25, z - 1.0), TextureGen.mat("wood", 0.9))
	_solid(Vector3(3, 0.45, 0.6), Vector3(6, 0.25, z - 1.0), TextureGen.mat("wood", 0.9))
	var lamp := _box(Vector3(0.3, 0.5, 0.3), Vector3(0, 3.6, z - 2), _glow(Color(1, 0.7, 0.4)))
	var l1 := OmniLight3D.new(); l1.light_color = Color(1, 0.7, 0.4); l1.omni_range = 8; l1.light_energy = 1.4
	l1.position = Vector3(0, 3.4, z - 2); add_child(l1)
	# дверь в стене (проход)
	_solid(Vector3(0.2, 2.4, 1.4), Vector3(0, 1.2, z - 3.45), TextureGen.mat("wood", 0.9))

func _warm_glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.55, 0.2)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.15)
	m.emission_energy_multiplier = 1.6
	return m

func _glow(col:Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	return m

func _church():
	# церковь: стены, крыша, алтарь, скамьи, свечи, колокольня
	var pos := Vector3(35, 0, 30)
	_solid(Vector3(12, 5, 8), pos + Vector3(0, 2.5, 0), TextureGen.mat("plaster"))
	var roof := _box(Vector3(13, 0.4, 9), pos + Vector3(0, 5.2, 0), TextureGen.mat("tile"))
	_coll_box(Vector3(13, 0.4, 9), pos + Vector3(0, 5.2, 0))
	# колокольня
	_solid(Vector3(3, 8, 3), pos + Vector3(-6, 4, -3.5), TextureGen.mat("stone"))
	_solid(Vector3(3.5, 0.3, 3.5), pos + Vector3(-6, 8.1, -3.5), TextureGen.mat("tile"))
	# дверь
	_solid(Vector3(0.2, 2.2, 1.4), pos + Vector3(-6.05, 1.1, 0.5), TextureGen.mat("wood", 0.95))
	# интерьер: алтарь, скамьи, свечи
	_solid(Vector3(2, 1.2, 0.8), pos + Vector3(4.5, 0.6, 0), TextureGen.mat("wood", 0.9))
	for i in 3:
		for sz in [-2.0, -0.5]:
			var bench := _solid(Vector3(0.5, 0.5, 2.2), pos + Vector3(-2 + i*2.2, 0.25, sz), TextureGen.mat("wood", 0.9))
	for i in 4:
		var candle := _box(Vector3(0.08, 0.3, 0.08), pos + Vector3(-3 + i*2, 0.65, 2.8), _glow(Color(1, 0.75, 0.3)))
	var cl := OmniLight3D.new(); cl.light_color = Color(1, 0.7, 0.35); cl.omni_range = 6; cl.light_energy = 0.8
	cl.position = pos + Vector3(0, 2, 0); add_child(cl)
	# окна витражные
	for i in 2:
		var vw := _box(Vector3(0.1, 1.8, 1.2), pos + Vector3(6.05, 2.6, -2 + i*4), _glow(Color(0.4, 0.5, 0.9)))

func _hut(idx:int, pos:Vector3, rot:float):
	# хижина: стены, крыша, кровать, стол, камин, полка
	var node := Node3D.new()
	add_child(node)
	node.position = pos
	node.rotation.y = rot
	_solid(Vector3(8, 3, 6), Vector3(0, 1.5, 0), TextureGen.mat("wood", 0.95), node)
	var roof := _box(Vector3(9, 0.3, 7), Vector3(0, 3.2, 0), TextureGen.mat("tile"), node)
	_coll_box(Vector3(9, 0.3, 7), Vector3(0, 3.2, 0), node)
	# дверь
	_solid(Vector3(0.2, 2.0, 1.1), Vector3(-4.05, 1.0, 0), TextureGen.mat("wood", 0.95), node)
	# кровать
	_solid(Vector3(2.2, 0.5, 1.2), Vector3(2.5, 0.25, -1.8), TextureGen.mat("wood", 0.9), node)
	_box(Vector3(2.0, 0.2, 1.0), Vector3(2.5, 0.55, -1.8), TextureGen.mat("cloth", 1.0), node)
	# стол на ножках
	_solid(Vector3(1.8, 0.08, 1.0), Vector3(-1.5, 0.85, -1.8), TextureGen.mat("wood", 0.9), node)
	for lx in [-0.8, 0.8]:
		for lz in [-0.4, 0.4]:
			_solid(Vector3(0.08, 0.85, 0.08), Vector3(-1.5+lx, 0.42, -1.8+lz), TextureGen.mat("wood", 0.9), node)
	# камин с огнём
	_solid(Vector3(1.4, 1.6, 0.4), Vector3(0, 0.8, 2.8), TextureGen.mat("stone"), node)
	var fire := _box(Vector3(0.8, 0.5, 0.2), Vector3(0, 0.5, 2.65), _glow(Color(1, 0.45, 0.1)), node)
	var fl := OmniLight3D.new(); fl.light_color = Color(1, 0.5, 0.15); fl.omni_range = 5; fl.light_energy = 1.2
	node.add_child(fl); fl.position = Vector3(0, 0.8, 2.4)
	# полка
	_solid(Vector3(1.6, 0.08, 0.4), Vector3(-3.4, 1.8, -2.6), TextureGen.mat("wood", 0.9), node)
	_box(Vector3(0.3, 0.4, 0.2), Vector3(-3.7, 2.05, -2.6), TextureGen.mat("paper"), node)
	_box(Vector3(0.3, 0.3, 0.2), Vector3(-3.2, 2.0, -2.6), TextureGen.mat("paper"), node)

func _kite_zones():
	# 7 зон кайта: паллеты и окна вокруг препятствий
	var centers := [
		Vector3(-30, 0, 15), Vector3(-25, 0, -12), Vector3(0, 0, 20),
		Vector3(20, 0, 15), Vector3(-15, 0, 40), Vector3(30, 0, -15), Vector3(10, 0, -25)]
	for c in centers:
		# пара ящиков-стен как препятствие
		_solid(Vector3(2.5, 2.2, 1.2), c + Vector3(0, 1.1, 0), TextureGen.mat("wood", 0.95))
		# паллета сбоку
		var p := Pallet.new()
		p.position = c + Vector3(-2.2, 0, 1.0)
		add_child(p)
		# окно с другой стороны
		var w := WindowFrame.new()
		w.position = c + Vector3(2.2, 0, -1.0)
		w.rotation.y = PI/2
		add_child(w)
		# стена с проёмом-окном
		_solid(Vector3(0.4, 2.6, 6), c + Vector3(4.5, 1.3, 0), TextureGen.mat("plaster"))

func _forest():
	rng_seed()
	for i in 55:
		var x := randf_range(-HALF+6, HALF-6)
		var z := randf_range(-HALF+6, HALF-6)
		if abs(x) < 20 and z < -20: continue # вокзал
		if x > 28 and z > 24: continue # церковь
		var birch := randf() < 0.25
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = randf_range(0.12, 0.25)
		tm.bottom_radius = randf_range(0.25, 0.4)
		tm.height = randf_range(4.5, 7.5)
		trunk.mesh = tm
		trunk.material_override = TextureGen.mat("birch" if birch else "bark", 0.95)
		trunk.position = Vector3(x, tm.height/2, z)
		add_child(trunk)
		_coll_box(Vector3(0.5, tm.height, 0.5), Vector3(x, tm.height/2, z))
		# крона
		for k in 3:
			var crown := MeshInstance3D.new()
			var cm := SphereMesh.new(); cm.radius = randf_range(1.0, 1.8); cm.height = 2.4
			crown.mesh = cm
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.12, 0.16, 0.1).darkened(randf()*0.3)
			crown.material_override = cmat
			crown.position = Vector3(x + randf_range(-1,1), tm.height + randf_range(-0.5,1), z + randf_range(-1,1))
			add_child(crown)

func rng_seed():
	seed(12345)

func _cemetery():
	# кладбище с оградой и надгробиями
	var cx := -40.0; var cz := 40.0
	for i in 10:
		var f := _solid(Vector3(0.15, 1.4, 14), Vector3(cx - 7, 0.7, cz - 7 + i*1.4), TextureGen.mat("metal", 0.8, 0.3))
	for i in 8:
		var t := _solid(Vector3(0.9, 1.2, 0.15), Vector3(cx - 6 + (i%4)*4, 0.6, cz - 5 + (i/4)*4), TextureGen.mat("stone"))
		t.rotation.y = randf_range(-0.3, 0.3)
	for i in 10:
		var f2 := _solid(Vector3(14, 1.4, 0.15), Vector3(cx - 7 + i*1.4, 0.7, cz - 7), TextureGen.mat("metal", 0.8, 0.3))

func _lanterns():
	for i in 8:
		var pos := Vector3(randf_range(-45,45), 0, randf_range(-45,45))
		var post := _solid(Vector3(0.12, 2.8, 0.12), pos + Vector3(0, 1.4, 0), TextureGen.mat("metal", 0.8, 0.4))
		var lamp := _box(Vector3(0.3, 0.4, 0.3), pos + Vector3(0, 2.8, 0), _glow(Color(1, 0.65, 0.3)))
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.65, 0.3)
		l.omni_range = 9
		l.light_energy = 1.0
		l.position = pos + Vector3(0, 2.8, 0)
		add_child(l)
		# мерцание
		var tw := create_tween().set_loops()
		tw.tween_property(l, "light_energy", 0.5, randf_range(0.4, 1.0))
		tw.tween_property(l, "light_energy", 1.2, randf_range(0.4, 1.0))

func _place_generators():
	# 7 генераторов строго у построек
	var spots := [
		Vector3(-14, 0, -20), Vector3(13, 0, -20),        # 2 у вокзала
		Vector3(28, 0, 24),                                # 1 у церкви
		Vector3(-35, 0, 5), Vector3(40, 0, 5), Vector3(0, 0, 45), # 3 у хижин
		Vector3(-25, 0, 20)]                               # 1 у зоны кайта
	for pos in spots:
		var g := Generator.new()
		g.position = pos
		add_child(g)

func _place_hooks():
	# 12 крюков: 2 у станции, 2 у кладбища, 6 у хижин, 2 в зонах кайта
	var spots := [
		Vector3(-18, 0, -16), Vector3(15, 0, -16),
		Vector3(-36, 0, 34), Vector3(-33, 0, 44),
		Vector3(-35, 0, 9), Vector3(-33, 0, 2), Vector3(40, 0, 9), Vector3(38, 0, 2),
		Vector3(0, 0, 49), Vector3(3, 0, 42),
		Vector3(-27, 0, 18), Vector3(12, 0, -22)]
	for pos in spots:
		var h := Hook.new()
		h.position = pos
		add_child(h)
