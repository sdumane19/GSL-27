extends Node
class_name BallController

@export var ball_path: NodePath
@export var control_radius := 1.65
@export var pass_power := 7.0
@export var shot_power := 13.0
@export var lift_amount := 0.16

var ball: RigidBody3D
var last_touch_team := ""
var last_touch_player := ""

func _ready() -> void:
	if not ball_path.is_empty():
		ball = get_node_or_null(ball_path) as RigidBody3D

func can_control(player: Node3D) -> bool:
	return is_instance_valid(ball) and is_instance_valid(player) and player.global_position.distance_to(ball.global_position) <= control_radius

func pass_ball(player: Node3D, target: Node3D, team_id: String, player_name: String = "") -> bool:
	if not can_control(player) or not is_instance_valid(target):
		return false
	var direction := target.global_position - ball.global_position
	direction.y = lift_amount
	if direction.length_squared() < 0.01:
		return false
	_apply_kick(direction.normalized(), pass_power)
	last_touch_team = team_id
	last_touch_player = player_name
	return true

func shoot_ball(player: Node3D, target_position: Vector3, team_id: String, player_name: String = "") -> bool:
	if not can_control(player):
		return false
	var direction := target_position - ball.global_position
	direction.y = maxf(direction.y, lift_amount)
	if direction.length_squared() < 0.01:
		return false
	_apply_kick(direction.normalized(), shot_power)
	last_touch_team = team_id
	last_touch_player = player_name
	return true

func _apply_kick(direction: Vector3, power: float) -> void:
	ball.sleeping = false
	ball.apply_central_impulse(direction.normalized() * power)
