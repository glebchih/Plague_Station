extends StaticBody3D
class_name Pallet
# Паллета: стоящая / опрокинутая / сломанная; оглушает охотника

var state := "standing"  # standing | fallen | broken
var board: MeshInstance3D

func build() -> void:
	var wood := TextureGen.mat("wood")
	board = MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(2.2, 0.9, 0.12)
	board.mesh = bm; board.material_override = wood
	board.position.y = 0.95
	board.rotation.y = PI / 2
	add_child(board)
	# ножки
	for dx in [-0.9, 0.9]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new(); lm.size = Vector3(0.12, 0.45, 0.5)
		leg.mesh = lm; leg.material_override = wood
		leg.position = Vector3(dx * 0.7, 0.22, 0)
		add_child(leg)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(2.2, 1.0, 0.12)
	cs.shape = bs; cs.position.y = 0.5; cs.rotation.y = PI / 2
	add_child(cs)

func tip_over(who: Node3D) -> void:
	if state != "standing":
		return
	state = "fallen"
	AudioGen.sfx("crunch")
	var tw := create_tween()
	tw.tween_property(board, "rotation:x", PI / 2, 0.28).set_trans(Tween.TRANS_BOUNCE)
	tw.parallel().tween_property(board, "position:y", 0.12, 0.28)
	var hunter = get_tree().get_first_node_in_group("hunter")
	if hunter and hunter.global_position.distance_to(global_position) < 2.6:
		hunter.stun_t = 3.0
		AudioGen.sfx("stun")

func break_pallet() -> void:
	if state != "fallen":
		return
	state = "broken"
	AudioGen.sfx("crunch")
	var tw := create_tween()
	tw.tween_property(board, "scale", Vector3(0.3, 0.15, 0.3), 0.4)
	tw.tween_callback(queue_free)
