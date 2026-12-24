extends CharacterBody3D
## First-person human-scale player controller for Zaphod's at 27 York.
##
## Spawns on the York Street sidewalk facing the 27 York patron entrance (-Z),
## supports Shift sprint, smooth stair climbing up to 52 deg slopes, and
## deterministic test-mode steering for headless smoke verification.

const SPAWN_POSITION_M: Vector3 = Vector3(-2.5, 0.03, 14.2) # York Street sidewalk facing 27 York patron entrance.
const SPAWN: Vector3 = SPAWN_POSITION_M # Public alias kept for venue builders referencing Walker.SPAWN.
const GRAVITY_ACCEL_MPS2: float = 14.0
const WALK_SPEED_MPS: float = 3.6
const SPRINT_SPEED_MPS: float = 5.4
const MOUSE_LOOK_SENSITIVITY_RAD: float = 0.0024
const MAX_CAMERA_PITCH_RAD: float = 1.35
const FLOOR_SNAP_LENGTH_M: float = 0.28
const MAX_CLIMBABLE_SLOPE_DEG: float = 52.0
const FALL_RESET_THRESHOLD_Y_M: float = -5.0

var camera: Camera3D = null
var gravity: float = GRAVITY_ACCEL_MPS2
var walk_speed: float = WALK_SPEED_MPS
var run_speed: float = SPRINT_SPEED_MPS
var test_direction: Vector2 = Vector2.ZERO
var test_mode: bool = false
var touch_direction: Vector2 = Vector2.ZERO


## Configures stair-snapping and climbable slope tolerances so smooth invisible
## ramp colliders over bar, Holodeck, washroom, and stage stairs feel natural.
func _ready() -> void:
	# Snap down slightly further than a single 0.18 m stair riser to prevent bouncing on descent.
	floor_snap_length = FLOOR_SNAP_LENGTH_M
	# Allow climbing steep club ramp colliders (such as the basement washroom stairs).
	floor_max_angle = deg_to_rad(MAX_CLIMBABLE_SLOPE_DEG)


## Handles mouse capture, first-person look rotation, cursor release (Esc),
## and quick reset back to the York Street sidewalk (R).
func _unhandled_input(event: InputEvent) -> void:
	# Process discrete keyboard shortcuts once on initial press (ignore key repeat).
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_R:
			reset_walk()

	# Capture the pointer on left click inside the 3D viewport to begin walking and looking.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Rotate yaw on the CharacterBody3D and pitch on the eye-level Camera3D.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Negate horizontal delta so moving the mouse right turns clockwise (toward +X).
		rotate_y(-event.relative.x * MOUSE_LOOK_SENSITIVITY_RAD)
		if camera != null:
			var next_pitch_rad: float = camera.rotation.x - event.relative.y * MOUSE_LOOK_SENSITIVITY_RAD
			camera.rotation.x = clampf(next_pitch_rad, -MAX_CAMERA_PITCH_RAD, MAX_CAMERA_PITCH_RAD)


## Resets the player back to the York Street sidewalk facing the entrance doors.
func reset_walk() -> void:
	position = SPAWN_POSITION_M
	rotation.y = 0.0
	# Reset camera pitch only when the child Camera3D has already been attached.
	if camera != null:
		camera.rotation.x = 0.0
	velocity = Vector3.ZERO


## Returns 1.0 while the specified physical key is held down, or 0.0 otherwise.
func read_key_axis(physical_key: Key) -> float:
	# Use explicit branching rather than an inline ternary so input state reads clearly.
	if Input.is_physical_key_pressed(physical_key):
		return 1.0
	return 0.0


## Advances horizontal movement and gravity every physics tick.
func _physics_process(delta_sec: float) -> void:
	# Guard against ever falling beneath the basement washroom datum.
	if position.y < FALL_RESET_THRESHOLD_Y_M:
		reset_walk()

	# Compute local WASD movement vector unless driven programmatically by smoke tests.
	var move_axes: Vector2 = Vector2(
		read_key_axis(KEY_D) - read_key_axis(KEY_A),
		read_key_axis(KEY_S) - read_key_axis(KEY_W),
	)
	if test_mode:
		move_axes = test_direction
	elif touch_direction != Vector2.ZERO:
		move_axes = touch_direction
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Freeze keyboard locomotion while the mouse cursor is visible (e.g. Tables Menu open).
		move_axes = Vector2.ZERO

	# Switch to sprint speed when holding Shift during interactive play.
	var active_speed_mps: float = walk_speed
	if not test_mode and Input.is_physical_key_pressed(KEY_SHIFT):
		active_speed_mps = run_speed

	# Transform normalized local axes into world XZ velocity and apply vertical gravity.
	var world_move_direction: Vector3 = transform.basis * Vector3(move_axes.x, 0.0, move_axes.y).limit_length()
	velocity.x = world_move_direction.x * active_speed_mps
	velocity.z = world_move_direction.z * active_speed_mps
	velocity.y -= gravity * delta_sec
	move_and_slide()
