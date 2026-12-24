extends CharacterBody3D

const SPAWN := Vector3(-2.5, 0.03, 14.2) # York Street sidewalk, facing 27 York patron entrance.

var camera: Camera3D
var gravity: float = 14.0
var walk_speed: float = 3.6
var run_speed: float = 5.4
var test_direction := Vector2.ZERO
var test_mode := false
var touch_direction := Vector2.ZERO

func _ready() -> void:
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(52.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_R:
			reset_walk()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.0024)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.0024, -1.35, 1.35)

func reset_walk() -> void:
	position = SPAWN
	rotation.y = 0.0
	if camera:
		camera.rotation.x = 0.0
	velocity = Vector3.ZERO

func key(code: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) else 0.0

func _physics_process(delta: float) -> void:
	if position.y < -5.0:
		reset_walk()
	var axes := Vector2(key(KEY_D) - key(KEY_A), key(KEY_S) - key(KEY_W))
	if test_mode:
		axes = test_direction
	elif touch_direction != Vector2.ZERO:
		axes = touch_direction
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		axes = Vector2.ZERO
	var speed := run_speed if (not test_mode and Input.is_physical_key_pressed(KEY_SHIFT)) else walk_speed
	var direction := transform.basis * Vector3(axes.x, 0.0, axes.y).limit_length()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y -= gravity * delta
	move_and_slide()
