extends Node3D
class_name Hook
# Крюк: столб, рычаг, кольцо, цепи; 60 сек на спасение, второй крюк = смерть

var survivor: Survivor = null
var timer := 0.0

func build() -> void:
	var wood := TextureGen.mat("wood")
	var metal := TextureGen.mat("rust", 0.6)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.09; pm.bottom_radius = 0.11; pm.height = 3.2
	pole.mesh = pm; pole.material_override = wood; pole.position.y = 1.6
	add_child(pole)
	var lever := MeshInstance3D.new()
	var lm := BoxMesh.new(); lm.size = Vector3(0.5, 0.08, 0.08)
	lever.mesh = lm; lever.material_override = wood; lever.position = Vector3(0.15, 2.9, 0)
	lever.rotation.z = -0.4
	add_child(lever)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new(); rm.inner_radius = 0.08; rm.outer_radius = 0.13
	ring.mesh = rm; ring.material_override = metal
	ring.position = Vector3(0.5, 2.7, 0); ring.rotation.x = PI / 2
	add_child(ring)
	for i in 2:
		var chain := MeshInstance3D.new()
		var cm2 := BoxMesh.new(); cm2.size = Vector3(0.04, 0.9, 0.04)
		chain.mesh = cm2; chain.material_override = metal
		chain.position = Vector3(0.5, 2.2 - i * 0.3, 0)
		add_child(chain)

func _process(delta: float) -> void:
	if survivor and not survivor.dead:
		timer -= delta
		if survivor.hp > 1.0:
			survivor.hp = max(1.0, survivor.hp - delta * 2.0)
		if timer <= 0.0:
			# фаза борть -> смерть
			if survivor.was_hooked:
				survivor.dead = true
				survivor.state = "escaped"
				survivor.visible = false
				survivor = null
				get_tree().call_group("match", "check_game_over")
			else:
				survivor.was_hooked = true
				survivor = null
