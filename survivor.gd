extends CharacterBody3D
class_name Survivor
# Выживший: WASD движение, Ctrl присед, анимации процедурные

const SPEED := 6.5
const SPRINT := 8.2
const CROUCH_SPEED := 3.0
var hp := 10.0
var max_hp := 10.0
var state := "normal"  # normal|crouch|repair|downed|hooked|carried|healing|train|escaped
var is_bot := false
var char_id := 0
var hook_timer := -1.0
var was_hooked := false
var dead := false
var cds := [0.0, 0.0, 0.0, 0.0]
var shield := false

# Модель
var model: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var arm_l: MeshInstance3D
var arm_r: MeshInstance3D
var leg_l: MeshInstance3D
var leg_r: MeshInstance3D
var anim_t := 0.0
var anim_mode := "idle"
var downed_cam := 0.0
var cam_pitch := -0.35
var cam_yaw := 0.0
var cam_pivot: Node3D
var cam: Camera3D
var vault_t := -1.0
var vault_from: Vector3
var vault_to: Vector3
var work_target: Node3D = null
var hooked_at_hook: Node3D = null
var gen_progress_gain := 1.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	_build_model()
	if not is_bot:
		cam_pivot = Node3D.new()
		add_child(cam_pivot)
		cam_pivot.position.y = 1.55
		cam = Camera3D.new()
		cam_pivot.add_child(cam)
		cam.position.z = 4.2
		cam.rotation.x = -0.2
		cam.current = true

func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = GameState.characters[char_id]["color"]
	var cloth := TextureGen.mat("cloth")
	cloth.albedo_color = GameState.characters[char_id]["color"].darkened(0.25)
	torso = _box(Vector3(0.42, 0.55, 0.24), Vector3(0, 1.05, 0), cloth)
	head = _box(Vector3(0.24, 0.28, 0.24), Vector3(0, 1.48, 0), skin)
	head.name = "Head"
	arm_l = _box(Vector3(0.11, 0.52, 0.11), Vector3(-0.27, 1.08, 0), cloth)
	arm_r = _box(Vector3(0.11, 0.52, 0.11), Vector3(0.27, 1.08, 0), cloth)
	leg_l = _box(Vector3(0.14, 0.55, 0.14), Vector3(-0.11, 0.28, 0), cloth)
	leg_r = _box(Vector3(0.14, 0.55, 0.14), Vector3(0.11, 0.28, 0), cloth)
	for m in [torso, head, arm_l, arm_r, leg_l, leg_r]:
		m.position.y += 0.0

func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	model.add_child(mi)
	return mi

func set_anim(mode: String) -> void:
	anim_mode = mode

func _animate(delta: float) -> void:
	anim_t += delta * (2.0 if anim_mode in ["walk", "crouchwalk", "repair"] else 1.0)
	var s := sin(anim_t * 6.0)
	match anim_mode:
		"idle":
			_swing(arm_l, 0.02 * s, 0); _swing(arm_r, -0.02 * s, 0)
			_swing(leg_l, 0, 0); _swing(leg_r, 0, 0)
			torso.rotation.x = 0; head.rotation.x = 0
		"walk":
			_swing(arm_l, 0.5 * s, 0); _swing(arm_r, -0.5 * s, 0)
			_swing(leg_l, -0.55 * s, 0); _swing(leg_r, 0.55 * s, 0)
			torso.rotation.x = 0.08
		"crouchwalk":
			_swing(arm_l, 0.4 * s, 0); _swing(arm_r, -0.4 * s, 0)
			_swing(leg_l, -0.4 * s, 0); _swing(leg_r, 0.4 * s, 0)
			torso.rotation.x = 0.5
			model.position.y = -0.45
		"repair":
			_swing(arm_l, 0.12 * s, 0.9); _swing(arm_r, -0.12 * s, 0.9)
			torso.rotation.x = 0.35
		"down":
			model.rotation.z = PI / 2.0
			model.position.y = -0.6
		"hooked":
			model.position.y = 1.1
			_swing(arm_l, 0.3 * s, 0); _swing(arm_r, 0.3 * s, 0)
	if anim_mode != "crouchwalk":
		model.position.y = max(model.position.y - delta * 1.5, 0.0) if anim_mode != "hooked" else 1.1
	if anim_mode != "down":
		model.rotation.z = max(model.rotation.z - delta * 6.0, 0.0)

func _swing(m: MeshInstance3D, rot: float, fx: float) -> void:
	m.rotation.x = rot
	m.rotation.z = fx

func take_damage(amount: int) -> void:
	if shield:
		shield = false
		return
	hp = max(hp - amount, 0.0)
	AudioGen.sfx("hit")
	if hp <= 0.0 and state in ["normal", "crouch", "repair"]:
		state = "downed"
		set_anim("down")
		AudioGen.sfx("scream")

func heal(amount: float) -> void:
	hp = min(hp + amount, max_hp)
	if hp >= max_hp and state == "downed":
		state = "normal"
		set_anim("idle")

func vault(to: Vector3) -> void:
	if vault_t >= 0.0:
		return
	vault_from = global_position
	vault_to = to
	vault_t = 0.0
	AudioGen.sfx("jump")

func _physics_process(delta: float) -> void:
	for i in 4:
		cds[i] = max(cds[i] - delta, 0.0)
	if state == "escaped":
		return
	_animate(delta)
	if vault_t >= 0.0:
		vault_t += delta / 0.55
		global_position = vault_from.lerp(vault_to, clamp(vault_t, 0, 1)) + Vector3(0, sin(clamp(vault_t, 0, 1) * PI) * 1.4, 0)
		if vault_t >= 1.0:
			vault_t = -1.0
			velocity = Vector3.ZERO
		return
	if state in ["downed", "hooked", "carried", "train", "escaped"]:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	var dir := Vector3.ZERO
	if is_bot:
		dir = get_meta("bot_dir", Vector3.ZERO)
	else:
		var fwd := -cam_pivot.basis.z
		var right := cam_pivot.basis.x
		fwd.y = 0; right.y = 0; fwd = fwd.normalized(); right = right.normalized()
		if Input.is_key_pressed(KEY_W): dir += fwd
		if Input.is_key_pressed(KEY_S): dir -= fwd
		if Input.is_key_pressed(KEY_D): dir += right
		if Input.is_key_pressed(KEY_A): dir -= right
	var crouch := Input.is_key_pressed(KEY_CTRL) and not is_bot
	var spd := CROUCH_SPEED if crouch else (SPRINT if Input.is_key_pressed(KEY_SHIFT) and not is_bot else SPEED)
	if state == "repair":
		spd = 0.0
	velocity.x = dir.normalized().x * spd if dir.length() > 0 else 0
	velocity.z = dir.normalized().z * spd if dir.length() > 0 else 0
	velocity.y -= 18.0 * delta
	move_and_slide()
	if dir.length() > 0.01:
		var target := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target, delta * 10.0)
		set_anim("crouchwalk" if crouch else "walk")
	else:
		set_anim("crouchwalk" if crouch else "repair" if state == "repair" else "idle")
