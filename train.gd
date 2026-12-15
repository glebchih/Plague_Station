extends Node3D
class_name Train
# Паровоз "346" по референсу: котёл, труба, купол, фара, скотопрогон, тендер, вагон, дым
var ready_state := false
var smoke: CPUParticles3D
var lamp1: MeshInstance3D
var lamp2: MeshInstance3D
var board_timer := 0.0
var boarders: Array = []

func _ready():
	add_to_group("trains")
	# котёл (чёрный цилиндр)
	var boiler := MeshInstance3D.new()
	var bm := CylinderMesh.new(); bm.top_radius = 0.9; bm.bottom_radius = 0.9; bm.height = 3.5
	boiler.mesh = bm
	boiler.material_override = TextureGen.mat("metal", 0.7, 0.3)
	boiler.rotation.z = PI/2
	boiler.position = Vector3(0, 1.6, 0)
	add_child(boiler)
	# дымовая труба
	var stack := MeshInstance3D.new()
	var sm := CylinderMesh.new(); sm.top_radius = 0.25; sm.bottom_radius = 0.35; sm.height = 1.0
	stack.mesh = sm
	stack.material_override = TextureGen.mat("metal", 0.8, 0.3)
	stack.position = Vector3(1.4, 2.8, 0)
	add_child(stack)
	# паровой купол
	for dx in [0.4, -0.2]:
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new(); dm.radius = 0.3; dm.height = 0.6
		dome.mesh = dm
		dome.material_override = TextureGen.mat("metal", 0.6, 0.4)
		dome.position = Vector3(dx, 2.5, 0)
		add_child(dome)
	# фара спереди (по фото — большая)
	var headlamp := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.28; hm.height = 0.4
	headlamp.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1, 0.95, 0.8)
	hmat.emission_enabled = true
	hmat.emission = Color(1, 0.9, 0.7)
	hmat.emission_energy_multiplier = 2.0
	headlamp.material_override = hmat
	headlamp.position = Vector3(-1.95, 2.2, 0)
	add_child(headlamp)
	# два боковых фонарика (по фото)
	for dz in [-0.7, 0.7]:
		var lamp := MeshInstance3D.new()
		var lm := BoxMesh.new(); lm.size = Vector3(0.15, 0.3, 0.15)
		lamp.mesh = lm
		var lamat := StandardMaterial3D.new()
		lamat.albedo_color = Color(1, 0.6, 0.2)
		lamat.emission_enabled = true
		lamat.emission = Color(1, 0.55, 0.2)
		lamat.emission_energy_multiplier = 1.5
		lamp.material_override = lamat
		lamp.position = Vector3(-1.7, 1.9, dz)
		add_child(lamp)
	# номер "346"
	var num := Label3D.new()
	num.text = "346"
	num.font_size = 220
	num.pixel_size = 0.003
	num.position = Vector3(-1.75, 1.5, 0)
	num.rotation.y = -PI/2
	add_child(num)
	# скотопрогон (корова-отбойник)
	for i in 5:
		var bar := MeshInstance3D.new()
		var barm := BoxMesh.new(); barm.size = Vector3(0.1, 0.9, 0.08)
		bar.mesh = barm
		bar.material_override = TextureGen.mat("metal", 0.8, 0.4)
		bar.position = Vector3(-2.1, 0.7, -0.4 + i*0.2)
		bar.rotation.z = 0.3
		add_child(bar)
	# колёса
	for i in 6:
		var wheel := MeshInstance3D.new()
		var wm := CylinderMesh.new(); wm.top_radius = 0.4; wm.bottom_radius = 0.4; wm.height = 0.12
		wheel.mesh = wm
		wheel.material_override = TextureGen.mat("rust", 0.9, 0.3)
		wheel.rotation.z = PI/2
		wheel.position = Vector3(-1.2 + i*0.55, 0.4, 0.85 if i % 2 == 0 else -0.85)
		add_child(wheel)
	# тендер
	var tender := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(2.2, 1.2, 1.7)
	tender.mesh = tm
	tender.material_override = TextureGen.mat("metal", 0.8, 0.3)
	tender.position = Vector3(3.4, 1.0, 0)
	add_child(tender)
	# вагон
	var wagon := MeshInstance3D.new()
	var wgm := BoxMesh.new(); wgm.size = Vector3(5.0, 2.2, 1.9)
	wagon.mesh = wgm
	wagon.material_override = TextureGen.mat("wood", 0.95)
	wagon.position = Vector3(7.5, 1.5, 0)
	add_child(wagon)
	for i in 4:
		var wwin := MeshInstance3D.new()
		var wwm := BoxMesh.new(); wwm.size = Vector3(0.7, 0.6, 0.05)
		wwin.mesh = wwm
		var wmat2 := StandardMaterial3D.new()
		wmat2.albedo_color = Color(1, 0.7, 0.3)
		wmat2.emission_enabled = true
		wmat2.emission = Color(1, 0.6, 0.25)
		wmat2.emission_energy_multiplier = 1.2
		wwin.material_override = wmat2
		wwin.position = Vector3(5.8 + i*1.2, 1.7, 0.95)
		add_child(wwin)
	# дым из трубы
	smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = 40
	smoke.lifetime = 3.0
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 15
	smoke.initial_velocity_min = 1.5
	smoke.initial_velocity_max = 3.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 2.0
	smoke.mesh = SphereMesh.new()
	smoke.mesh.radius = 0.4; smoke.mesh.height = 0.8
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.8, 0.8, 0.8, 0.4)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.mesh.material = smat
	smoke.position = Vector3(1.4, 3.5, 0)
	add_child(smoke)

func set_ready(on:bool):
	ready_state = on
	smoke.emitting = on
	if on:
		AudioGen.play3d("whistle", global_position, get_tree().current_scene)

func board(s:Node3D):
	if not ready_state: return
	boarders.append(s)
	s.escape()
	s.visible = false

func is_active() -> bool: return true
