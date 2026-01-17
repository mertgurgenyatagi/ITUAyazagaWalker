extends Node3D

## Professional AAA Third-Person Camera Controller
## Implements checklist-based quality standards for third-person camera systems

# Camera parameters
@export var target: Node3D = null  # Player character to follow
@export var distance: float = 5.0  # Distance from target
@export var distance_min: float = 2.0  # Minimum zoom distance
@export var distance_max: float = 3.75  # Maximum zoom distance (reduced to 1/4 of original 15.0)
@export var zoom_speed: float = 2.0  # Zoom speed for mouse wheel
@export var pivot_height: float = 1.5  # Height of zoom pivot point (shoulders/neck) above character origin

# Rotation & Input Handling (Checklist Item 3)
@export var horizontal_sensitivity: float = 2.0  # Horizontal mouse sensitivity (independent)
@export var vertical_sensitivity: float = 2.0  # Vertical mouse sensitivity (independent)
@export var vertical_angle_min: float = -30.0  # Minimum vertical angle (degrees)
@export var vertical_angle_max: float = 60.0  # Maximum vertical angle (degrees)

# Camera Follow & Framing (Checklist Item 2)
@export var follow_speed_horizontal: float = 15.0  # Horizontal follow speed (tighter)
@export var follow_speed_vertical: float = 8.0  # Vertical follow speed (dampened)
@export var idle_stability_threshold: float = 0.01  # Movement threshold to consider idle
@export var idle_stability_damping: float = 0.85  # Extra damping when idle

# Camera Adaptation to Movement Speed (Step 3)
@export var run_follow_speed_multiplier: float = 1.2  # How much faster camera follows when running
@export var run_distance_adjustment: float = 1.0  # Distance adjustment when running (positive = pull back)
@export var speed_adaptation_smoothness: float = 5.0  # How smoothly camera adapts to speed changes

# Motion Smoothing (Checklist Item 5)
@export var rotation_smoothing: float = 0.95  # Rotation smoothing factor
@export var zoom_smoothing: float = 0.92  # Zoom smoothing factor
@export var position_interpolation_factor: float = 10.0  # Position interpolation speed

# Collision & Obstruction (Checklist Item 6)
@export var occlusion_check_enabled: bool = true
@export var occlusion_collision_layer: int = 1  # Layer for occlusion detection
@export var occlusion_recovery_speed: float = 8.0  # How fast camera recovers from occlusion

# Ground collision
@export var ground_check_enabled: bool = true
@export var ground_collision_layer: int = 1  # Layer for ground collision
@export var ground_clearance: float = 0.5  # Minimum height above ground

# Internal state
var _horizontal_angle: float = 0.0  # Horizontal rotation (degrees)
var _vertical_angle: float = 30.0  # Vertical rotation (degrees)
var _camera: Camera3D = null
var _target_distance: float = 5.0  # Target distance for smooth zoom

# Smoothing state
var _smoothed_horizontal_angle: float = 0.0
var _smoothed_vertical_angle: float = 30.0
var _smoothed_distance: float = 5.0

# Movement tracking for idle detection
var _target_position_history: Array[Vector3] = []
var _target_velocity: Vector3 = Vector3.ZERO
var _previous_target_position: Vector3 = Vector3.ZERO

# Occlusion handling
var _occlusion_distance: float = 0.0  # Additional distance due to occlusion
var _target_occlusion_distance: float = 0.0

# Speed adaptation state (Step 3)
var _current_speed_factor: float = 1.0  # Current speed adaptation factor (1.0 = walk, >1.0 = run)
var _target_speed_factor: float = 1.0  # Target speed adaptation factor
var _adaptive_follow_speed_horizontal: float = 15.0  # Current adaptive follow speed
var _adaptive_follow_speed_vertical: float = 8.0  # Current adaptive follow speed
var _adaptive_distance: float = 5.0  # Current adaptive distance

func _ready() -> void:
	# Capture mouse for camera control
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Create camera as child
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 75.0
	add_child(_camera)
	
	# Make this camera current
	_camera.current = true
	
	# Initialize smoothed values
	_smoothed_horizontal_angle = _horizontal_angle
	_smoothed_vertical_angle = _vertical_angle
	_smoothed_distance = distance
	_target_distance = clamp(distance, distance_min, distance_max)
	
	# Set initial camera position (after camera is created)
	if target:
		var initial_pos := target.global_position + Vector3(0.0, pivot_height, 0.0)
		global_position = initial_pos
		_previous_target_position = initial_pos
	
	update_camera_position()
	print("Camera controller initialized - Mouse captured")

