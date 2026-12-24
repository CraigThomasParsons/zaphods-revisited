extends Node
## Interactive table mover for Zaphod's Walkthrough v2.
## Look at any table -> press E or Right-Click to grab -> walk/look to position ->
## Mouse Wheel or Q/Z to rotate -> E or Right-Click to place (auto-saves to user://table_layout.json).
## X cancels current grab; BackSpace resets all tables to defaults.

const SAVE_PATH := "user://table_layout.json"

var persist_layout := true
var venue: Node3D
var tables: Dictionary = {} # node_name -> {node, label, default_pos, default_yaw}
var hovered: Node3D = null
var held: Node3D = null
var held_prev_pos := Vector3.ZERO
var held_prev_yaw := 0.0
var held_dist := 2.2

var ui_layer: CanvasLayer
var crosshair: ColorRect
var prompt_bg: ColorRect
var prompt_lbl: Label
var toast_timer := 0.0
var toast_text := ""

func _ready() -> void:
	venue = get_parent()
	_index_tables()
	if persist_layout:
		_load_layout()
	_build_ui()

func _index_tables() -> void:
	for n in get_tree().get_nodes_in_group("movable_table"):
		if n is Node3D:
			var t := n as Node3D
			var lbl: String = str(t.get_meta("table_label", t.name))
			tables[t.name] = {
				"node": t,
				"label": lbl,
				"default_pos": t.position,
				"default_yaw": t.rotation.y,
			}

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "TableMoverUI"
	ui_layer.layer = 5
	add_child(ui_layer)

	# Centered crosshair dot
	crosshair = ColorRect.new()
	crosshair.size = Vector2(6, 6)
	crosshair.color = Color(1.0, 1.0, 1.0, 0.55)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(crosshair)

	# Bottom-center interaction prompt / toast bar
	prompt_bg = ColorRect.new()
	prompt_bg.color = Color(0.035, 0.044, 0.084, 0.86)
	prompt_bg.size = Vector2(760, 38)
	prompt_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_bg.visible = false
	ui_layer.add_child(prompt_bg)

	prompt_lbl = Label.new()
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_lbl.size = Vector2(760, 38)
	prompt_lbl.add_theme_font_size_override("font_size", 16)
	prompt_lbl.add_theme_color_override("font_color", Color("#ffcf84"))
	prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_bg.add_child(prompt_lbl)

func show_toast(msg: String, duration := 2.4) -> void:
	toast_text = msg
	toast_timer = duration

func _set_table_collision(table: Node3D, enabled: bool) -> void:
	for child in table.find_children("*", "StaticBody3D", true, false):
		var sb := child as StaticBody3D
		sb.collision_layer = 1 if enabled else 0
		sb.collision_mask = 1 if enabled else 0

