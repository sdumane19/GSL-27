extends CharacterBody3D
class_name Footballer

@export var player_name := "Player"
@export var team_id := "PTA_CITY"
@export var shirt_number := 10
@export var player_role := "CM"
@export_range(1.0, 12.0, 0.1) var movement_speed := 5.8
@export_range(1.0, 18.0, 0.1) var sprint_speed := 8.2
@export var is_user_controlled := false
@export var home_position := Vector3.ZERO
@export var ball_path: NodePath

var ball: RigidBody3D
var stamina := 100.0
var network_input_enabled := false
var network_input_vector := Vector2.ZERO
var network_sprinting := false
var facing_direction := Vector3.FORWARD
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
	if not ball_path.is_empty():
		ball = get_node_or_null(ball_path) as RigidBody3D
	home_position = global_position

func _physics_process(delta: float) -> void:
	if network_input_enabled:
		_network_movement(delta)
	elif is_user_controlled:
		_user_movement(delta)
	else:
		_ai_movement(delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func _network_movement(delta: float) -> void:
	var direction := Vector3(network_input_vector.x, 0.0, network_input_vector.y)
	var sprinting := network_sprinting and stamina > 2.0
	var target_speed := sprint_speed if sprinting else movement_speed
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		facing_direction = direction
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
		velocity.x = direction.x * target_speed
		velocity.z = direction.z * target_speed
		stamina = maxf(0.0, stamina - 18.0 * delta) if sprinting else minf(100.0, stamina + 9.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		stamina = minf(100.0, stamina + 13.0 * delta)

func _user_movement(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var sprinting := Input.is_action_pressed("sprint") and stamina > 2.0
	var target_speed := sprint_speed if sprinting else movement_speed
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		facing_direction = direction
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
		velocity.x = direction.x * target_speed
		velocity.z = direction.z * target_speed
		if sprinting:
			stamina = maxf(0.0, stamina - 18.0 * delta)
		else:
			stamina = minf(100.0, stamina + 9.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		stamina = minf(100.0, stamina + 13.0 * delta)

func _ai_movement(delta: float) -> void:
	if not is_instance_valid(ball):
		_move_toward(home_position, movement_speed * 0.65, delta)
		return
	var target := home_position
	var ball_position := ball.global_position
	var distance_to_ball := global_position.distance_to(ball_position)
	if player_role == "GK":
		target = Vector3(clampf(ball_position.x, home_position.x - 3.0, home_position.x + 3.0), home_position.y, home_position.z)
		_move_toward(target, movement_speed * 0.58, delta)
		return
	if player_role in ["CB", "LB", "RB"]:
		if distance_to_ball < 10.0:
			target = Vector3(ball_position.x * 0.28 + home_position.x * 0.72, home_position.y, ball_position.z * 0.18 + home_position.z * 0.82)
	elif player_role in ["CM", "CDM", "CAM"]:
		if distance_to_ball < 15.0:
			target = Vector3(ball_position.x * 0.55 + home_position.x * 0.45, home_position.y, ball_position.z * 0.45 + home_position.z * 0.55)
	else:
		if distance_to_ball < 9.0:
			target = Vector3(ball_position.x * 0.35 + home_position.x * 0.65, home_position.y, ball_position.z * 0.3 + home_position.z * 0.7)
	_move_toward(target, movement_speed * 0.72, delta)

func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var flat_target := Vector3(target.x, global_position.y, target.z)
	var direction := flat_target - global_position
	if direction.length() > 0.45:
		direction = direction.normalized()
		facing_direction = direction
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 5.0)
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)

func kick_ball(power: float = 8.0, lift: float = 0.12) -> bool:
	if not is_instance_valid(ball):
		return false
	if global_position.distance_to(ball.global_position) > 2.0:
		return false
	var direction := -global_transform.basis.z
	direction.y = lift
	ball.apply_central_impulse(direction.normalized() * power)
	return true
