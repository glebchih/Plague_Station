extends Node3D
class_name WindowFrame
# Окно для перепрыгивания по дуге (Space)
var frame: MeshInstance3D

func _ready():
	add_to_group("windows")
	frame = MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(1.2, 0.1, 0.15)
	frame.mesh = fm
	frame.material_override = TextureGen.mat("wood", 0.95)
	frame.position.y = 1.0
	add_child(frame)
	for sx in [-0.6, 0.6]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.1, 2.0, 0.15)
		post.mesh = pm
		post.material_override = TextureGen.mat("wood", 0.95)
		post.position = Vector3(sx, 1.0, 0)
		add_child(post)
	# подоконник
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new(); sm.size = Vector3(1.2, 0.08, 0.4)
	sill.mesh = sm
	sill.material_override = TextureGen.mat("wood", 0.95)
	sill.position.y = 0.98
	add_child(sill)

func vault(by:Node3D):
	var from := by.global_position
	var dir := (global_position - from).normalized()
	var to := global_position + dir * 2.0
	var tw := by.create_tween()
	tw.tween_property(by, "global_position", from + dir*0.6 + Vector3(0,1.2,0), 0.25)
	tw.tween_property(by, "global_position", to, 0.25)

func is_active() -> bool: return true
