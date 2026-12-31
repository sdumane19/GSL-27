extends Node
class_name GSLMatchReplication

## Server-authoritative state snapshots for the online match.
## Add one instance at the same scene path on host and clients.
## The host owns physics and broadcasts snapshots; clients render received state.

signal snapshot_received
signal replication_health_changed(healthy: bool, message: String)
signal initial_state_sync_changed(peer_id: int, synchronized: bool)
signal initial_state_sync_failed(peer_id: int)

@export var ball_path: NodePath
@export var match_manager_path: NodePath
@export_range(5.0, 30.0, 1.0) var snapshots_per_second := 15.0
@export_range(50, 300, 10) var interpolation_delay_ms := 120
@export_range(50, 400, 10) var minimum_interpolation_delay_ms := 80
@export_range(4, 16, 1) var max_buffered_snapshots := 8

var _send_accumulator := 0.0
var _ball: RigidBody3D
var _match_manager: MatchManager
var _snapshot_buffer: Array[Dictionary] = []
var _last_snapshot_arrival_ms := -1
var _average_snapshot_interval_ms := 66.7
var _snapshot_jitter_ms := 0.0
var _adaptive_interpolation_delay_ms := 120.0
var _client_authority_configured := false
var _footballer_cache: Dictionary = {}
var _replication_unhealthy := false
var _pending_initial_sync: Dictionary = {}
const SNAPSHOT_TIMEOUT_MS := 2000
const INITIAL_SYNC_RETRY_MS := 1500
const INITIAL_SYNC_MAX_ATTEMPTS := 4

func _ready() -> void:
	_ball = get_node_or_null(ball_path) as RigidBody3D
	_match_manager = get_node_or_null(match_manager_path) as MatchManager
	_adaptive_interpolation_delay_ms = float(interpolation_delay_ms)
	_refresh_footballer_cache()
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_configure_client_authority()
	set_process(true)

func _configure_client_authority() -> void:
	# The lobby connects after this node enters the scene, so retry until a peer exists.
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	if _client_authority_configured:
		return
	_client_authority_configured = true
	# The host is the only physics authority during online matches.
	# Clients display replicated transforms instead of running local AI/ball physics.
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
	if not _client_authority_configured:
		_configure_client_authority()
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	if multiplayer.is_server():
		_check_pending_initial_syncs()
		_send_accumulator += delta
		var interval := 1.0 / maxf(5.0, snapshots_per_second)
		if _send_accumulator >= interval:
			_send_accumulator = 0.0
			_broadcast_snapshot.rpc(_build_snapshot())
	else:
		_check_snapshot_health()
		_interpolate_remote_state(delta)


