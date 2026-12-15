extends Node3D
class_name Pallet
# Паллета: опрокинуть (Space), перепрыгнуть; охотник ломает; оглушает на 3 сек
var up := true
var panel: MeshInstance3D

func _ready():
	add_to_group("pallets")
	panel = MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(1.4, 0.12, 0.9)
	panel.mesh = pm
	panel.material_override = TextureGen.mat("wood", 0.95)
	add_child(panel)
	# стойки
	for i in 2:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new(); lm.size = Vector3(0.1, 0.9, 0.08)
		leg.mesh = lm
		leg.material_override = TextureGen.mat("wood", 0.95)
		leg.position = Vector3(0.5 if i==0 else -0.5, 0.45, 0)
		add_child(leg)

func flip_side() -> Vector3:
	return global_position + Vector3(0,0,1.4)

func landing_side() -> Vector3:
	return global_position

func flip(by:Node3D):
	if not up: return
	up = false
	AudioGen.play3d("pallet", global_position, get_tree().current_scene)
	var tw := create_tween()
	tw.tween_property(panel, "rotation:z", PI/2*0.98, 0.15).as_relative()
	tw.tween_property(panel, "rotation:z", -0.03, 0.1).as_relative()
	tw.parallel().tween_property(panel, "position:y", 0.3, 0.25)
	# оглушение охотника, если он рядом
	for h in get_tree().get_nodes_in_group("hunter"):
		if h.global_position.distance_to(global_position) < 2.5:
			h.stun(3.0)

func vault(by:Node3D):
	if not up: return
	# дуга перелёта
	var from := by.global_position
	var dir := (global_position - from).normalized()
	var to := global_position + dir * 2.2
	var tw := by.create_tween()
	tw.tween_property(by, "global_position", from + dir*0.7 + Vector3(0,1.1,0), 0.22)
	tw.tween_property(by, "global_position", to, 0.22)

func break_pallet():
	if up: return
	AudioGen.play3d("pallet", global_position, get_tree().current_scene)
	var tw := create_tween()
	tw.tween_property(panel, "scale:y", 0.15, 0.3)
	tw.tween_callback(queue_free)

func is_active() -> bool: return true
