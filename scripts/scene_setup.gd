extends Node

## Scene Setup Script
## Creates all scene elements programmatically for code-driven workflow

# Asset paths
const PLAYER_MODEL_PATH := "res://assets/models/player_character.glb"
const GROUND_MODEL_PATH := "res://assets/models/ground_plane.glb"
const PLAYER_NORMAL_TEXTURE_PATH := "res://assets/textures/player_character_normal.png"
const GROUND_TEXTURE_PATH := "res://assets/textures/ground_plane_albedo.jpeg"

# Animation file paths - Bare bones (Idle and Walk only)
const IDLE_ANIMATION_PATH := "res://assets/models/idle.glb"
const WALK_ANIMATION_PATH := "res://assets/models/walk.glb"

func _ready() -> void:
	print("Scene setup starting...")
	setup_scene()
	print("Scene setup complete!")

func setup_scene() -> void:
	# Create ground plane
	print("Creating ground...")
	create_ground()
	
	# Create player character
	print("Creating player...")
	var player := create_player()
	print("Player created at: ", player)
	
	# Create camera controller and attach to player
	print("Creating camera system...")
	create_camera_system(player)
	
	# Attach animation controller to player
	print("Setting up animation system...")
	setup_animation_system(player)

func create_ground() -> void:
	# Create StaticBody3D for ground
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	add_child(ground_body)
	
	# Create a simple, flat plane mesh programmatically
	var plane_mesh_instance := MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(50.0, 50.0)  # 50m x 50m flat plane
	plane_mesh.subdivide_width = 0  # No subdivisions for perfectly flat plane
	plane_mesh.subdivide_depth = 0
	plane_mesh_instance.mesh = plane_mesh
	plane_mesh_instance.position = Vector3(0.0, 0.0, 0.0)  # Centered at origin
	ground_body.add_child(plane_mesh_instance)
	
	# Apply texture/material to the plane
	var material := StandardMaterial3D.new()
	var ground_texture := load(GROUND_TEXTURE_PATH) as Texture2D
	if ground_texture:
		material.albedo_texture = ground_texture
		# Set UV scaling so texture repeats appropriately
		material.uv1_scale = Vector3(10.0, 10.0, 1.0)  # Repeat texture 10x for 50m plane
	else:
		# Fallback: simple colored material with subtle grid pattern
		material.albedo_color = Color(0.6, 0.6, 0.65)  # Light gray-blue
		material.roughness = 0.9
	plane_mesh_instance.set_surface_override_material(0, material)
	print("Ground plane mesh created")
	
	# Create collision shape for ground - use BoxShape for stability
	var collision_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(50.0, 0.5, 50.0)  # 50m x 50m ground, 0.5m thick
	collision_shape.shape = box_shape
	collision_shape.position = Vector3(0.0, -0.25, 0.0)  # Center at origin, slightly below
	ground_body.add_child(collision_shape)
	print("Ground collision shape created")

# Removed setup_ground_mesh - ground is now created programmatically with a simple plane

func create_player() -> CharacterBody3D:
	# Create CharacterBody3D for player
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 1.0, 0.0)  # Start 1 meter above ground
	
	# IMPORTANT: Attach movement script BEFORE adding to tree
	# This ensures the script is properly initialized
	var movement_script := load("res://scripts/player_movement.gd") as GDScript
	if movement_script:
		player.set_script(movement_script)
		print("Movement script attached to player")
	else:
		push_error("Failed to load player_movement.gd script!")
	
	# Add player to scene tree
	add_child(player)
	print("Player CharacterBody3D added to scene: ", player)
	
	# Create collision shape for player (capsule) - do this FIRST so collision works
	var collision_shape := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.height = 1.8  # Human height
	capsule_shape.radius = 0.35  # Body radius
	collision_shape.shape = capsule_shape
	collision_shape.position = Vector3(0.0, 0.9, 0.0)  # Center capsule at half height
	player.add_child(collision_shape)
	print("Player collision shape created")
	
	# Load and instance player model
	var player_scene := load(PLAYER_MODEL_PATH) as PackedScene
	if player_scene:
		var player_mesh_instance := player_scene.instantiate() as Node3D
		if player_mesh_instance:
			# Position at origin relative to player CharacterBody3D
			player_mesh_instance.position = Vector3(0.0, 0.0, 0.0)
			
			# GLTF files from Blender/Mixamo are often exported with scale issues
			# The model might be in cm (needs 0.01 scale) or already in meters
			# Based on the GLTF file structure we saw, it has a scale of ~0.01 in the armature
			# But Godot imports handle this, so we'll try default first
			# If the model appears wrong size, adjust the scale here
			player_mesh_instance.scale = Vector3(1.0, 1.0, 1.0)
			
			player.add_child(player_mesh_instance)
			print("Player model loaded successfully")
			# Find MeshInstance3D in the imported scene
			setup_player_mesh(player_mesh_instance)
			
			# Load and integrate separate animation files (Step 3)
			# Use call_deferred to ensure model is fully loaded
			call_deferred("load_and_integrate_animations", player, player_mesh_instance)
		else:
			push_warning("Failed to instantiate player model scene")
			# Add fallback capsule if model fails to instantiate
			create_fallback_player_mesh(player)
	else:
		push_warning("Failed to load player model from: " + PLAYER_MODEL_PATH)
		# Add fallback capsule if model fails to load
		create_fallback_player_mesh(player)
	
	return player