func _input(event: InputEvent) -> void:
	# Handle mouse capture toggle
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_F1:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		
		# Handle mouse wheel zoom
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_distance = max(distance_min, _target_distance - zoom_speed * 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_distance = min(distance_max, _target_distance + zoom_speed * 0.5)
	
	# Handle mouse rotation (frame-rate independent)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouse_motion := event as InputEventMouseMotion
		var mouse_delta: Vector2 = mouse_motion.relative
		
		# Apply independent horizontal/vertical sensitivities
		_horizontal_angle -= mouse_delta.x * horizontal_sensitivity * 0.1
		_vertical_angle += mouse_delta.y * vertical_sensitivity * 0.1  # Inverted
		
		# Clamp vertical angle
		_vertical_angle = clamp(_vertical_angle, vertical_angle_min, vertical_angle_max)

func _process(delta: float) -> void:
	if not target:
		return
	
	# Update target velocity for idle detection and speed adaptation
	var current_target_pos := target.global_position + Vector3(0.0, pivot_height, 0.0)
	_target_velocity = (current_target_pos - _previous_target_position) / max(delta, 0.0001)
	_previous_target_position = current_target_pos
	
	# Determine if target is idle (Checklist Item 8: Comfort & Player Fatigue)
	var is_idle := _target_velocity.length() < idle_stability_threshold
	
	# Adapt camera to movement speed (Step 3: Camera adaptation)
	update_speed_adaptation(delta)
	
	# Smooth rotation angles (Checklist Item 5: Motion Smoothing)
	var rotation_damping := rotation_smoothing
	if is_idle:
		rotation_damping *= idle_stability_damping  # Extra stability when idle
	
	_smoothed_horizontal_angle = lerp(_smoothed_horizontal_angle, _horizontal_angle, 1.0 - rotation_damping)
	_smoothed_vertical_angle = lerp(_smoothed_vertical_angle, _vertical_angle, 1.0 - rotation_damping)
	
	# Smooth zoom distance
	_smoothed_distance = lerp(_smoothed_distance, _target_distance + _occlusion_distance, 1.0 - zoom_smoothing)
	_smoothed_distance = clamp(_smoothed_distance, distance_min, distance_max)
	
	# Follow target position with separate horizontal/vertical speeds (Checklist Item 2)
	# Use adaptive follow speeds based on movement speed
	var target_position := target.global_position + Vector3(0.0, pivot_height, 0.0)
	var current_pos := global_position
	var target_pos_2d := Vector2(target_position.x, target_position.z)
	var current_pos_2d := Vector2(current_pos.x, current_pos.z)
	
	# Horizontal follow (tighter) - uses adaptive speed
	var horizontal_delta := target_pos_2d - current_pos_2d
	var horizontal_interp: float = min(1.0, _adaptive_follow_speed_horizontal * delta)
	current_pos_2d = current_pos_2d.lerp(target_pos_2d, horizontal_interp)
	
	# Vertical follow (dampened) - uses adaptive speed
	var vertical_target: float = target_position.y
	var vertical_interp: float = min(1.0, _adaptive_follow_speed_vertical * delta)
	var new_y: float = lerp(current_pos.y, vertical_target, vertical_interp)
	
	# Apply position update
	global_position = Vector3(current_pos_2d.x, new_y, current_pos_2d.y)
	
	# Check for occlusion (Checklist Item 6: Collision & Obstruction Awareness)
	if occlusion_check_enabled:
		check_occlusion(delta)
	
	# Update camera position
	update_camera_position()

func check_occlusion(delta: float) -> void:
	# Raycast from pivot point to camera position to detect occlusion
	var pivot_pos := global_position
	var ideal_camera_pos := calculate_ideal_camera_position()
	
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(pivot_pos, ideal_camera_pos)
	query.collision_mask = occlusion_collision_layer
	query.exclude = [target] if target else []
	
	var result := space_state.intersect_ray(query)
	if result:
		# Occlusion detected - move camera closer
		var hit_position: Vector3 = result.get("position", Vector3.ZERO) as Vector3
		var occlusion_delta := (hit_position - pivot_pos).length()
		# Push camera back slightly from hit point
		_target_occlusion_distance = max(0.0, occlusion_delta - 0.3)
	else:
		# No occlusion - recover smoothly
		_target_occlusion_distance = 0.0
	
	# Smoothly interpolate occlusion distance
	_occlusion_distance = lerp(_occlusion_distance, _target_occlusion_distance, occlusion_recovery_speed * delta)

func calculate_ideal_camera_position() -> Vector3:
	# Calculate where camera should be based on angles and distance
	# Uses adaptive distance that adjusts based on movement speed
	var h_rad := deg_to_rad(_smoothed_horizontal_angle)
	var v_rad := deg_to_rad(_smoothed_vertical_angle)
	var effective_distance := _adaptive_distance - _occlusion_distance
	
	var horizontal_distance := effective_distance * cos(v_rad)
	var height := effective_distance * sin(v_rad)
	
	return global_position + Vector3(
		horizontal_distance * sin(h_rad),
		height,
		horizontal_distance * cos(h_rad)
	)

func update_speed_adaptation(delta: float) -> void:
	# Adapt camera behavior to player movement speed (Step 3)
	if not target or not target.has_method("get_movement_speed"):
		_target_speed_factor = 1.0
	else:
		# Get normalized movement speed from player (0.0 to 1.0)
		var movement_speed: float = target.get_movement_speed()
		
		# Determine if player is running (speed > 0.7 or explicitly running)
		var is_running: bool = false
		if target.has_method("is_running"):
			is_running = target.is_running()
		else:
			is_running = movement_speed > 0.7
		
		# Calculate target speed factor (1.0 for walk, >1.0 for run)
		if is_running:
			_target_speed_factor = 1.0 + (movement_speed * (run_follow_speed_multiplier - 1.0))
		else:
			_target_speed_factor = 1.0
	
	# Smoothly interpolate speed factor
	_current_speed_factor = lerp(_current_speed_factor, _target_speed_factor, speed_adaptation_smoothness * delta)
	
	# Apply speed adaptation to follow speeds
	_adaptive_follow_speed_horizontal = follow_speed_horizontal * _current_speed_factor
	_adaptive_follow_speed_vertical = follow_speed_vertical * _current_speed_factor
	
	# Apply speed adaptation to distance (pull back slightly when running)
	var target_distance_adjustment: float = 0.0
	if _current_speed_factor > 1.0:
		target_distance_adjustment = (_current_speed_factor - 1.0) * run_distance_adjustment
	
	# Smoothly interpolate adaptive distance
	var base_distance: float = _smoothed_distance
	_adaptive_distance = lerp(_adaptive_distance, base_distance + target_distance_adjustment, speed_adaptation_smoothness * delta)

func update_camera_position() -> void:
	if not _camera:
		return
	
	# Calculate ideal camera position
	var ideal_pos := calculate_ideal_camera_position()
	
	# Adjust for ground collision if enabled
	var final_camera_pos := ideal_pos
	if ground_check_enabled:
		var space_state := get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(
			global_position,  # Start from pivot point
			ideal_pos  # End at camera position
		)
		query.collision_mask = ground_collision_layer
		
		var result := space_state.intersect_ray(query)
		if result:
			var hit_position: Vector3 = result.get("position", Vector3.ZERO) as Vector3
			var min_height: float = hit_position.y + ground_clearance
			if ideal_pos.y < min_height:
				final_camera_pos.y = min_height
	
	# Set camera position relative to this node
	_camera.global_position = final_camera_pos
	
	# Make camera look at the pivot point (Checklist Item 1: Core Camera Behavior)
	_camera.look_at(global_position, Vector3.UP)

func set_target(new_target: Node3D) -> void:
	target = new_target
	if target:
		var initial_pos := target.global_position + Vector3(0.0, pivot_height, 0.0)
		global_position = initial_pos
		_previous_target_position = initial_pos
	_target_distance = clamp(distance, distance_min, distance_max)
	_smoothed_distance = _target_distance
	_adaptive_distance = _smoothed_distance
	if _camera:
		update_camera_position()

func get_camera() -> Camera3D:
	return _camera

func get_forward_direction() -> Vector3:
	# Get the forward direction of the camera (horizontal only)
	# AAA Formula (Section 1.1): F_flat = Normalize(F_cam - (F_cam · Up_world) × Up_world)
	# Use smoothed angle for consistency
	var h_rad := deg_to_rad(_smoothed_horizontal_angle)
	var v_rad := deg_to_rad(_smoothed_vertical_angle)
	
	# Calculate camera forward vector in 3D space
	var camera_forward_3d := Vector3(
		sin(h_rad) * cos(v_rad),
		sin(v_rad),
		cos(h_rad) * cos(v_rad)
	).normalized()
	
	# Flatten to horizontal plane (project onto XZ plane)
	var up_world := Vector3.UP
	var dot_product := camera_forward_3d.dot(up_world)
	var flattened := camera_forward_3d - (up_world * dot_product)
	return flattened.normalized()

func get_right_direction() -> Vector3:
	# Get the right direction of the camera (horizontal only)
	# Right vector is perpendicular to forward in horizontal plane
	var forward := get_forward_direction()
	# Right = forward rotated 90 degrees around Y axis
	return Vector3(forward.z, 0.0, -forward.x).normalized()
