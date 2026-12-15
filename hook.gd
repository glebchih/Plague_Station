extends Node3D
class_name Hook
# Крюк: столб, рычаг, кольцо, цепи; 60 сек, второе повешение — смерть
var victim: Node3D = null
var timer := 60.0
var pole: MeshInstance3D

func _ready():
	add_to_group("hooks")
	pole = MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(0.12, 2.6, 0.12)
	pole.mesh = pm
	pole.material_override = TextureGen.mat("rust", 0.9, 0.3)
	pole.position.y = 1.3
	add_child(pole)
	# рычаг
	var lever := MeshInstance3D.new()
	var lm := BoxMesh.new(); lm.size = Vector3(0.7, 0.06, 0.06)
	lever.mesh = lm
	lever.material_override = TextureGen.mat("rust", 0.9)
	lever.position = Vector3(0.35, 2.2, 0)
	add_child(lever)
	# кольцо
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.12; rm.outer_radius = 0.16
	ring.mesh = rm
	ring.material_override = TextureGen.mat("metal", 0.5, 0.6)
	ring.position.y = 2.1
	add_child(ring)
	# цепи
	for i in 2:
		var ch := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = 0.02; cm.height = 0.9
		ch.mesh = cm
		ch.material_override = TextureGen.mat("metal", 0.5, 0.6)
		ch.position = Vector3(0.06 if i==0 else -0.06, 2.55, 0)
		add_child(ch)

func hang(surv:Node3D):
	if victim: return
	victim = surv
	timer = 60.0
	surv.hook_at(self)

func rescue(by:Node3D):
	if not victim: return
	victim.rescue_from_hook()
	victim = null

func _process(dt):
	if victim and is_instance_valid(victim):
		timer -= dt
		if victim.state != victim.State.HOOKED: victim = null