func create_fallback_player_mesh(player: CharacterBody3D) -> void:
	# Add a visible capsule mesh as fallback if model doesn't load
	var capsule_mesh_instance := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.height = 1.8
	capsule_mesh.radius = 0.35
	capsule_mesh_instance.mesh = capsule_mesh
	capsule_mesh_instance.position = Vector3(0.0, 0.9, 0.0)
	var debug_material := StandardMaterial3D.new()
	debug_material.albedo_color = Color(0.0, 1.0, 0.0, 0.7)  # Semi-transparent green for fallback
	capsule_mesh_instance.set_surface_override_material(0, debug_material)
	capsule_mesh_instance.name = "DebugCapsule"
	player.add_child(capsule_mesh_instance)
	print("Player debug capsule created (fallback - model didn't load)")

func setup_player_mesh(node: Node3D) -> void:
	# Check if node is valid
	if not node:
		return
	
	# Recursively search for MeshInstance3D nodes
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		
		# Try to preserve original materials from the GLTF instead of overriding
		# Only apply materials if none exist
		var mesh := mesh_instance.mesh
		if mesh:
			var surface_count := mesh.get_surface_count()
			var has_materials := false
			
			# Check if any surfaces have materials
			for i in range(surface_count):
				var existing_material := mesh.surface_get_material(i)
				if existing_material:
					has_materials = true
					break
			
			# Only create new material if none exist
			if not has_materials:
				var material := StandardMaterial3D.new()
				var normal_texture := load(PLAYER_NORMAL_TEXTURE_PATH) as Texture2D
				if normal_texture:
					material.normal_texture = normal_texture
				# Use a more neutral color that won't override textures
				material.albedo_color = Color(1.0, 1.0, 1.0)  # White (multiplies with texture)
				
				# Apply material to surfaces without materials
				for i in range(surface_count):
					var existing_material := mesh.surface_get_material(i)
					if not existing_material:
						mesh_instance.set_surface_override_material(i, material)
	
	# Recursively process children
	for child in node.get_children():
		if child:  # Check that child is not null
			setup_player_mesh(child as Node3D)

func load_and_integrate_animations(player: CharacterBody3D, model_instance: Node3D) -> void:
	# Find AnimationPlayer in the loaded model
	var player_animation_player := _find_animation_player_in_scene(model_instance)
	
	if not player_animation_player:
		push_warning("No AnimationPlayer found in player model. Cannot integrate animations.")
		return
	
	print("Found AnimationPlayer, loading Idle and Walk animations...")
	
	# Load only Idle and Walk animations
	var animation_files := {
		"idle": IDLE_ANIMATION_PATH,
		"walk": WALK_ANIMATION_PATH
	}
	
	var animations_loaded := 0
	for anim_name in animation_files:
		var anim_path: String = animation_files[anim_name] as String
		if ResourceLoader.exists(anim_path):
			var result := load_animation_from_file(anim_path, anim_name, player_animation_player)
			if result:
				animations_loaded += 1
				print("Loaded animation: ", anim_name)
			else:
				push_warning("Failed to load animation: ", anim_name)
		else:
			push_warning("Animation file not found: ", anim_path)
	
	if animations_loaded > 0:
		print("Successfully loaded ", animations_loaded, " animations")
	else:
		push_warning("No animations were loaded. Using animations embedded in character model.")