func _raycast_table() -> Node3D:
	if venue == null or venue.player == null or venue.player.camera == null:
		return null
	var cam: Camera3D = venue.player.camera
	var space := venue.get_world_3d().direct_space_state
	var origin := cam.global_position
	var to := origin + (-cam.global_transform.basis.z) * 5.5
	var query := PhysicsRayQueryParameters3D.create(origin, to)
	query.exclude = [venue.player.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit.collider
	if collider is Node and (collider as Node).has_meta("movable_table_root"):
		return (collider as Node).get_meta("movable_table_root") as Node3D
	return null

func _compute_placement_point() -> Vector3:
	var cam: Camera3D = venue.player.camera
	var space := venue.get_world_3d().direct_space_state
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var to := origin + fwd * 4.5
	var query := PhysicsRayQueryParameters3D.create(origin, to)
	query.exclude = [venue.player.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit.position
		var hit_norm: Vector3 = hit.normal
		var d := origin.distance_to(hit_pos)
		if hit_norm.y > 0.72 and d >= 0.85 and d <= 4.4:
			return hit_pos
	# Fallback: project downward from held_dist ahead of camera onto floor/deck below
	var probe := origin + Vector3(fwd.x, 0.0, fwd.z).normalized() * held_dist
	var down_q := PhysicsRayQueryParameters3D.create(Vector3(probe.x, origin.y + 0.5, probe.z), Vector3(probe.x, -2.5, probe.z))
	down_q.exclude = [venue.player.get_rid()]
	var down_hit := space.intersect_ray(down_q)
	if not down_hit.is_empty():
		return down_hit.position
	return Vector3(probe.x, venue.player.position.y, probe.z)

func grab(table: Node3D) -> void:
	if table == null:
		return
	held = table
	held_prev_pos = table.position
	held_prev_yaw = table.rotation.y
	held_dist = clampf(venue.player.global_position.distance_to(table.global_position), 1.4, 3.2)
	_set_table_collision(held, false)

func place() -> void:
	if held == null:
		return
	var lbl: String = str(held.get_meta("table_label", held.name))
	_set_table_collision(held, true)
	held = null
	save_layout()
	show_toast("Placed %s (layout auto-saved)" % lbl, 1.8)

func cancel_grab() -> void:
	if held == null:
		return
	held.position = held_prev_pos
	held.rotation.y = held_prev_yaw
	_set_table_collision(held, true)
	held = null
	show_toast("Cancelled table move", 1.4)

func save_layout() -> void:
	if not persist_layout:
		return
	var data := {}
	for tname in tables.keys():
		var t: Node3D = tables[tname].node
		data[tname] = {
			"pos": [snappedf(t.position.x, 0.005), snappedf(t.position.y, 0.005), snappedf(t.position.z, 0.005)],
			"yaw_deg": snappedf(rad_to_deg(t.rotation.y), 0.5),
		}
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

func _load_layout() -> void:
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	for tname in parsed.keys():
		if tables.has(tname):
			var entry: Dictionary = parsed[tname]
			var t: Node3D = tables[tname].node
			var p: Array = entry.get("pos", [])
			if p.size() == 3:
				t.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			if entry.has("yaw_deg"):
				t.rotation.y = deg_to_rad(float(entry.yaw_deg))

func reset_all_tables() -> void:
	if held != null:
		cancel_grab()
	for tname in tables.keys():
		var info: Dictionary = tables[tname]
		var t: Node3D = info.node
		t.position = info.default_pos
		t.rotation.y = info.default_yaw
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	if persist_layout and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	show_toast("Reset all %d tables to default positions" % tables.size(), 2.2)

func _unhandled_input(event: InputEvent) -> void:
	if venue == null or venue.player == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if held != null:
				place()
			elif hovered != null:
				grab(hovered)
			get_viewport().set_input_as_handled()
		elif held != null and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			held.rotation.y += deg_to_rad(15.0)
			get_viewport().set_input_as_handled()
		elif held != null and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			held.rotation.y -= deg_to_rad(15.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			if held != null:
				place()
			elif hovered != null:
				grab(hovered)
		elif event.physical_keycode == KEY_X and held != null:
			cancel_grab()
		elif event.physical_keycode == KEY_P:
			save_layout()
			show_toast("Saved %d table positions" % tables.size(), 2.2)
		elif event.physical_keycode == KEY_BACKSPACE:
			reset_all_tables()

func _process(delta: float) -> void:
	if ui_layer == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	crosshair.position = vp_size * 0.5 - crosshair.size * 0.5
	prompt_bg.position = Vector2((vp_size.x - prompt_bg.size.x) * 0.5, vp_size.y - 58.0)

	var show_ui: bool = venue.get("hud_visible") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	crosshair.visible = show_ui

	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)

	if held != null:
		# Smooth Q / Z rotation while holding a table
		if Input.is_physical_key_pressed(KEY_Q):
			held.rotation.y += deg_to_rad(90.0) * delta
		if Input.is_physical_key_pressed(KEY_Z):
			held.rotation.y -= deg_to_rad(90.0) * delta
		var target := _compute_placement_point()
		held.position = held.position.lerp(target, clampf(delta * 16.0, 0.0, 1.0))
		crosshair.color = Color("#72eeed")
		var lbl: String = str(held.get_meta("table_label", held.name))
		prompt_lbl.text = "MOVING: %s   •   Wheel / Q / Z rotate   •   [E / R-Click] Place   •   [X] Cancel" % lbl
		prompt_lbl.add_theme_color_override("font_color", Color("#72eeed"))
		prompt_bg.visible = true
	else:
		hovered = _raycast_table() if show_ui else null
		if hovered != null:
			crosshair.color = Color("#ffcf84")
			var lbl: String = str(hovered.get_meta("table_label", hovered.name))
			prompt_lbl.text = "[E / Right-Click] Move table: %s   •   [BackSpace] Reset all" % lbl
			prompt_lbl.add_theme_color_override("font_color", Color("#ffcf84"))
			prompt_bg.visible = true
		elif toast_timer > 0.0:
			crosshair.color = Color(1.0, 1.0, 1.0, 0.55)
			prompt_lbl.text = toast_text
			prompt_lbl.add_theme_color_override("font_color", Color("#82ead9"))
			prompt_bg.visible = true
		else:
			crosshair.color = Color(1.0, 1.0, 1.0, 0.55)
			prompt_bg.visible = false
