extends Node
class_name GSLMatchReplication

## Server-authoritative state snapshots for the online match.
## Add one instance at the same scene path on host and clients.
## The host owns physics and broadcasts snapshots; clients render received state.

signal snapshot_received

@export var ball_path: NodePath
@export var match_manager_path: NodePath
@export_range(5.0, 30.0, 1.0) var snapshots_per_second := 15.0
@export_range(0.0, 0.25, 0.01) var interpolation_weight := 0.12

var _send_accumulator := 0.0
var _ball: RigidBody3D
var _match_manager: MatchManager
var _target_players: Dictionary = {}
var _target_ball_position := Vector3.ZERO
var _target_ball_rotation := Vector3.ZERO
var _has_ball_target := false

func _ready() -> void:
	_ball = get_node_or_null(ball_path) as RigidBody3D
	_match_manager = get_node_or_null(match_manager_path) as MatchManager
	_configure_client_authority()
	set_process(true)

func _configure_client_authority() -> void:
	# The host is the only physics authority during online matches.
	# Clients display replicated transforms instead of running local AI/ball physics.
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	if multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer:
			node.set_physics_process(false)
	if is_instance_valid(_ball):
		_ball.freeze = true
	if is_instance_valid(_match_manager):
		_match_manager.set_process(false)
	for goal_name in ["HomeGoal", "AwayGoal"]:
		var goal := get_node_or_null("../" + goal_name) as Area3D
		if is_instance_valid(goal):
			goal.monitoring = false

func _process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	if multiplayer.is_server():
		_send_accumulator += delta
		var interval := 1.0 / maxf(5.0, snapshots_per_second)
		if _send_accumulator >= interval:
			_send_accumulator = 0.0
			_broadcast_snapshot.rpc(_build_snapshot())
	else:
		_interpolate_remote_state(delta)

func _interpolate_remote_state(delta: float) -> void:
	var blend := 1.0 - pow(1.0 - clampf(interpolation_weight, 0.0, 0.99), delta * 60.0)
	var players_by_name: Dictionary = {}
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer:
			players_by_name[String(node.name)] = node
	for player_name in _target_players:
		var player := players_by_name.get(player_name) as Footballer
		if not is_instance_valid(player):
			continue
		var target: Dictionary = _target_players[player_name]
		player.global_position = player.global_position.lerp(target["position"], blend)
		player.rotation = player.rotation.lerp(target["rotation"], blend)
		player.velocity = target["velocity"]
	if _has_ball_target and is_instance_valid(_ball):
		_ball.global_position = _ball.global_position.lerp(_target_ball_position, blend)
		_ball.global_rotation = _ball.global_rotation.lerp(_target_ball_rotation, blend)

func _build_snapshot() -> Dictionary:
	var player_states: Array = []
	for node in get_tree().get_nodes_in_group("footballers"):
		if not node is Footballer or not is_instance_valid(node):
			continue
		var player := node as Footballer
		player_states.append({
			"name": String(player.name),
			"position": player.global_position,
			"rotation": player.rotation,
			"velocity": player.velocity
		})
	var state := {"players": player_states}
	if is_instance_valid(_ball):
		state["ball_position"] = _ball.global_position
		state["ball_rotation"] = _ball.global_rotation
		state["ball_linear_velocity"] = _ball.linear_velocity
		state["ball_angular_velocity"] = _ball.angular_velocity
	if is_instance_valid(_match_manager):
		state["clock"] = _match_manager.seconds_remaining
		state["home_score"] = _match_manager.home_score
		state["away_score"] = _match_manager.away_score
		state["running"] = _match_manager.is_running
		state["finished"] = _match_manager.is_finished
	return state

@rpc("authority", "call_remote", "unreliable_ordered")
func _broadcast_snapshot(state: Dictionary) -> void:
	if multiplayer.is_server():
		return
	_target_players.clear()
	for player_state in state.get("players", []):
		if not player_state is Dictionary:
			continue
		var player_name := String(player_state.get("name", ""))
		if player_name.is_empty():
			continue
		_target_players[player_name] = {
			"position": player_state.get("position", Vector3.ZERO),
			"rotation": player_state.get("rotation", Vector3.ZERO),
			"velocity": player_state.get("velocity", Vector3.ZERO)
		}
	if state.has("ball_position"):
		_target_ball_position = state["ball_position"]
		_target_ball_rotation = state.get("ball_rotation", _target_ball_rotation)
		_has_ball_target = true
	if is_instance_valid(_ball):
		_ball.linear_velocity = state.get("ball_linear_velocity", _ball.linear_velocity)
		_ball.angular_velocity = state.get("ball_angular_velocity", _ball.angular_velocity)
	if is_instance_valid(_match_manager):
		_match_manager.seconds_remaining = float(state.get("clock", _match_manager.seconds_remaining))
		_match_manager.home_score = int(state.get("home_score", _match_manager.home_score))
		_match_manager.away_score = int(state.get("away_score", _match_manager.away_score))
		_match_manager.is_running = bool(state.get("running", _match_manager.is_running))
		_match_manager.is_finished = bool(state.get("finished", _match_manager.is_finished))
		_match_manager.score_changed.emit(_match_manager.home_score, _match_manager.away_score)
		_match_manager.clock_updated.emit(_match_manager.seconds_remaining)
	snapshot_received.emit()
