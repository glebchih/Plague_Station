extends Node3D
# Карта 124x124: вокзал с интерьером, 2 пути, 2 поезда, церковь, 3 хижины,
# 7 зон кайта, 7 генераторов у построек, 12 крюков, мёртвый лес, кладбище, туман

var match_node: Node3D
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 42
	_terrain()
	_night_fog()
	_station()
	_tracks()
	_church()
	_cabins()
	_kite_zones()
	_forest()
	_graveyard()
	_lanterns()

func _terrain() -> void:
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(124, 0.4, 124)
	cs.shape = bs; cs.position.y = -0.2
	ground.add_child(cs)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(124, 124)
	floor_mi.mesh = pm
	floor_mi.material_override = TextureGen.triplanar("gravel")
	ground.add_child(floor_mi)
	add_child(ground)

func _night_fog() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.04, 0.05, 0.09)
	sm.sky_horizon_color = Color(0.10, 0.12, 0.14)
	sm.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_color = Color(0.2, 0.25, 0.3)
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.25, 0.3, 0.32)
	env.fog_density = 0.022
	env.fog_sky_affect = 0.6
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.75)
	moon.light_energy = 0.35
	moon.rotation = Vector3(-0.7, 0.9, 0)
	moon.shadow_enabled = true
	add_child(moon)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

func _box(pos: Vector3, sz: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi

func _static_box(pos: Vector3, sz: Vector3, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	_box(Vector3.ZERO, sz, mat, sb)
	add_child(sb)
	return sb

func _station() -> void:
	# Вокзал в стиле жуткого снимка: длинное здание, платформа
	var wood := TextureGen.mat("wood")
	var plaster := TextureGen.mat("plaster")
	var tile := TextureGen.mat("tile")
	_static_box(Vector3(-6, 2.0, -18), Vector3(18, 4.0, 10), plaster)
	_static_box(Vector3(-6, 5.1, -18), Vector3(19, 0.4, 11), tile)
	# окна оранжевые светятся
	for i in 5:
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new(); wm.size = Vector3(1.4, 1.6, 0.1)
		win.mesh = wm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.4, 0.1); m.emission_enabled = true
		m.emission = Color(0.9, 0.4, 0.1); m.emission_energy_multiplier = 1.2
		win.material_override = m
		win.position = Vector3(-13 + i * 3.5, 2.2, -12.9)
		add_child(win)
	# платформа
	_static_box(Vector3(-6, 0.3, -11), Vector3(20, 0.6, 4), TextureGen.mat("stone"))
	# интерьер вокзала: стойка, скамьи, лампа
	_static_box(Vector3(-6, 0.6, -21), Vector3(8, 1.2, 1.2), wood)
	for i in 3:
		_static_box(Vector3(-2 + i * 4, 0.25, -15), Vector3(2.4, 0.5, 0.7), wood)
		_static_box(Vector3(-2 + i * 4, 0.7, -15.4), Vector3(2.4, 0.4, 0.1), wood)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.35); lamp.omni_range = 9.0
	lamp.light_energy = 1.6
	lamp.position = Vector3(-6, 3.4, -18)
	add_child(lamp)

func _tracks() -> void:
	# два пути
	for ty in [-6.0, 6.0]:
		for x in range(-55, 56, 4):
			_static_box(Vector3(x, 0.05, ty), Vector3(2.6, 0.1, 0.4), TextureGen.mat("wood"))
		for i in 2:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new(); rm.size = Vector3(110, 0.1, 0.12)
			rail.mesh = rm
			var m := StandardMaterial3D.new(); m.albedo_color = Color(0.4, 0.4, 0.45); m.metallic = 0.9; m.roughness = 0.3
			rail.material_override = m
			rail.position = Vector3(0, 0.12, ty + (0.4 if i == 0 else -0.4))
			add_child(rail)
	# поезда
	for i in 2:
		var t := Train.new()
		t.build()
		t.position = Vector3(-4 if i == 0 else 6, 0, -6 if i == 0 else 6)
		t.rotation.y = PI if i == 0 else 0
		add_child(t)
		match_node.trains.append(t)

func _church() -> void:
	var stone := TextureGen.mat("stone")
	var wood := TextureGen.mat("wood")
	_static_box(Vector3(36, 2.6, -22), Vector3(12, 5.2, 16), stone)
	# двускатная крыша
	_static_box(Vector3(36, 5.9, -22), Vector3(13, 0.4, 17), TextureGen.mat("tile"))
	# колокольня
	_static_box(Vector3(36, 7.0, -29), Vector3(3.4, 4.0, 3.4), stone)
	# вход (дверь)
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new(); dm.size = Vector3(1.8, 2.6, 0.15)
	door.mesh = dm; door.material_override = wood
	door.position = Vector3(36, 1.3, -13.9)
	add_child(door)
	# интерьер: алтарь, скамьи, свечи
	_static_box(Vector3(36, 0.9, -27), Vector3(4, 1.8, 1.2), wood)
	for i in 3:
		for row in 2:
			_static_box(Vector3(33 + i * 3, 0.45, -25 + row * 3), Vector3(2.4, 0.9, 0.5), wood)
	for i in 4:
		var candle := OmniLight3D.new()
		candle.light_color = Color(1.0, 0.6, 0.25); candle.omni_range = 4.0
		candle.light_energy = 0.9 + rng.randf() * 0.4
		candle.position = Vector3(34 + i * 1.4, 1.6, -26.5)
		add_child(candle)

