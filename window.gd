extends Area3D
class_name WindowFrame
# Окно: перелезание с дуговым перелётом

func build() -> void:
	var wood := TextureGen.mat("wood")
	for i in 2:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.15, 2.2, 0.15)
		post.mesh = pm; post.material_override = wood
		post.position = Vector3(0, 1.1, i * 1.1)
		add_child(post)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(0.15, 0.15, 1.25)
	top.mesh = tm; top.material_override = wood; top.position.y = 2.2
	add_child(top)
