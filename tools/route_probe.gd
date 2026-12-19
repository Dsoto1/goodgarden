extends Node
## Times every frame of a fixed walk at dusk: out of the cottage, across the
## village square, to the chapel door, then to Miss Miriam's garden. The
## child walks with the normal tap-to-walk path finder, so the camera,
## streaming and animation run as they do in play.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 res://tools/route_probe.tscn -- --tier=medium
## On the web, pass the same scene path and arguments through GODOT_CONFIG.args.
## Prints "ROUTE" lines: per-segment frame-time statistics and the longest frames.
## Uses a throwaway save in user://route_probe; never a player's garden.
## --trace=x,z,r prints every frame near a spot with what the camera ray hits;
## "ROUTE pop" lines mark one-frame camera jumps anywhere on the route.

const ROUTE := [
	["cottage", "home_door", Vector3(0, 0, 1.6)],
	["square", "village_plaza", Vector3(0, 0, 1.5)],
	["chapel", "chapel_door", Vector3(0, 0, 2.0)],
	["garden", "garden_gate", Vector3(0, 0, -1.5)],
]
const SEGMENT_LIMIT := 75.0 # seconds before a segment is reported as stuck
const WARMUP_FRAMES := 120
const SPOT_FRAMES := 15
## With --spot=x,z the walk stops there and each cost is timed switched off.
var _spot: Variant = null
## With --laps=2 the route is walked twice: a long frame that only happens
## on the first lap is a first-time cost (a shader or texture being prepared).
var _laps := 1
var _shots := ""
var _shot_index := 0
var _kinds := PackedStringArray(["base", "shadows", "half_res", "cover", "forest", "people", "particles", "transparent", "fog", "sky", "reflect", "glow", "adjust", "ui", "base"])

var main: Main
var _times: Array[float] = []
var _segment := ""
var _last_usec := 0
var _recording := false
## Diagnostic switches (never used in play): turn one cost off to see its share.
var _ablate := PackedStringArray()
var _rows: Array = [] # [segment, ms, process_ms, draws, position, render_cpu_ms, physics_ms]
var _process_start := 0
var _physics_start := 0
var _physics_ms := 0.0
## With --trace=x,z,r every frame within r metres of x,z prints a "ROUTE trace"
## line: frame time, draws, memory, the camera and the nodes that appeared.
var _trace: Variant = null
var _added: PackedStringArray = []
var _last_mem := 0
## The camera's place last frame: a jump of more than POP_METRES in one frame
## is printed as a "ROUTE pop" line (the spring arm snapping in or out).
const POP_METRES := 1.5
var _last_cam := Vector3.INF
var _pops := 0


## Runs before every other node's _process, so the probe can time the whole
## scene's process step (scripts, animation, tweens) frame by frame.
class Start:
	extends Node
	var probe: Node
	func _process(_d: float) -> void:
		probe._process_start = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		probe._physics_start = Time.get_ticks_usec()


