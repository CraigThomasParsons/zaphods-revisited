extends Node
## Interactive table mover, spawner & deleter for Zaphod's Walkthrough v2.
## Controls:
##   - Look at any table -> [E / Right-Click] grab -> walk/look to position ->
##     [Wheel / Q / Z] rotate -> [E / Right-Click] place (auto-saves to table_layout.json).
##   - [T] opens the Tables Menu to create any club table type or delete existing tables.
##   - [Del] deletes the hovered or currently held table immediately.
##   - [X] cancels current grab (deletes newly spawned unplaced table).
##   - [BackSpace] resets all tables to defaults.

const SAVE_PATH := "user://table_layout.json"

var persist_layout: bool = true
var venue: Node3D
var tables: Dictionary = {} # node_name -> {node, label, default_pos, default_yaw, is_spawned, kind, deleted}
var deleted_defaults: Dictionary = {} # node_name -> true
var spawn_counter := 0

var hovered: Node3D = null
var held: Node3D = null
var held_is_new_spawn := false
var held_prev_pos := Vector3.ZERO
var held_prev_yaw := 0.0
var held_dist := 2.2

var ui_layer: CanvasLayer
var crosshair: ColorRect
var prompt_bg: ColorRect
var prompt_lbl: Label
var toast_timer := 0.0
var toast_text := ""

# Tables Menu UI
var menu_open := false
var menu_root: Control
var menu_count_lbl: Label
var manage_list: VBoxContainer
var menu_hovered_name := ""

func _ready() -> void:
	venue = get_parent()
	_index_tables()
	if persist_layout:
		_load_layout()
	_build_ui()
	_build_menu_ui()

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
				"is_spawned": bool(t.get_meta("is_spawned", false)),
				"kind": str(t.get_meta("table_kind", "")),
			}

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "TableMoverUI"
	ui_layer.layer = 12
	add_child(ui_layer)

	# Centered crosshair dot
	crosshair = ColorRect.new()
	crosshair.size = Vector2(6, 6)
	crosshair.color = Color(1.0, 1.0, 1.0, 0.55)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(crosshair)

	# Bottom-center interaction prompt / toast bar
	prompt_bg = ColorRect.new()
	prompt_bg.color = Color(0.035, 0.044, 0.084, 0.88)
	prompt_bg.size = Vector2(860, 38)
	prompt_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_bg.visible = false
	ui_layer.add_child(prompt_bg)

	prompt_lbl = Label.new()
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_lbl.size = Vector2(860, 38)
	prompt_lbl.add_theme_font_size_override("font_size", 15)
	prompt_lbl.add_theme_color_override("font_color", Color("#ffcf84"))
	prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_bg.add_child(prompt_lbl)

func _make_panel_style(bg: Color, border: Color, radius := 8, bw := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _style_button(btn: Button, bg: Color, hover: Color, border: Color, text_col := Color.WHITE) -> void:
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, border, 6, 1))
	btn.add_theme_stylebox_override("hover", _make_panel_style(hover, border.lightened(0.25), 6, 1))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.18), border, 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

