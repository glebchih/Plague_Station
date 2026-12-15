extends StaticBody3D
class_name Generator
# Генератор: двигатель, мачта, три прожектора; искры при починке

var progress := 0.0
var done := false
var sparks: GPUParticles3D
var spot: SpotLight3D
var repairers: Array = []

func _ready() -> void:
	collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(1.6, 1.6, 1.2)
	cs.shape = bs; cs.position.y = 0.8
	add_child(cs)
	var metal := TextureGen.mat("metal", 0.5)
	var rust := TextureGen.mat("rust", 0.8)
	# корпус двигателя
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.4, 1.0, 1.0)
	body.mesh = bm; body.material_override = rust; body.position.y = 0.5
	add_child(body)
	# цилиндр-двигатель
	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.3; cm.bottom_radius = 0.3; cm.height = 0.9
	cyl.mesh = cm; cyl.material_override = metal
	cyl.position = Vector3(0, 0.55, 0)
	add_child(cyl)
	# мачта
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new(); mm.top_radius = 0.07; mm.bottom_radius = 0.12; mm.height = 4.0
	mast.mesh = mm; mast.material_override = metal; mast.position.y = 2.6
	add_child(mast)
	# три прожектора
	for i in 3:
		var sp := SpotLight3D.new()
		sp.light_color = Color(1.0, 0.95, 0.7)
		sp.spot_range = 14.0
		sp.light_energy = 0.0
		sp.position = Vector3(0, 4.4, 0)
		sp.rotation.x = -1.2
		sp.rotation.z = -1.2 + i * 1.2
		add_child(sp)
		if i == 0:
			spot = sp
	# искры
	sparks = GPUParticles3D.new()
	sparks.amount = 24
	sparks.lifetime = 0.5
	sparks.emitting = false
	sparks.position = Vector3(0, 1.0, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 70.0
	pm.initial_velocity_min = 2.0; pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -8, 0)
	sparks.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.05, 0.05)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.85, 0.4)
	spark_mat.emission_enabled = true; spark_mat.emission = Color(1.0, 0.7, 0.2)
	sparks.draw_pass_1 = qm
	sparks.material_override = spark_mat
	add_child(sparks)

func repair(amount: float, who: Node = null) -> void:
	if done:
		return
	progress = min(progress + amount, 100.0)
	if not sparks.emitting:
		sparks.emitting = true
		AudioGen.sfx("sparks")
	if progress >= 100.0:
		done = true
		sparks.emitting = false
		if spot:
			spot.light_energy = 2.0
		AudioGen.sfx("power")
		get_tree().call_group("match", "on_generator_done")