func _ready() -> void:
	var tier := "medium"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tier="):
			tier = arg.substr(7)
		if arg.begins_with("--spot="):
			var xz := arg.substr(7).split(",")
			_spot = Vector2(float(xz[0]), float(xz[1]))
		if arg == "--still":
			Settings.set_value("reduced_motion", true) # for comparing screenshots
		if arg.begins_with("--laps="):
			_laps = int(arg.substr(7))
		if arg.begins_with("--shots="):
			_shots = arg.substr(8)
		if arg.begins_with("--kinds="):
			_kinds = arg.substr(8).split(",")
		if arg.begins_with("--trace="):
			var t := arg.substr(8).split(",")
			_trace = Vector3(float(t[0]), float(t[1]), float(t[2]) if t.size() > 2 else 3.0)
			get_tree().node_added.connect(func(n: Node) -> void:
				if _added.size() < 400:
					_added.append("%s:%s" % [n.get_class(), n.name]))
		if arg.begins_with("--ablate="):
			_ablate = arg.substr(9).split(",")
	process_priority = 1 << 30
	process_physics_priority = 1 << 30
	var start := Start.new()
	start.probe = self
	start.process_priority = -(1 << 30)
	start.process_physics_priority = -(1 << 30)
	add_child(start)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Settings.persist = false
	Settings.set_value("scenery_quality", tier)
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://route_probe/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.start_new_game()
	await _frames(30)
	_close_modals()
	main.world.set_evening(1.0)
	var spawn := main.world.anchor("home_spawn")
	main.world.player.teleport(spawn.global_position, spawn.global_rotation.y)
	main.world.rig.snap()
	_apply_ablation()
	await _frames(WARMUP_FRAMES)
	print("ROUTE start tier=%s size=%s scale=%.2f web=%s ablate=%s" % [Quality.tier(), get_window().size, get_viewport().scaling_3d_scale, OS.has_feature("web"), ",".join(_ablate)])
	_recording = true
	_last_usec = Time.get_ticks_usec()
	var legs: Array = []
	for lap in _laps:
		for i in ROUTE.size():
			var leg: Array = ROUTE[i]
			legs.append([leg[0] + ("" if lap == 0 else str(lap + 1)), leg[1], leg[2], lap > 0 and i == 0])
	for leg: Array in legs:
		if leg[3]:
			# A later lap starts again from the bed, so the walk repeats.
			var bed := main.world.anchor("home_spawn")
			main.world.player.teleport(bed.global_position, bed.global_rotation.y)
			main.world.rig.snap()
		_segment = leg[0]
		var a := main.world.anchor(leg[1])
		if a == null:
			print("ROUTE missing anchor ", leg[1])
			continue
		var goal: Vector3 = a.global_position + leg[2]
		main.world.player.walk_to(goal)
		var started := Time.get_ticks_msec()
		await _frames(2)
		while main.world.player.walk_goal() != null and (Time.get_ticks_msec() - started) / 1000.0 < SEGMENT_LIMIT:
			_close_modals()
			await get_tree().process_frame
			var at: Vector3 = main.world.player.global_position
			if _spot != null and Vector2(at.x, at.z).distance_to(_spot) < 1.0:
				_recording = false
				await _measure_spot()
				get_tree().quit()
				return
		var left := Vector2(main.world.player.global_position.x - goal.x, main.world.player.global_position.z - goal.z).length()
		print("ROUTE leg %s %.1f s, %.1f m from goal" % [_segment, (Time.get_ticks_msec() - started) / 1000.0, left])
	_recording = false
	_report()
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	_physics_ms += (Time.get_ticks_usec() - _physics_start) / 1000.0


func _process(_delta: float) -> void:
	var physics := _physics_ms
	_physics_ms = 0.0
	if not _recording:
		return
	var now := Time.get_ticks_usec()
	var processing := (now - _process_start) / 1000.0
	var ms := (now - _last_usec) / 1000.0
	_last_usec = now
	var p: Vector3 = main.world.player.global_position
	var vp := get_viewport().get_viewport_rid()
	_rows.append([_segment, ms, processing,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"%.0f,%.0f" % [p.x, p.z], RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), physics])
	if _trace != null:
		_trace_frame(ms, p)
	var cam := get_viewport().get_camera_3d()
	if cam:
		if _last_cam != Vector3.INF and cam.global_position.distance_to(_last_cam) > POP_METRES:
			_pops += 1
			print("ROUTE pop %s at %.0f,%.0f camera moved %.1f m" % [_segment, p.x, p.z, cam.global_position.distance_to(_last_cam)])
		_last_cam = cam.global_position


