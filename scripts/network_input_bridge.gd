extends Node
class_name GSLNetworkInputBridge

## Client input intents are sent to the host; clients never submit transforms.

@export var ownership_manager_path: NodePath
@export var ball_controller_path: NodePath
@export var opponent_goal_position := Vector3(0.0, 0.0, -25.0)
@export_range(5.0, 30.0, 1.0) var input_updates_per_second := 20.0

var ownership_manager: GSLPlayerOwnershipManager
var ball_controller: BallController
var _send_timer := 0.0
var _last_input_ms_by_peer: Dictionary = {}
const MIN_INPUT_INTERVAL_MS := 30

func _ready() -> void:
	ownership_manager = get_node_or_null(ownership_manager_path) as GSLPlayerOwnershipManager
	ball_controller = get_node_or_null(ball_controller_path) as BallController
	if ownership_manager == null or ball_controller == null:
		push_error("GSLNetworkInputBridge: assign ownership and ball controller paths.")
		set_physics_process(false)
		return
	if multiplayer.is_server():
		ownership_manager.ownership_changed.connect(_on_ownership_changed)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		_configure_owned_players()

func _on_peer_disconnected(peer_id: int) -> void:
	_last_input_ms_by_peer.erase(peer_id)

func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer or ownership_manager == null:
		return
	var owned := ownership_manager.get_local_owned_player()
	if not is_instance_valid(owned):
		return
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var sprinting := Input.is_action_pressed("sprint")
	if multiplayer.is_server():
		owned.network_input_enabled = true
		owned.network_input_vector = move
		owned.network_sprinting = sprinting
	else:
		_send_timer += delta
		if _send_timer >= 1.0 / maxf(5.0, input_updates_per_second):
			_send_timer = 0.0
			_submit_movement.rpc_id(1, move, sprinting)
	if Input.is_action_just_pressed("switch_player"):
		if multiplayer.is_server():
			_server_switch_player(multiplayer.get_unique_id())
		else:
			_request_switch_player.rpc_id(1)
	if Input.is_action_just_pressed("shoot_ball"):
		if multiplayer.is_server():
			_server_action(multiplayer.get_unique_id(), "shoot")
		else:
			_request_action.rpc_id(1, "shoot")
	if Input.is_action_just_pressed("pass_ball"):
		if multiplayer.is_server():
			_server_action(multiplayer.get_unique_id(), "pass")
		else:
			_request_action.rpc_id(1, "pass")

func _configure_owned_players() -> void:
	if not multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer:
			node.network_input_enabled = ownership_manager.get_owner_peer_id(String(node.name)) > 0
			node.network_input_vector = Vector2.ZERO
			node.network_sprinting = false
			node.is_user_controlled = false

func _on_ownership_changed(_assignments: Dictionary) -> void:
	_configure_owned_players()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_movement(move: Vector2, sprinting: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	var now_ms := Time.get_ticks_msec()
	var previous_ms := int(_last_input_ms_by_peer.get(sender, 0))
	if previous_ms > 0 and now_ms - previous_ms < MIN_INPUT_INTERVAL_MS:
		return
	if not is_finite(move.x) or not is_finite(move.y):
		return
	_last_input_ms_by_peer[sender] = now_ms
	var player := _get_player_for_peer(sender)
	if not is_instance_valid(player):
		return
	player.network_input_enabled = true
	player.network_input_vector = move.limit_length(1.0)
	player.network_sprinting = sprinting

@rpc("any_peer", "call_remote", "reliable")
func _request_action(action: String) -> void:
	if not multiplayer.is_server():
		return
	_server_action(multiplayer.get_remote_sender_id(), action)

func _server_action(peer_id: int, action: String) -> void:
	var player := _get_player_for_peer(peer_id)
	if not is_instance_valid(player) or not is_instance_valid(ball_controller):
		return
	if not ball_controller.can_control(player):
		return
	if action == "shoot":
		var target := opponent_goal_position
		if player.team_id != "PTA_CITY":
			target.z = -target.z
		ball_controller.shoot_ball(player, target, player.team_id, player.player_name)
	elif action == "pass":
		var best: Footballer
		var best_distance := INF
		for teammate in get_tree().get_nodes_in_group("footballers"):
			if teammate is not Footballer or teammate == player or teammate.team_id != player.team_id:
				continue
			var distance: float = player.global_position.distance_to(teammate.global_position)
			if distance < best_distance and distance <= 18.0:
				best_distance = distance
				best = teammate
		if is_instance_valid(best):
			ball_controller.pass_ball(player, best, player.team_id, player.player_name)

func _get_player_for_peer(peer_id: int) -> Footballer:
	if ownership_manager == null:
		return null
	var node_name := String(ownership_manager.assignments.get(peer_id, ""))
	if node_name.is_empty() or ownership_manager.get_owner_peer_id(node_name) != peer_id:
		return null
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer and String(node.name) == node_name:
			return node
	return null

@rpc("any_peer", "call_remote", "reliable")
func _request_switch_player() -> void:
	if not multiplayer.is_server():
		return
	_server_switch_player(multiplayer.get_remote_sender_id())

func _server_switch_player(peer_id: int) -> void:
	var current := _get_player_for_peer(peer_id)
	if not is_instance_valid(current) or not is_instance_valid(ball_controller.ball):
		return
	var best: Footballer
	var best_distance := 18.0
	for candidate in get_tree().get_nodes_in_group("footballers"):
		if candidate is not Footballer or candidate.team_id != current.team_id or candidate == current:
			continue
		var distance: float = candidate.global_position.distance_to(ball_controller.ball.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	if is_instance_valid(best):
		ownership_manager.set_peer_player(peer_id, String(best.name))
