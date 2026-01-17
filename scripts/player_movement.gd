extends CharacterBody3D

## Bare Bones Movement - Idle and Walk only

# Movement parameters
@export var walk_speed: float = 1.5
@export var gravity: float = 9.8

# Camera reference
var _camera_controller: Node = null

func _ready() -> void:
	print("Player movement script initialized")

func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	
	# Get input
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var input_magnitude: float = input_dir.length()
	
	# Calculate movement direction relative to camera
	var move_direction := Vector3.ZERO
	if input_magnitude > 0.0:
		if _camera_controller and _camera_controller.has_method("get_forward_direction"):
			var camera_forward: Vector3 = _camera_controller.get_forward_direction() as Vector3
			var camera_right: Vector3 = _camera_controller.get_right_direction() as Vector3
			camera_forward = camera_forward.normalized()
			camera_right = camera_right.normalized()
			# S = forward, W = backward (swapped)
			move_direction = (camera_forward * input_dir.y + camera_right * input_dir.x).normalized()
		else:
			move_direction = Vector3(input_dir.x, 0.0, -input_dir.y).normalized()
	
	# Apply movement
	if input_magnitude > 0.01:
		velocity.x = move_direction.x * walk_speed
		velocity.z = move_direction.z * walk_speed
		
		# Rotate to face movement direction
		var target_rotation := atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 0.2)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	
	move_and_slide()

func set_camera_controller(camera_controller: Node) -> void:
	_camera_controller = camera_controller

func is_moving() -> bool:
	return velocity.length() > 0.1