func _trace_frame(ms: float, p: Vector3) -> void:
	var mem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var added := _added
	_added = []
	var t: Vector3 = _trace
	var near := Vector2(p.x, p.z).distance_to(Vector2(t.x, t.y)) < t.z
	if near:
		var cam := get_viewport().get_camera_3d()
		var kinds := {}
		for a in added:
			var k := a.get_slice(":", 0)
			kinds[k] = int(kinds.get(k, 0)) + 1
		print("ROUTE trace %s %7.1f ms draws %d objs %d prims %d vmem %+d KB cam %s yaw %.0f pitch %.0f added %d %s %s" % [
			_segment, ms,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			(mem - _last_mem) / 1024, "%.1f,%.1f,%.1f" % [cam.global_position.x, cam.global_position.y, cam.global_position.z] if cam else "-",
			rad_to_deg(cam.global_rotation.y) if cam else 0.0, rad_to_deg(cam.global_rotation.x) if cam else 0.0,
			added.size(), kinds, ",".join(added.slice(0, 6))])
		# The camera's spring-arm ray, as CameraRig._clearance casts it: what
		# stands between the child and the camera this frame.
		var rig: CameraRig = main.world.rig
		var pitch := deg_to_rad(float(rig._params["pitch"]))
		var offset := (Vector3(0, sin(pitch), cos(pitch)) * float(rig._params["distance"])).rotated(Vector3.UP, deg_to_rad(float(rig._params["yaw"])))
		var query := PhysicsRayQueryParameters3D.create(rig._look, rig._look + offset, MeshKit.LAYER_OBSTACLE)
		var hit := rig.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var col: Object = hit.collider
			var shape := ""
			if col is CollisionObject3D:
				var owner_id: int = (col as CollisionObject3D).shape_find_owner(int(hit.shape))
				var sh := (col as CollisionObject3D).shape_owner_get_owner(owner_id) as Node
				shape = str(sh.get_path()) if sh else ""
				if sh is CollisionShape3D:
					var cs := sh as CollisionShape3D
					var box := cs.shape.get_debug_mesh().get_aabb() if cs.shape else AABB()
					shape += " %s at %s size %s" % [cs.shape.get_class() if cs.shape else "-", cs.global_position, box.size]
			print("ROUTE trace   camera ray hits %s at %s (%s)" % [(col as Node).get_path() if col is Node else col, hit.position, shape])
	_last_mem = mem


func _report() -> void:
	var segments := ["all"]
	for lap in _laps:
		for leg: Array in ROUTE:
			segments.append(leg[0] + ("" if lap == 0 else str(lap + 1)))
	print("ROUTE camera pops %d (one-frame jumps over %.1f m; a later lap's teleport counts one)" % [_pops, POP_METRES])
	print("ROUTE segment   frames  mean_ms  p50   p95   p99   max   >33ms >50ms >100ms  process  physics render_cpu draws")
	for s: String in segments:
		var rows := _rows.filter(func(r: Array) -> bool: return s == "all" or r[0] == s)
		if rows.is_empty():
			continue
		var ms: Array = rows.map(func(r: Array) -> float: return r[1])
		ms.sort()
		var total := 0.0
		var script := 0.0
		var draws := 0
		var render := 0.0
		var physics := 0.0
		for r: Array in rows:
			total += r[1]
			script += r[2]
			draws += r[3]
			render += r[5]
			physics += r[6]
		var count := func(limit: float) -> int: return ms.filter(func(v: float) -> bool: return v > limit).size()
		print("ROUTE %-9s %6d %8.1f %5.1f %5.1f %5.1f %6.1f %5d %5d %5d %8.2f %8.2f %8.2f %6d" % [s, ms.size(), total / ms.size(),
			_pct(ms, 0.5), _pct(ms, 0.95), _pct(ms, 0.99), ms[-1], count.call(33.4), count.call(50.0), count.call(100.0),
			script / rows.size(), physics / rows.size(), render / rows.size(), draws / rows.size()])
	var longest := _rows.duplicate()
	longest.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for r: Array in longest.slice(0, 12):
		print("ROUTE long %-8s %7.1f ms  process %.1f  physics %.1f  render_cpu %.1f  draws %d  at %s" % [r[0], r[1], r[2], r[6], r[5], r[3], r[4]])


