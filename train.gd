extends Node3D
class_name Train
# Паровоз «346» и вагон: готов после электричества; посадка E 15 сек

var ready_flag := false
var marker: Label3D
var smoke: GPUParticles3D

func build() -> void:
	var metal := TextureGen.mat("metal", 0.5)
	var black := StandardMaterial3D.new(); black.albedo_color = Color(0.08, 0.08, 0.09); black.roughness = 0.6
	# котёл
	var boiler := MeshInstance3D.new()
	var cyl := CylinderMesh.new(); cyl.top_radius = 1.0; cyl.bottom_radius = 1.0; cyl.height = 4.5
	boiler.mesh = cyl; boiler.material_override = black
	boiler.rotation.x = PI / 2; boiler.position = Vector3(0, 1.8, 1.4)
	add_child(boiler)
	# передняя часть
	var front := MeshInstance3D.new()
	var fm := CylinderMesh.new(); fm.top_radius = 1.0; fm.bottom_radius = 1.0; fm.height = 0.2
	front.mesh = fm; front.material_override = black
	front.rotation.x = PI / 2; front.position = Vector3(0, 1.8, -0.9)
	add_child(front)
	# табличка 346
	var plate := MeshInstance3D.new()
	var pl := CylinderMesh.new(); pl.top_radius = 0.34; pl.bottom_radius = 0.34; pl.height = 0.05
	plate.mesh = pl; plate.material_override = metal
	plate.rotation.x = PI / 2; plate.position = Vector3(0, 1.8, -1.02)
	add_child(plate)
	# труба
	var chimney := MeshInstance3D.new()
	var ch := CylinderMesh.new(); ch.top_radius = 0.22; ch.bottom_radius = 0.3; ch.height = 1.3
	chimney.mesh = ch; chimney.material_override = black; chimney.position = Vector3(0, 3.1, 2.9)
	add_child(chimney)
	# купол
	for dx in [-0.0, 1.6]:
		var dome := MeshInstance3D.new()
		var dm := CylinderMesh.new(); dm.top_radius = 0.3; dm.bottom_radius = 0.35; dm.height = 0.5
		dome.mesh = dm; dome.material_override = black; dome.position = Vector3(0, 2.8, 1.4 + dx)
		add_child(dome)
	# фара
	var headlamp := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.25; hm.height = 0.5
	headlamp.mesh = hm; headlamp.position = Vector3(0, 2.4, -1.0)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(1, 1, 0.9); gm.emission_enabled = true
	gm.emission = Color(1, 0.95, 0.7); gm.emission_energy_multiplier = 2.0
	headlamp.material_override = gm
	add_child(headlamp)
	# скотопрогон (коровья решётка)
	for i in 5:
		var bar := MeshInstance3D.new()
		var bm2 := BoxMesh.new(); bm2.size = Vector3(0.07, 1.1, 0.07)
		bar.mesh = bm2; bar.material_override = black
		bar.position = Vector3(0, 0.9, -1.5 - i * 0.35)
		bar.rotation.x = -0.5
		add_child(bar)
	# колёса
	for side in [-1.0, 1.0]:
		for i in 3:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new(); wm.top_radius = 0.6; wm.bottom_radius = 0.6; wm.height = 0.12
			wheel.mesh = wm; wheel.material_override = black
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(side * 1.05, 0.6, 0.2 + i * 1.7)
			add_child(wheel)
	# тендер и вагон
	var tender := MeshInstance3D.new()
	var tb := BoxMesh.new(); tb.size = Vector3(2.0, 1.4, 2.4)
	tender.mesh = tb; tender.material_override = black; tender.position = Vector3(0, 1.3, 5.0)
	add_child(tender)
	var wagon := MeshInstance3D.new()
	var wb := BoxMesh.new(); wb.size = Vector3(2.2, 2.2, 6.0)
	wagon.mesh = wb; wagon.material_override = TextureGen.mat("wood")
	wagon.position = Vector3(0, 1.9, 10.0)
	add_child(wagon)
	# дым из трубы
	smoke = GPUParticles3D.new()
	smoke.amount = 20; smoke.lifetime = 2.5
	smoke.emitting = false
	smoke.position = Vector3(0, 3.8, 2.9)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 15.0
	pm.initial_velocity_min = 2.0; pm.initial_velocity_max = 4.0
	pm.scale_min = 1.5; pm.scale_max = 4.0
	smoke.process_material = pm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.7, 0.7, 0.7, 0.5); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.draw_pass_1 = QuadMesh.new()
	smoke.material_override = sm
	add_child(smoke)
	# маркер статуса
	marker = Label3D.new()
	marker.text = "Поезд не готов"
	marker.font_size = 64
	marker.modulate = Color(1, 0.4, 0.4)
	marker.position = Vector3(0, 4.2, 1.5)
	add_child(marker)

func set_ready() -> void:
	ready_flag = true
	marker.text = "ПОЕЗД ГОТОВ!"
	marker.modulate = Color(0.4, 1, 0.4)
	smoke.emitting = true
	AudioGen.sfx("whistle")