func _cabins() -> void:
	var positions := [Vector3(-40, 0, 28), Vector3(20, 0, 40), Vector3(-45, 0, -30)]
	var wood := TextureGen.mat("wood")
	for pos in positions:
		_static_box(pos + Vector3(0, 1.5, 0), Vector3(8, 3.0, 7), wood)
		_static_box(pos + Vector3(0, 3.2, 0), Vector3(9, 0.3, 8), TextureGen.mat("bark"))
		# вход-дверь
		var door := MeshInstance3D.new()
		var dm := BoxMesh.new(); dm.size = Vector3(1.2, 2.2, 0.15)
		door.mesh = dm; door.material_override = wood
		door.position = pos + Vector3(0, 1.1, 3.5)
		add_child(door)
		# интерьер: кровать, стол, камин с огнём, полка
		_static_box(pos + Vector3(-2.5, 0.35, -2), Vector3(1.6, 0.7, 2.4), wood)
		_static_box(pos + Vector3(2.5, 0.55, -2), Vector3(1.6, 1.1, 1.2), wood)
		_static_box(pos + Vector3(0, 0.9, -3.2), Vector3(1.6, 1.8, 0.6), TextureGen.mat("stone"))
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.45, 0.1); fire.omni_range = 5.0
		fire.light_energy = 1.3 + rng.randf() * 0.3
		fire.position = pos + Vector3(0, 1.0, -2.8)
		add_child(fire)
		_static_box(pos + Vector3(-3.4, 1.6, 0), Vector3(0.2, 1.2, 2.5), wood)

func _kite_zones() -> void:
	# 7 зон кайта: кольцо стен с 2 паллетами и окном
	var centers := [
		Vector3(0, 0, 22), Vector3(-30, 0, 5), Vector3(30, 0, 5),
		Vector3(-25, 0, 45), Vector3(25, 0, 45), Vector3(0, 0, -40), Vector3(-42, 0, -12),
	]
	var wood := TextureGen.mat("wood")
	for c in centers:
		for i in 8:
			var ang := TAU * i / 8.0
			var wall := _static_box(c + Vector3(cos(ang) * 6, 1.25, sin(ang) * 6), Vector3(3.6, 2.5, 0.3), wood)
			wall.rotation.y = ang
		for i in 2:
			var p := Pallet.new()
			p.build()
			p.position = c + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
			add_child(p)
			match_node.pallets.append(p)
		var w := WindowFrame.new()
		w.build()
		w.position = c + Vector3(0, 0, 6)
		add_child(w)
		match_node.windows.append(w)

func _forest() -> void:
	# 55 мёртвых деревьев, включая берёзы
	for i in 55:
		var pos := Vector3(rng.randf_range(-58, 58), 0, rng.randf_range(-58, 58))
		if pos.distance_to(Vector3(-6, 0, -18)) < 16 or pos.distance_to(Vector3(36, 0, -22)) < 12:
			continue
		if abs(pos.x) > 55 or abs(pos.z) > 55:
			continue
		var birch := rng.randf() < 0.3
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.16; tm.bottom_radius = 0.3; tm.height = rng.randf_range(4.5, 8.0)
		trunk.mesh = tm
		trunk.material_override = TextureGen.mat("birch" if birch else "bark")
		trunk.position = pos + Vector3(0, tm.height / 2, 0)
		add_child(trunk)
		# ветки
		for b in rng.randi_range(2, 4):
			var br := MeshInstance3D.new()
			var bm := CylinderMesh.new(); bm.top_radius = 0.02; bm.bottom_radius = 0.06; bm.height = rng.randf_range(1.0, 2.0)
			br.mesh = bm; br.material_override = TextureGen.mat("bark")
			var ang := rng.randf() * TAU
			br.position = pos + Vector3(cos(ang) * 0.6, tm.height * rng.randf_range(0.5, 0.9), sin(ang) * 0.6)
			br.rotation = Vector3(0.8, ang, 0.5)
			add_child(br)

func _graveyard() -> void:
	var stone := TextureGen.mat("stone")
	# ограда
	for x in range(-52, -38, 2):
		_static_box(Vector3(x, 0.9, 52), Vector3(0.15, 1.8, 0.15), stone)
	# надгробия
	for i in 14:
		var gx := rng.randf_range(-50, -40)
		var gz := rng.randf_range(42, 55)
		_static_box(Vector3(gx, 0.6, gz), Vector3(0.8, 1.2, 0.18), stone)
	# кресты
	for i in 4:
		_static_box(Vector3(rng.randf_range(-50, -40), 1.2, rng.randf_range(44, 54)), Vector3(0.15, 2.2, 0.15), TextureGen.mat("wood"))
		_static_box(Vector3(rng.randf_range(-50, -40), 1.7, rng.randf_range(44, 54)), Vector3(0.9, 0.15, 0.15), TextureGen.mat("wood"))

func _lanterns() -> void:
	var positions := []
	for i in 8:
		positions.append(Vector3(rng.randf_range(-50, 50), 3.0, rng.randf_range(-50, 50)))
	for pos in positions:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.3)
		l.omni_range = 8.0
		l.light_energy = 1.1
		l.position = pos
		add_child(l)
		var tw := create_tween().set_loops()
		tw.tween_property(l, "light_energy", 0.5, rng.randf_range(0.8, 2.0))
		tw.tween_property(l, "light_energy", 1.2, rng.randf_range(0.8, 2.0))
		_static_box(Vector3(pos.x, 1.5, pos.z), Vector3(0.15, 3.0, 0.15), TextureGen.mat("wood"))