func _apply_ablation() -> void:
	for a in _ablate:
		_set_off(a, true)


## Turns one cost off (or back on), remembering what it changed.
var _saved := {}
func _set_off(kind: String, off: bool) -> void:
	var env: Environment = main.world.environment
	if not off:
		for key: Variant in _saved.get(kind, {}):
			var entry: Array = _saved[kind][key]
			if is_instance_valid(entry[0]):
				entry[0].set(entry[1], entry[2])
		_saved.erase(kind)
		return
	var saved := {}
	var keep := func(obj: Object, prop: String, value: Variant) -> void:
		saved[saved.size()] = [obj, prop, obj.get(prop)]
		obj.set(prop, value)
	for n in _all(main.world):
		if kind == "shadows" and n is Light3D:
			keep.call(n, "shadow_enabled", false)
		elif kind == "cover" and n is GroundCover:
			keep.call(n, "visible", false)
		elif kind == "forest" and n is Forest:
			keep.call(n, "visible", false)
		elif kind == "people" and n is CharacterModel:
			keep.call(n, "visible", false)
		elif kind == "particles" and (n is GPUParticles3D or n is CPUParticles3D):
			keep.call(n, "visible", false)
		elif kind == "transparent" and n is GeometryInstance3D and _is_transparent(n):
			keep.call(n, "visible", false)
	if kind == "half_res":
		keep.call(get_viewport(), "scaling_3d_scale", get_viewport().scaling_3d_scale * 0.5)
	elif kind == "fog":
		keep.call(env, "fog_enabled", false)
	elif kind == "sky":
		keep.call(env, "background_mode", Environment.BG_COLOR)
	elif kind == "sky_quality":
		keep.call(env.sky, "process_mode", Sky.PROCESS_MODE_QUALITY)
	elif kind == "sky_incremental":
		keep.call(env.sky, "process_mode", Sky.PROCESS_MODE_INCREMENTAL)
	elif kind == "radiance_64":
		keep.call(env.sky, "radiance_size", Sky.RADIANCE_SIZE_64)
	elif kind == "reflect":
		keep.call(env, "reflected_light_source", Environment.REFLECTION_SOURCE_DISABLED)
	elif kind == "glow":
		keep.call(env, "glow_enabled", false)
	elif kind == "adjust":
		keep.call(env, "adjustment_enabled", false)
	elif kind == "ui":
		for layer in main.get_children():
			if layer is CanvasLayer:
				keep.call(layer, "visible", false)
	_saved[kind] = saved


func _is_transparent(g: GeometryInstance3D) -> bool:
	var mats: Array = []
	if g.material_override:
		mats.append(g.material_override)
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		var m := (g as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var sm := (g as MeshInstance3D).get_active_material(i)
			if sm:
				mats.append(sm)
	for mat: Variant in mats:
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false


## Stands still at the spot and times each cost switched off in turn.
func _measure_spot() -> void:
	main.world.player.stop()
	await _frames(20)
	var kinds := _kinds
	for kind: String in kinds:
		if kind != "base":
			_set_off(kind, true)
		await _frames(8)
		var start := Time.get_ticks_usec()
		var draws := 0
		for i in SPOT_FRAMES:
			await get_tree().process_frame
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if not _shots.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shots.path_join("spot_%02d_%s.png" % [_shot_index, kind]))
			_shot_index += 1
		print("ROUTE spot %-11s %7.1f ms/frame  draws %d" % [kind, (Time.get_ticks_usec() - start) / 1000.0 / SPOT_FRAMES, draws / SPOT_FRAMES])
		if kind != "base":
			_set_off(kind, false)


func _all(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in node.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out


func _pct(sorted: Array, q: float) -> float:
	return sorted[clampi(int(q * (sorted.size() - 1)), 0, sorted.size() - 1)]


func _close_modals() -> void:
	for layer in main.get_children():
		if layer is CanvasLayer:
			for root in layer.get_children():
				for c in root.get_children():
					if c is ModalPanel:
						c.close()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
