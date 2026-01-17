extends Node

## Bare Bones Animation - Idle and Walk only

var _animation_player: AnimationPlayer = null
var _player_body: CharacterBody3D = null
var _current_animation: String = ""

func _ready() -> void:
	_player_body = get_parent() as CharacterBody3D
	if not _player_body:
		push_error("player_animation.gd must be attached to a CharacterBody3D node")
		return
	
	call_deferred("_initialize_animations")

func _initialize_animations() -> void:
	if not _player_body:
		return
	
	_find_animation_player(_player_body)
	
	if not _animation_player:
		get_tree().create_timer(0.1).timeout.connect(_retry_find_animation_player)
		return
	
	_setup_animations()

func _retry_find_animation_player() -> void:
	if not _player_body:
		return
	
	_find_animation_player(_player_body)
	
	if _animation_player:
		_setup_animations()

func _setup_animations() -> void:
	if not _animation_player:
		return
	
	print("Animation controller initialized")
	play_animation("idle", true)

func _find_animation_player(node: Node) -> void:
	if node is AnimationPlayer:
		_animation_player = node as AnimationPlayer
		return
	
	for child in node.get_children():
		if child:
			_find_animation_player(child)

func _physics_process(_delta: float) -> void:
	if not _player_body or not _animation_player:
		return
	
	# Determine animation based on movement
	var target_animation: String = "idle"
	if _player_body.has_method("is_moving") and _player_body.is_moving():
		target_animation = "walk"
	
	# Play animation if changed
	if target_animation != _current_animation:
		play_animation(target_animation, false)

func play_animation(animation_name: String, force: bool = false) -> void:
	if not _animation_player:
		return
	
	if not _animation_player.has_animation(animation_name):
		return
	
	if _current_animation == animation_name and not force:
		return
	
	_current_animation = animation_name
	
	# Ensure animation loops
	if _animation_player.has_animation(animation_name):
		var animation: Animation = _animation_player.get_animation(animation_name)
		if animation:
			animation.loop_mode = Animation.LOOP_LINEAR
	
	_animation_player.play(animation_name)