func _build_menu_ui() -> void:
	menu_root = Control.new()
	menu_root.name = "TablesMenu"
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_root.visible = false
	ui_layer.add_child(menu_root)

	# Translucent backdrop
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.025, 0.05, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_root.add_child(dim)

	# Centered main dialog panel
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 560)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.055, 0.068, 0.115, 0.97), Color("#3ea8c4"), 12, 2))
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# Header bar
	var header := HBoxContainer.new()
	root_v.add_child(header)

	var title := Label.new()
	title.text = "TABLES MENU  •  CREATE & DELETE"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("#72eeed"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	menu_count_lbl = Label.new()
	menu_count_lbl.text = "0 active tables"
	menu_count_lbl.add_theme_font_size_override("font_size", 14)
	menu_count_lbl.add_theme_color_override("font_color", Color("#ffcf84"))
	header.add_child(menu_count_lbl)

	var sub := Label.new()
	sub.text = "Pick a table style on the left to spawn & place it immediately, or delete any table on the right. Tip: aim at any table and press [Del] to delete without opening this menu."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88))
	root_v.add_child(sub)

	# Two-column body: Left = Create Table catalog, Right = Active Tables list with Delete buttons
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root_v.add_child(cols)

	# --- Left column: CREATE ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.075, 0.09, 0.15, 0.95), Color(0.24, 0.34, 0.48), 8, 1))
	cols.add_child(left_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_v)

	var left_hdr := Label.new()
	left_hdr.text = "CREATE NEW TABLE"
	left_hdr.add_theme_font_size_override("font_size", 15)
	left_hdr.add_theme_color_override("font_color", Color("#82ead9"))
	left_v.add_child(left_hdr)

	var catalog: Array = venue.TABLE_CATALOG if venue != null else []
	for item in catalog:
		var kind: String = item.kind
		var btn := Button.new()
		btn.text = "+  %s\n    %s" % [item.name, item.desc]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 13)
		btn.custom_minimum_size = Vector2(0, 48)
		_style_button(btn, Color(0.11, 0.15, 0.23), Color(0.16, 0.25, 0.38), Color(0.28, 0.56, 0.66), Color(0.92, 0.96, 1.0))
		btn.pressed.connect(func(): _on_menu_spawn_pressed(kind))
		left_v.add_child(btn)

	# --- Right column: ACTIVE TABLES / DELETE ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.075, 0.09, 0.15, 0.95), Color(0.24, 0.34, 0.48), 8, 1))
	cols.add_child(right_panel)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_v)

	var right_hdr := Label.new()
	right_hdr.text = "TABLES IN ROOM  (DELETE / LOCATE)"
	right_hdr.add_theme_font_size_override("font_size", 15)
	right_hdr.add_theme_color_override("font_color", Color("#ffcf84"))
	right_v.add_child(right_hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_v.add_child(scroll)

	manage_list = VBoxContainer.new()
	manage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manage_list.add_theme_constant_override("separation", 6)
	scroll.add_child(manage_list)

	# Footer bar
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root_v.add_child(footer)

	var reset_btn := Button.new()
	reset_btn.text = "Reset All to Default [BackSpace]"
	reset_btn.add_theme_font_size_override("font_size", 14)
	_style_button(reset_btn, Color(0.28, 0.14, 0.16), Color(0.42, 0.18, 0.22), Color(0.75, 0.32, 0.35), Color("#ffd6d6"))
	reset_btn.pressed.connect(func():
		reset_all_tables()
		_refresh_manage_list()
	)
	footer.add_child(reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Done / Back to Walkthrough [T / Esc]"
	close_btn.add_theme_font_size_override("font_size", 14)
	_style_button(close_btn, Color(0.12, 0.26, 0.30), Color(0.16, 0.38, 0.44), Color("#72eeed"), Color.WHITE)
	close_btn.pressed.connect(func(): set_menu_open(false, true))
	footer.add_child(close_btn)

func _refresh_manage_list() -> void:
	if manage_list == null:
		return
	for ch in manage_list.get_children():
		ch.queue_free()

	var names: Array = tables.keys()
	names.sort_custom(func(a, b):
		if a == menu_hovered_name:
			return true
		if b == menu_hovered_name:
			return false
		var sa: bool = bool(tables[a].get("is_spawned", false))
		var sb: bool = bool(tables[b].get("is_spawned", false))
		if sa != sb:
			return sa # user-created tables near top
		return str(tables[a].label) < str(tables[b].label)
	)

	var del_count := deleted_defaults.size()
	menu_count_lbl.text = "%d active%s" % [names.size(), ("  •  %d deleted" % del_count) if del_count > 0 else ""]

	for tname in names:
		var info: Dictionary = tables[tname]
		var t: Node3D = info.node
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		manage_list.add_child(row)

		var tag := "★ " if tname == menu_hovered_name else ("+ " if info.is_spawned else "• ")
		var lbl := Label.new()
		lbl.text = "%s%s  (%.1f, %.1f)" % [tag, info.label, t.position.x, t.position.z]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#72eeed") if tname == menu_hovered_name else Color(0.88, 0.90, 0.96))
		row.add_child(lbl)

		var del_btn := Button.new()
		del_btn.text = "Delete"
		del_btn.add_theme_font_size_override("font_size", 12)
		del_btn.custom_minimum_size = Vector2(74, 28)
		_style_button(del_btn, Color(0.32, 0.11, 0.14), Color(0.52, 0.16, 0.20), Color(0.82, 0.30, 0.34), Color("#ffe2e2"))
		var target_name: String = tname
		del_btn.pressed.connect(func():
			delete_table_by_name(target_name)
			_refresh_manage_list()
		)
		row.add_child(del_btn)

func set_menu_open(open: bool, recapture_mouse := false) -> void:
	if open and held != null:
		cancel_grab()
	menu_open = open
	if menu_root:
		menu_root.visible = open
	if open:
		# The floor plan consumes mouse events before GUI controls, so it cannot stay up behind the menu.
		if venue != null and venue.floor_plan != null:
			venue.floor_plan.visible = false
		menu_hovered_name = hovered.name if hovered != null else ""
		_refresh_manage_list()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif recapture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_menu_spawn_pressed(kind: String) -> void:
	var t := spawn_table(kind)
	if t != null:
		set_menu_open(false, true)
		grab(t, true)
		show_toast("Created %s — move & [E / R-Click] to place, [X] to cancel" % str(t.get_meta("table_label", t.name)), 3.2)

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
		var root_node := (collider as Node).get_meta("movable_table_root") as Node3D
		if root_node != null and root_node.visible:
			return root_node
	return null

func _compute_placement_point() -> Vector3:
	if venue == null or venue.player == null or venue.player.camera == null:
		return Vector3.ZERO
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
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z)
	if flat_fwd.length_squared() < 0.0001:
		flat_fwd = Vector3(0.0, 0.0, -1.0)
	var probe := origin + flat_fwd.normalized() * held_dist
	var down_q := PhysicsRayQueryParameters3D.create(Vector3(probe.x, origin.y + 0.5, probe.z), Vector3(probe.x, -2.5, probe.z))
	down_q.exclude = [venue.player.get_rid()]
	var down_hit := space.intersect_ray(down_q)
	if not down_hit.is_empty():
		return down_hit.position
	return Vector3(probe.x, venue.player.position.y, probe.z)

func spawn_table(kind: String, pos_override = null, yaw_deg_override = null, custom_name := "", custom_label := "") -> Node3D:
	if venue == null or not venue.has_method("spawn_table_by_kind"):
		return null
	spawn_counter += 1
	var pos: Vector3 = pos_override if pos_override is Vector3 else _compute_placement_point()
	var yaw_deg: float = float(yaw_deg_override) if yaw_deg_override != null else (rad_to_deg(venue.player.rotation.y) if venue.player else 0.0)
	var node_name := custom_name if custom_name != "" else ("CustomTable_%s_%d" % [kind, spawn_counter])
	while tables.has(node_name):
		spawn_counter += 1
		node_name = "CustomTable_%s_%d" % [kind, spawn_counter]
	var lbl := custom_label
	if lbl == "":
		for item in venue.TABLE_CATALOG:
			if item.kind == kind:
				lbl = "%s #%d" % [item.name.split(" (")[0], spawn_counter]
				break
	var t: Node3D = venue.spawn_table_by_kind(kind, pos, yaw_deg, node_name, lbl)
	if t == null:
		return null
	tables[t.name] = {
		"node": t,
		"label": str(t.get_meta("table_label", t.name)),
		"default_pos": t.position,
		"default_yaw": t.rotation.y,
		"is_spawned": true,
		"kind": kind,
	}
	return t

func delete_table_by_name(tname: String) -> bool:
	if not tables.has(tname):
		return false
	var info: Dictionary = tables[tname]
	var t: Node3D = info.node
	var lbl: String = info.label
	if held == t:
		held = null
		held_is_new_spawn = false
	if hovered == t:
		hovered = null
	if info.is_spawned:
		tables.erase(tname)
		if is_instance_valid(t):
			t.queue_free()
	else:
		# Hide & disable collision on built-in default tables so Reset All can restore them cleanly.
		t.visible = false
		_set_table_collision(t, false)
		deleted_defaults[tname] = info
		tables.erase(tname)
	save_layout()
	show_toast("Deleted %s   •   [T] Tables menu  •  [BackSpace] Reset all" % lbl, 2.4)
	return true

func delete_table(table: Node3D) -> bool:
	if table == null:
		return false
	return delete_table_by_name(table.name)

func grab(table: Node3D, is_new_spawn := false) -> void:
	if table == null:
		return
	held = table
	held_is_new_spawn = is_new_spawn
	held_prev_pos = table.position
	held_prev_yaw = table.rotation.y
	held_dist = clampf(venue.player.global_position.distance_to(table.global_position), 1.4, 3.2) if venue.player else 2.2
	_set_table_collision(held, false)

func place() -> void:
	if held == null:
		return
	var lbl: String = str(held.get_meta("table_label", held.name))
	_set_table_collision(held, true)
	held = null
	held_is_new_spawn = false
	save_layout()
	show_toast("Placed %s (layout auto-saved)" % lbl, 1.8)

func cancel_grab() -> void:
	if held == null:
		return
	if held_is_new_spawn:
		var t := held
		held = null
		held_is_new_spawn = false
		delete_table(t)
		show_toast("Cancelled new table", 1.4)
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
		var info: Dictionary = tables[tname]
		var t: Node3D = info.node
		var entry := {
			"pos": [snappedf(t.position.x, 0.005), snappedf(t.position.y, 0.005), snappedf(t.position.z, 0.005)],
			"yaw_deg": snappedf(rad_to_deg(t.rotation.y), 0.5),
		}
		if info.is_spawned:
			entry["kind"] = info.kind
			entry["label"] = info.label
		data[tname] = entry
	if not deleted_defaults.is_empty():
		var del_arr: Array = deleted_defaults.keys()
		del_arr.sort()
		data["_deleted"] = del_arr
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
	# Restore deleted built-in defaults first
	if parsed.has("_deleted") and parsed["_deleted"] is Array:
		for dname in parsed["_deleted"]:
			var key := str(dname)
			if tables.has(key) and not tables[key].is_spawned:
				var info: Dictionary = tables[key]
				var t: Node3D = info.node
				t.visible = false
				_set_table_collision(t, false)
				deleted_defaults[key] = info
				tables.erase(key)
	for tname in parsed.keys():
		if tname == "_deleted":
			continue
		var entry = parsed[tname]
		if not (entry is Dictionary):
			continue
		var p: Array = entry.get("pos", [])
		if tables.has(tname):
			var t: Node3D = tables[tname].node
			if p.size() == 3:
				t.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			if entry.has("yaw_deg"):
				t.rotation.y = deg_to_rad(float(entry.yaw_deg))
		elif entry.has("kind") and p.size() == 3:
			var spawn_pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
			var spawn_yaw := float(entry.get("yaw_deg", 0.0))
			spawn_table(str(entry.kind), spawn_pos, spawn_yaw, str(tname), str(entry.get("label", "")))

func reset_all_tables() -> void:
	if held != null:
		cancel_grab()
	# Remove user-spawned tables
	var to_remove: Array = []
	for tname in tables.keys():
		if tables[tname].is_spawned:
			to_remove.append(tname)
	for tname in to_remove:
		var t: Node3D = tables[tname].node
		tables.erase(tname)
		if is_instance_valid(t):
			t.queue_free()
	# Restore any deleted built-in tables
	for tname in deleted_defaults.keys():
		var info: Dictionary = deleted_defaults[tname]
		var t: Node3D = info.node
		t.visible = true
		_set_table_collision(t, true)
		tables[tname] = info
	deleted_defaults.clear()
	# Reset all built-in tables to defaults
	for tname in tables.keys():
		var info: Dictionary = tables[tname]
		var t: Node3D = info.node
		t.position = info.default_pos
		t.rotation.y = info.default_yaw
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	if persist_layout and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	show_toast("Reset all %d default tables" % tables.size(), 2.2)

func _input(event: InputEvent) -> void:
	if venue == null or venue.player == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_T:
			set_menu_open(not menu_open, menu_open)
			get_viewport().set_input_as_handled()
			return
		if menu_open and event.physical_keycode == KEY_ESCAPE:
			set_menu_open(false, true)
			get_viewport().set_input_as_handled()
			return
		if menu_open and event.physical_keycode == KEY_BACKSPACE:
			reset_all_tables()
			_refresh_manage_list()
	if menu_open and event is InputEventKey:
		# Prevent walking/view-jump shortcuts while Tables Menu is open
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if venue == null or venue.player == null or menu_open:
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
		elif event.physical_keycode == KEY_DELETE:
			if held != null:
				delete_table(held)
			elif hovered != null:
				delete_table(hovered)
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

	if menu_open:
		crosshair.visible = false
		prompt_bg.visible = false
		return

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
		prompt_lbl.text = "MOVING: %s   •   Wheel/Q/Z rotate   •   [E/R-Click] Place   •   [Del] Delete   •   [X] Cancel" % lbl
		prompt_lbl.add_theme_color_override("font_color", Color("#72eeed"))
		prompt_bg.visible = true
	else:
		hovered = _raycast_table() if show_ui else null
		if hovered != null:
			crosshair.color = Color("#ffcf84")
			var lbl: String = str(hovered.get_meta("table_label", hovered.name))
			prompt_lbl.text = "[E / R-Click] Move: %s   •   [Del] Delete   •   [T] Tables menu" % lbl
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
