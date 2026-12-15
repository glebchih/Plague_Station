extends Node3D
class_name Generator
# Генератор: двигатель + мачта с тремя прожекторами, искры при починке
var progress := 0.0
var max_progress := 1.0
var done := false
var sparks: CPUParticles3D
var lights: Array = []
var repairers := 0

func _ready():
	add_to_group("generators")
	# бетонное основание
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.6, 0.5, 1.2)
	base.mesh = bm
	base.material_override = TextureGen.mat("stone", 0.95)
	base.position.y = 0.25
	add_child(base)
	# двигатель
	var eng := MeshInstance3D.new()
	var em := BoxMesh.new(); em.size = Vector3(1.1, 0.9, 0.8)
	eng.mesh = em
	eng.material_override = TextureGen.mat("metal", 0.6, 0.4)
	eng.position.y = 0.95
	add_child(eng)
	# мачта с тремя прожекторами (как на референсе станции)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new(); mm.top_radius = 0.06; mm.bottom_radius = 0.09; mm.height = 3.0
	mast.mesh = mm
	mast.material_override = TextureGen.mat("metal", 0.7, 0.5)
	mast.position.y = 2.4
	add_child(mast)
	var angles := [-0.5, 0.0, 0.5]
	for a in angles:
		var spot := SpotLight3D.new()
		spot.spot_range = 10
		spot.light_color = Color(1.0, 0.85, 0.6)
		spot.light_energy = 0.0
		spot.rotation.x = -PI/3
		spot.position = Vector3(0, 3.8, 0)
		spot.rotation.z = a
		add_child(spot)
		lights.append(spot)
		var lamp := MeshInstance3D.new()
		var lm2 := SphereMesh.new(); lm2.radius = 0.08; lm2.height = 0.16
		lamp.mesh = lm2
		lamp.material_override = TextureGen.mat("rust", 0.8)
		lamp.position = Vector3(sin(a)*0.15, 3.75, 0)
		add_child(lamp)
	# искры
	sparks = CPUParticles3D.new()
	sparks.emitting = false
	sparks.amount = 24
	sparks.lifetime = 0.5
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 40
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 3.0
	sparks.color = Color(1.0, 0.7, 0.2)
	sparks.position.y = 1.2
	add_child(sparks)

func repair(amount:float):
	if done: return
	progress = clampf(progress + amount, 0, max_progress)
	sparks.emitting = true
	if randf() < 0.2:
		AudioGen.play3d("sparks", global_position, get_tree().current_scene, -6)
	if progress >= max_progress:
		finish()

func fail():
	sparks.emitting = true
	var t := get_tree().create_timer(1.0)
	t.timeout.connect(func(): sparks.emitting = false)

func is_active() -> bool:
	return not done

func finish():
	done = true
	sparks.emitting = false
	for l in lights:
		l.light_energy = 2.5
	AudioGen.play3d("gen_done", global_position, get_tree().current_scene)
	var m = get_tree().get_first_node_in_group("match")
	if m: m.on_gen_done()

func spawn_coil(pos:Vector3):
	var coil := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.15; cm.bottom_radius = 0.2; cm.height = 0.8
	coil.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.6, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.6, 1.0)
	mat.emission_energy_multiplier = 3
	coil.material_override = mat
	get_tree().current_scene.add_child(coil)
	coil.global_position = pos + Vector3(0, 0.5, 0)
	var t := get_tree().create_timer(20.0)
	t.timeout.connect(func():
		if is_instance_valid(coil):
			for h in get_tree().get_nodes_in_group("hunter"):
				if h.global_position.distance_to(coil.global_position) < 4:
					h.stun(2.0)
			coil.queue_free())
