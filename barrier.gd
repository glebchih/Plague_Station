extends Node3D
class_name Barrier
# Барьер "Изоляция": пульсирующая стена на 12 сек
var life := 12.0
var mesh_i: MeshInstance3D
var t := 0.0

func _ready():
	add_to_group("barriers")
	mesh_i = MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(6.0, 3.0, 0.3)
	mesh_i.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.1, 0.6, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.7, 0.2, 0.9)
	mesh_i.material_override = mat
	mesh_i.position.y = 1.5
	add_child(mesh_i)

func _process(dt):
	t += dt
	life -= dt
	var mat: StandardMaterial3D = mesh_i.material_override
	mat.emission_energy_multiplier = 2.0 + sin(t*6)*1.0
	if life <= 0: queue_free()

func is_active() -> bool: return true