func _find_animation_player_in_scene(root: Node) -> AnimationPlayer:
	# Find and return AnimationPlayer from scene (returns null if not found)
	if root is AnimationPlayer:
		return root as AnimationPlayer
	
	for child in root.get_children():
		if child:
			var found := _find_animation_player_in_scene(child)
			if found:
				return found
	
	return null

func load_animation_from_file(file_path: String, animation_name: String, target_animation_player: AnimationPlayer) -> bool:
	# Load a GLB or FBX file containing an animation and add it to the target AnimationPlayer
	var animation_scene := load(file_path) as PackedScene
	if not animation_scene:
		return false
	
	# Instantiate the scene to access its AnimationPlayer
	var temp_instance := animation_scene.instantiate()
	if not temp_instance:
		return false
	
	# Find AnimationPlayer in the loaded scene
	var source_animation_player := _find_animation_player_in_scene(temp_instance)
	
	if not source_animation_player:
		temp_instance.queue_free()
		return false
	
	# Get all animations from the source AnimationPlayer
	var source_animations := source_animation_player.get_animation_list()
	if source_animations.is_empty():
		temp_instance.queue_free()
		return false
	
	# Copy each animation to the target AnimationPlayer
	# Use the first animation found, or try to find one matching the desired name
	var animation_to_copy: Animation = null
	for anim_name in source_animations:
		var lower_name := anim_name.to_lower()
		var desired_lower := animation_name.to_lower()
		if lower_name.contains(desired_lower) or desired_lower.contains(lower_name):
			animation_to_copy = source_animation_player.get_animation(anim_name)
			break
	
	# If no match found, use the first animation
	if not animation_to_copy:
		animation_to_copy = source_animation_player.get_animation(source_animations[0])
	
	if not animation_to_copy:
		temp_instance.queue_free()
		return false
	
	# In Godot 4, animations are stored in AnimationLibrary objects
	# Get or create the default animation library
	var library: AnimationLibrary = null
	
	# Check if default library exists
	if target_animation_player.has_animation_library(""):
		library = target_animation_player.get_animation_library("")
	else:
		# Create new library if it doesn't exist
		library = AnimationLibrary.new()
		target_animation_player.add_animation_library("", library)
	
	# Check if animation already exists and remove it first
	if library.has_animation(animation_name):
		library.remove_animation(animation_name)
	
	# Create a new animation in the library with the desired name
	var new_animation := animation_to_copy.duplicate()
	
	# Check if animation has tracks
	if new_animation.get_track_count() == 0:
		push_warning("Animation has no tracks: " + animation_name)
		temp_instance.queue_free()
		return false
	
	print("Animation '", animation_name, "' has ", new_animation.get_track_count(), " tracks")
	
	# Ensure the animation loops
	new_animation.loop_mode = Animation.LOOP_LINEAR
	
	# Disable root motion translation to prevent animation from moving the character
	# Remove translation tracks that affect the root node position
	_remove_root_motion_translation(new_animation)
	
	library.add_animation(animation_name, new_animation)
	
	# Clean up
	temp_instance.queue_free()
	return true

