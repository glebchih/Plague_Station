extends Hunter
# ИИ охотника: патруль у генераторов, погоня, перенос на крюк, способности

var match_node: Node3D
var target: Survivor = null
var patrol_idx := 0
var think_t := 0.0
var carry_target_hook: Node3D = null
var mimicry_immune_check := 0.0

func _physics_process(delta: float) -> void:
	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.25
		_decide()
	super._physics_process(delta)

func _decide() -> void:
	if state == "carry":
		if carried == null:
			state = "normal"
			return
		if carry_target_hook == null:
			var bd := 1e9
			for hk in match_node.hooks:
				if hk.survivor == null:
					var d: float = hk.global_position.distance_to(global_position)
					if d < bd:
						bd = d; carry_target_hook = hk
			if carry_target_hook == null:
				set_meta("bot_dir", Vector3.ZERO)
				return
		set_meta("bot_dir", (carry_target_hook.global_position - global_position).normalized())
		if global_position.distance_to(carry_target_hook.global_position) < 1.8:
			carried.hook_timer = 60.0
			carried.state = "hooked"
			carried.set_anim("hooked")
			carried.hooked_at_hook = carry_target_hook
			carry_target_hook.survivor = carried
			carried = null
			state = "normal"
			AudioGen.sfx("hook")
		return
	# выбор цели
	var best: Survivor = null
	var bd := 1e9
	for s in match_node.survivors:
		if s.dead or s.state in ["downed", "hooked", "carried", "train", "escaped"]:
			continue
		var d: float = s.global_position.distance_to(global_position)
		if d < 22.0 and d < bd:
			# мимикрия Дарвина: невидим, если способность активна
			if s.has_meta("mimicry") and Time.get_ticks_msec() < s.get_meta("mimicry"):
				continue
			if _has_los(s):
				bd = d; best = s
	target = best
	if target:
		set_meta("bot_dir", (target.global_position - global_position).normalized())
		# атака
		if bd < 1.9:
			target.take_damage(4)
			_swing_anim()
		# подъём лежащего
	elif target == null:
		for s in match_node.survivors:
			if s.state == "downed" and global_position.distance_to(s.global_position) < 2.0:
				carried = s
				s.state = "carried"
				state = "carry"
				carry_target_hook = null
				AudioGen.sfx("hook")
				return
		# патруль у генераторов
		var gens := match_node.generators
		if gens.size() > 0:
			patrol_idx = patrol_idx % gens.size()
			var g = gens[patrol_idx]
			if global_position.distance_to(g.global_position) < 6.0:
				patrol_idx += 1
			set_meta("bot_dir", (g.global_position - global_position).normalized())

func _has_los(s: Survivor) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), s.global_position + Vector3(0, 1.2, 0))
	q.collision_mask = 1
	return space.intersect_ray(q).is_empty()

func _swing_anim() -> void:
	arm_r.rotation.x = -2.2
	var tw := create_tween()
	tw.tween_property(arm_r, "rotation:x", 0.6, 0.12)
	tw.tween_property(arm_r, "rotation:x", 0.0, 0.25)
