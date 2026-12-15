extends Hunter
class_name HunterBot
# ИИ охотника: патруль у генераторов, погоня с проверкой видимости, перенос на крюк, способности
enum AI {PATROL, CHASE, CARRY}
var ai_state := AI.PATROL
var target: Node3D = null
var think_t := 0.0
var patrol_idx := 0
var ability_t := 0.0

func _ready():
	super._ready()
	is_local = false

func _physics_process(dt):
	think_t -= dt
	ability_t -= dt
	if think_t <= 0:
		think_t = randf_range(0.4, 0.8)
		_think()
	match ai_state:
		AI.PATROL:
			if not target or not is_instance_valid(target):
				var gens := get_tree().get_nodes_in_group("generators")
				if gens.size() > 0:
					target = gens[patrol_idx % gens.size()]
					patrol_idx += 1
			if target: _move_to(target.global_position)
		AI.CHASE:
			if target and is_instance_valid(target) and target.state == target.State.NORMAL:
				_move_to(target.global_position)
				if global_position.distance_to(target.global_position) < 2.0:
					_attack()
			else: ai_state = AI.PATROL; target = null
		AI.CARRY:
			if carrying:
				var best: Hook = null; var bd := 1e9
				for h in get_tree().get_nodes_in_group("hooks"):
					if h.victim: continue
					var d := global_position.distance_to(h.global_position)
					if d < bd: bd = d; best = h
				if best:
					_move_to(best.global_position)
					if global_position.distance_to(best.global_position) < 2.5:
						best.hang(carrying)
						carrying = null
						state = State.NORMAL
						ai_state = AI.PATROL
			else:
				state = State.NORMAL
				ai_state = AI.PATROL
	# способности ИИ
	if ability_t <= 0:
		ability_t = randf_range(6, 14)
		var near := false
		for s in get_tree().get_nodes_in_group("survivors"):
			if global_position.distance_to(s.global_position) < 10: near = true
		if near: use_ability_idx(randi() % 4)
	super._physics_process(dt)

func _think():
	var best: Survivor = null
	var bd := 1e9
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.state != s.State.NORMAL or s.ESCAPED == s.state: continue
		if not s.is_visible_to_hunter(): continue
		if blind_timer > 0: continue
		var d := global_position.distance_to(s.global_position)
		if d < bd and d < 25:
			bd = d; best = s
	if best:
		ai_state = AI.CHASE
		target = best
	elif state == State.NORMAL:
		ai_state = AI.PATROL
		target = null

func _attack():
	if state == State.CARRYING: return
	if attack_cd > 0: return
	attack_cd = 1.2
	attack_anim = 0.4
	AudioGen.play3d("hit", global_position, get_tree().current_scene)
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.state == s.State.NORMAL and global_position.distance_to(s.global_position) < 2.4:
			s.hit(4)
			if s.state == s.State.DOWNED:
				carrying = s
				s.state = s.State.CARRIED
				s.carried_by = self
				state = State.CARRYING
				ai_state = AI.CARRY
			break

func _move_to(pos:Vector3):
	var dir := (pos - global_position)
	dir.y = 0
	if dir.length() > 0.3:
		var sp := 6.0 if slow_timer <= 0 else 3.0
		velocity.x = dir.normalized().x * sp
		velocity.z = dir.normalized().z * sp
		parts["body"].rotation.y = atan2(dir.x, dir.z) + PI
