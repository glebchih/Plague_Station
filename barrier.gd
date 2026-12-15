extends Node3D
class_name Barrier
# Барьер «Изоляция»: пропускает только охотника, пульсирует

var life := 10.0
var mesh: MeshInstance3D
var pulse_t := 0.0

func build() -> void:
	mesh = MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(3.0, 2.6, 0.15)
	mesh.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.2, 0.8, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.5, 0.2, 0.9)
	mesh.material_override = m
	mesh.position.y = 1.3
	add_child(mesh)

func _process(delta: float) -> void:
	life -= delta
	pulse_t += delta * 4.0
	if mesh:
		mesh.material_override.emission_energy_multiplier = 1.0 + sin(pulse_t) * 0.6
	if life <= 0.0:
		queue_free()