func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server() or peer_id <= 1:
		return
	# A late joiner needs one reliable baseline before relying on the regular
	# unreliable-ordered stream. Wait one frame so the peer can finish scene setup.
	if is_instance_valid(_match_manager) and (_match_manager.is_running or _match_manager.is_finished):
		call_deferred("_send_initial_state_to_peer", peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	_pending_initial_sync.erase(peer_id)

func _send_initial_state_to_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or not multiplayer.get_peers().has(peer_id):
		return
	if _pending_initial_sync.has(peer_id):
		return
	var token := int(Time.get_ticks_msec()) ^ (peer_id << 16)
	_pending_initial_sync[peer_id] = {
		"token": token,
		"sent_at": Time.get_ticks_msec(),
		"attempts": 1
	}
	initial_state_sync_changed.emit(peer_id, false)
	_receive_initial_state.rpc_id(peer_id, _build_snapshot(), token)

func _check_pending_initial_syncs() -> void:
	var now := Time.get_ticks_msec()
	for peer_value in _pending_initial_sync.keys():
		var peer_id := int(peer_value)
		if not multiplayer.get_peers().has(peer_id):
			_pending_initial_sync.erase(peer_id)
			continue
		var pending: Dictionary = _pending_initial_sync[peer_id]
		if now - int(pending.get("sent_at", now)) < INITIAL_SYNC_RETRY_MS:
			continue
		var attempts := int(pending.get("attempts", 1))
		if attempts >= INITIAL_SYNC_MAX_ATTEMPTS:
			_pending_initial_sync.erase(peer_id)
			initial_state_sync_changed.emit(peer_id, false)
			initial_state_sync_failed.emit(peer_id)
			continue
		pending["sent_at"] = now
		pending["attempts"] = attempts + 1
		_pending_initial_sync[peer_id] = pending
		_receive_initial_state.rpc_id(peer_id, _build_snapshot(), int(pending["token"]))

@rpc("authority", "call_remote", "reliable")
func _receive_initial_state(state: Dictionary, sync_token: int) -> void:
	if multiplayer.is_server():
		return
	_snapshot_buffer.clear()
	var now_seconds := float(Time.get_ticks_msec()) / 1000.0
	_snapshot_buffer.append({"received_at": now_seconds, "state": state.duplicate(true)})
	_last_snapshot_arrival_ms = Time.get_ticks_msec()
	_apply_interpolated_snapshot(state, state, 1.0)
	if is_instance_valid(_match_manager):
		_match_manager.seconds_remaining = float(state.get("clock", _match_manager.seconds_remaining))
		_match_manager.home_score = int(state.get("home_score", _match_manager.home_score))
		_match_manager.away_score = int(state.get("away_score", _match_manager.away_score))
		_match_manager.is_running = bool(state.get("running", _match_manager.is_running))
		_match_manager.is_finished = bool(state.get("finished", _match_manager.is_finished))
		_match_manager.score_changed.emit(_match_manager.home_score, _match_manager.away_score)
		_match_manager.clock_updated.emit(_match_manager.seconds_remaining)
	_ack_initial_state.rpc_id(1, sync_token)
	snapshot_received.emit()

@rpc("any_peer", "call_remote", "reliable")
func _ack_initial_state(sync_token: int) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending_initial_sync.has(peer_id):
		return
	var pending: Dictionary = _pending_initial_sync[peer_id]
	if int(pending.get("token", -1)) != sync_token:
		return
	_pending_initial_sync.erase(peer_id)
	initial_state_sync_changed.emit(peer_id, true)

func _interpolate_remote_state(_delta: float) -> void:
	if _snapshot_buffer.is_empty():
		return
	var render_delay := clampf(_adaptive_interpolation_delay_ms, float(minimum_interpolation_delay_ms), 400.0)
	var render_time := float(Time.get_ticks_msec()) / 1000.0 - render_delay / 1000.0
	var first: Dictionary = _snapshot_buffer[0]
	var last: Dictionary = _snapshot_buffer[_snapshot_buffer.size() - 1]
	var older: Dictionary = first
	var newer: Dictionary = first
	if render_time >= float(last["received_at"]):
		older = last
		newer = last
	elif render_time > float(first["received_at"]):
		for index in range(_snapshot_buffer.size() - 1):
			var candidate_a: Dictionary = _snapshot_buffer[index]
			var candidate_b: Dictionary = _snapshot_buffer[index + 1]
			if float(candidate_a["received_at"]) <= render_time and float(candidate_b["received_at"]) >= render_time:
				older = candidate_a
				newer = candidate_b
				break
	var time_a := float(older["received_at"])
	var time_b := float(newer["received_at"])
	var blend := 1.0
	if time_b > time_a:
		blend = clampf((render_time - time_a) / (time_b - time_a), 0.0, 1.0)
	_apply_interpolated_snapshot(older["state"], newer["state"], blend)
	while _snapshot_buffer.size() > 2 and float(_snapshot_buffer[1]["received_at"]) < render_time:
		_snapshot_buffer.pop_front()


func _check_snapshot_health() -> void:
	if _last_snapshot_arrival_ms < 0:
		return
	var age_ms := Time.get_ticks_msec() - _last_snapshot_arrival_ms
	if age_ms >= SNAPSHOT_TIMEOUT_MS and not _replication_unhealthy:
		_replication_unhealthy = true
		replication_health_changed.emit(false, "NETWORK DELAY  |  Waiting for match updates...")
	elif age_ms < SNAPSHOT_TIMEOUT_MS and _replication_unhealthy:
		_replication_unhealthy = false
		replication_health_changed.emit(true, "CONNECTION RESTORED  |  Match updates resumed.")

func _apply_interpolated_snapshot(state_a: Dictionary, state_b: Dictionary, blend: float) -> void:
	var players_a := _players_by_name(state_a)
	var players_b := _players_by_name(state_b)
	for player_name in players_b:
		var player := _find_footballer(player_name)
		if not is_instance_valid(player):
			continue
		var a: Dictionary = players_a.get(player_name, players_b[player_name])
		var b: Dictionary = players_b[player_name]
		var position_a: Vector3 = a.get("position", Vector3.ZERO)
		var position_b: Vector3 = b.get("position", position_a)
		var rotation_a: Vector3 = a.get("rotation", Vector3.ZERO)
		var rotation_b: Vector3 = b.get("rotation", rotation_a)
		player.global_position = position_a.lerp(position_b, blend)
		var player_rotation := Basis.from_euler(rotation_a).get_rotation_quaternion().slerp(
			Basis.from_euler(rotation_b).get_rotation_quaternion(), blend
		)
		player.global_basis = Basis(player_rotation).scaled(player.global_basis.get_scale())
		player.velocity = b.get("velocity", player.velocity)
	if is_instance_valid(_ball) and state_b.has("ball_position"):
		var ball_position_a: Vector3 = state_a.get("ball_position", state_b["ball_position"])
		var ball_rotation_a: Vector3 = state_a.get("ball_rotation", state_b.get("ball_rotation", Vector3.ZERO))
		var ball_position_b: Vector3 = state_b["ball_position"]
		var ball_rotation_b: Vector3 = state_b.get("ball_rotation", ball_rotation_a)
		_ball.global_position = ball_position_a.lerp(ball_position_b, blend)
		var ball_rotation := Basis.from_euler(ball_rotation_a).get_rotation_quaternion().slerp(
			Basis.from_euler(ball_rotation_b).get_rotation_quaternion(), blend
		)
		_ball.global_basis = Basis(ball_rotation).scaled(_ball.global_basis.get_scale())
		_ball.linear_velocity = state_b.get("ball_linear_velocity", _ball.linear_velocity)
		_ball.angular_velocity = state_b.get("ball_angular_velocity", _ball.angular_velocity)

func _players_by_name(state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for entry in state.get("players", []):
		if entry is Dictionary:
			var player_name := String(entry.get("name", ""))
			if not player_name.is_empty():
				result[player_name] = entry
	return result

func _refresh_footballer_cache() -> void:
	_footballer_cache.clear()
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer and is_instance_valid(node):
			_footballer_cache[String(node.name)] = node

func _find_footballer(player_name: String) -> Footballer:
	var cached: Footballer = _footballer_cache.get(player_name) as Footballer
	if is_instance_valid(cached):
		return cached
	_refresh_footballer_cache()
	return _footballer_cache.get(player_name) as Footballer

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
	var arrival_ms := Time.get_ticks_msec()
	if _last_snapshot_arrival_ms >= 0:
		var arrival_interval := float(arrival_ms - _last_snapshot_arrival_ms)
		var interval_error := absf(arrival_interval - _average_snapshot_interval_ms)
		_average_snapshot_interval_ms = lerpf(_average_snapshot_interval_ms, arrival_interval, 0.1)
		_snapshot_jitter_ms = lerpf(_snapshot_jitter_ms, interval_error, 0.1)
		_adaptive_interpolation_delay_ms = clampf(
			maxf(float(interpolation_delay_ms), _average_snapshot_interval_ms * 1.5 + _snapshot_jitter_ms * 2.0),
			float(minimum_interpolation_delay_ms),
			400.0
		)
	_last_snapshot_arrival_ms = arrival_ms
	if _replication_unhealthy:
		_replication_unhealthy = false
		replication_health_changed.emit(true, "CONNECTION RESTORED  |  Match updates resumed.")
	_snapshot_buffer.append({
		"received_at": float(arrival_ms) / 1000.0,
		"state": state.duplicate(true)
	})
	while _snapshot_buffer.size() > max_buffered_snapshots:
		_snapshot_buffer.pop_front()
	if is_instance_valid(_match_manager):
		_match_manager.seconds_remaining = float(state.get("clock", _match_manager.seconds_remaining))
		_match_manager.home_score = int(state.get("home_score", _match_manager.home_score))
		_match_manager.away_score = int(state.get("away_score", _match_manager.away_score))
		_match_manager.is_running = bool(state.get("running", _match_manager.is_running))
		_match_manager.is_finished = bool(state.get("finished", _match_manager.is_finished))
		_match_manager.score_changed.emit(_match_manager.home_score, _match_manager.away_score)
		_match_manager.clock_updated.emit(_match_manager.seconds_remaining)
	snapshot_received.emit()