func _remove_root_motion_translation(animation: Animation) -> void:
	# Remove translation tracks that would cause root motion
	# This prevents animations from moving the character - movement is handled by code
	if not animation:
		return
	
	var track_count := animation.get_track_count()
	var tracks_to_remove: Array[int] = []
	
	# Find translation tracks that cause root motion
	# Root motion typically affects root/armature nodes (not skeleton bones)
	for i in range(track_count):
		if animation.track_get_type(i) == Animation.TYPE_POSITION_3D:
			var path := animation.track_get_path(i)
			var path_string := str(path)
			var path_name_count := path.get_name_count()
			
			# Root motion is on nodes with shallow paths (count <= 1)
			# Skeleton bones have deeper paths (count >= 2, e.g., "Armature/mixamorig:Hips")
			var should_remove := false
			
			if path_name_count == 0 or path_string == ".":
				# Scene root translation - definitely root motion
				should_remove = true
			elif path_name_count == 1:
				# Single-level node - likely root motion if it's an armature/root
				var node_name := path.get_name(0)
				var lower_name := node_name.to_lower()
				
				# Check if this looks like a root/armature node (not a bone)
				# Bones usually have prefixes like "mixamorig:", "Bone_", etc.
				var looks_like_bone := lower_name.contains("mixamorig") or lower_name.contains("bone_") or lower_name.contains(":")
				var looks_like_root := lower_name.contains("armature") or lower_name.contains("root") or lower_name == ""
				
				if looks_like_root and not looks_like_bone:
					should_remove = true
			
			if should_remove:
				tracks_to_remove.append(i)
				print("Found root motion translation track: ", path_string, " (will remove)")
	
	# Remove or zero out tracks in reverse order (highest index first) to avoid index shifting
	if tracks_to_remove.size() > 0:
		tracks_to_remove.sort()
		tracks_to_remove.reverse()
		
		for track_idx in tracks_to_remove:
			# Try removing first, but if that fails or we want a more conservative approach,
			# we could zero out all keys instead
			animation.remove_track(track_idx)
			print("Removed root motion translation track: ", track_idx)
	else:
		# No tracks found - try zeroing out all position tracks as fallback
		# (in case tracks exist but path detection didn't match)
		_zero_all_root_translation(animation)
		print("No root motion translation tracks found with path matching - tried zeroing all position tracks")

func _zero_all_root_translation(animation: Animation) -> void:
	# Fallback: zero out all translation keys on shallow paths
	# This is more conservative - keeps tracks but disables root motion
	if not animation:
		return
	
	var track_count := animation.get_track_count()
	var zeroed_count := 0
	
	for i in range(track_count):
		if animation.track_get_type(i) == Animation.TYPE_POSITION_3D:
			var path := animation.track_get_path(i)
			var path_name_count := path.get_name_count()
			
			# Zero out translation on shallow paths (likely root motion)
			if path_name_count <= 1:
				var key_count := animation.track_get_key_count(i)
				var first_key_value := Vector3.ZERO
				
				# Get first key value to use as base (keeps initial position)
				if key_count > 0:
					first_key_value = animation.track_get_key_value(i, 0) as Vector3
				
				# Zero out all translation relative to first frame
				for key_idx in range(key_count):
					animation.track_set_key_value(i, key_idx, first_key_value)
				
				zeroed_count += 1
				print("Zeroed root motion translation track: ", str(path), " (", key_count, " keys)")
	
	if zeroed_count > 0:
		print("Zeroed ", zeroed_count, " root motion translation tracks as fallback")

func create_camera_system(player: CharacterBody3D) -> void:
	# Create camera controller as a child of the scene root
	var camera_controller := Node3D.new()
	camera_controller.name = "CameraController"
	
	# Attach camera controller script BEFORE adding to tree
	var camera_script := load("res://scripts/camera_controller.gd") as GDScript
	if camera_script:
		camera_controller.set_script(camera_script)
	else:
		push_error("Failed to load camera_controller.gd script!")
		return
	
	# Add to scene tree (this will call _ready)
	add_child(camera_controller)
	
	# Set target AFTER camera controller is initialized
	# Wait a frame to ensure _ready has been called
	await get_tree().process_frame
	if camera_controller.has_method("set_target"):
		camera_controller.set_target(player)
	
	# Connect camera to player movement script
	if player and player.has_method("set_camera_controller"):
		player.set_camera_controller(camera_controller)
	
	print("Camera system created and attached to player")

func setup_animation_system(player: CharacterBody3D) -> void:
	# Create animation controller node as child of player
	var animation_controller := Node.new()
	animation_controller.name = "AnimationController"
	
	# Attach animation controller script
	var animation_script := load("res://scripts/player_animation.gd") as GDScript
	if animation_script:
		animation_controller.set_script(animation_script)
	else:
		push_error("Failed to load player_animation.gd script!")
		return
	
	player.add_child(animation_controller)
	
	# Animation controller will find AnimationPlayer automatically in _ready()
	# It will retry after a delay if not found initially
	print("Animation system attached to player")
