extends Node
class_name GSLPlayerOwnershipManager

## Server-authoritative ownership registry for online matches.
## Call assign_match_owners() on the host after both squads have spawned.
## This pass records ownership only; network input is enabled in a later pass.

signal ownership_changed(assignments: Dictionary)
signal ownership_ready
signal ownership_sync_timed_out(peer_ids: Array)

var assignments: Dictionary = {} # peer_id -> stable Footballer node name
var _players_by_name: Dictionary = {}
var _assignment_revision := 0
var _pending_peer_acks: Dictionary = {}
var _ack_wait_started_ms := 0
const OWNERSHIP_ACK_TIMEOUT_MS := 8000

func _ready() -> void:
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	set_process(true)

func _process(_delta: float) -> void:
	if not multiplayer.is_server() or _pending_peer_acks.is_empty():
		return
	if _ack_wait_started_ms <= 0:
		return
	if Time.get_ticks_msec() - _ack_wait_started_ms < OWNERSHIP_ACK_TIMEOUT_MS:
		return
	var missing_peers: Array[int] = []
	for peer_id in _pending_peer_acks:
		missing_peers.append(int(peer_id))
	_pending_peer_acks.clear()
	ownership_sync_timed_out.emit(missing_peers)

func assign_match_owners(lobby_roster: Array) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		push_warning("Player ownership is only available in an online session.")
		return
	if not multiplayer.is_server():
		push_warning("Only the host can assign match player ownership.")
		return
	_refresh_player_index()
	assignments.clear()

	var peers: Array[int] = []
	for entry in lobby_roster:
		if entry is Dictionary:
			var peer_id := int(entry.get("peer_id", 0))
			if peer_id > 0 and not peers.has(peer_id):
				peers.append(peer_id)
	peers.sort()
	if not peers.has(1):
		peers.push_front(1)

	var available: Dictionary = {"PTA_CITY": [], "CAPE_HARBOR": []}
	for node_name in _players_by_name:
		var player := _players_by_name[node_name] as Footballer
		if available.has(player.team_id):
			available[player.team_id].append(String(node_name))
	for team_id in available:
		available[team_id].sort()

	var team_counts := {"PTA_CITY": 0, "CAPE_HARBOR": 0}
	var requested_teams: Dictionary = {}
	for entry in lobby_roster:
		if entry is Dictionary:
			var peer_id := int(entry.get("peer_id", 0))
			var requested_team := String(entry.get("team_id", ""))
			if peer_id > 0 and requested_team in available:
				requested_teams[peer_id] = requested_team
	for peer_id in peers:
		var team_id := String(requested_teams.get(peer_id, ""))
		if team_id.is_empty():
			team_id = "PTA_CITY" if team_counts["PTA_CITY"] <= team_counts["CAPE_HARBOR"] else "CAPE_HARBOR"
		if available[team_id].is_empty():
			team_id = "CAPE_HARBOR" if team_id == "PTA_CITY" else "PTA_CITY"
		if available[team_id].is_empty():
			continue
		var player_name: String = available[team_id].pop_front()
		assignments[peer_id] = player_name
		team_counts[team_id] += 1

	_broadcast_assignment_snapshot()

func set_peer_player(peer_id: int, player_name: String) -> bool:
	if not multiplayer.is_server() or not assignments.has(peer_id):
		return false
	_refresh_player_index()
	var player := _players_by_name.get(player_name) as Footballer
	if not is_instance_valid(player):
		return false
	for assigned_peer in assignments:
		if int(assigned_peer) != peer_id and String(assignments[assigned_peer]) == player_name:
			return false
	var previous_name := String(assignments[peer_id])
	assignments[peer_id] = player_name
	_broadcast_assignment_snapshot()
	return previous_name != player_name

func get_local_owned_player() -> Footballer:
	var player_name := String(assignments.get(multiplayer.get_unique_id(), ""))
	return _players_by_name.get(player_name) as Footballer

func get_owner_peer_id(player_name: String) -> int:
	for peer_id in assignments:
		if String(assignments[peer_id]) == player_name:
			return int(peer_id)
	return 0

func _refresh_player_index() -> void:
	_players_by_name.clear()
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer and is_instance_valid(node):
			_players_by_name[String(node.name)] = node

func _apply_assignments(new_assignments: Dictionary) -> void:
	_refresh_player_index()
	assignments = new_assignments.duplicate(true)
	# Keep local input disabled until the server-validated input bridge is installed.
	for node_name in _players_by_name:
		var player := _players_by_name[node_name] as Footballer
		player.is_user_controlled = false

@rpc("authority", "call_remote", "reliable")
func _receive_assignments(new_assignments: Dictionary, revision: int) -> void:
	if multiplayer.is_server():
		return
	_apply_assignments(new_assignments)
	ownership_changed.emit(assignments.duplicate(true))
	_ack_assignments.rpc_id(1, revision)

@rpc("any_peer", "call_remote", "reliable")
func _ack_assignments(revision: int) -> void:
	if not multiplayer.is_server() or revision != _assignment_revision:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	# Only a peer currently awaiting this exact revision may acknowledge it.
	if not _pending_peer_acks.has(sender_id):
		return
	_pending_peer_acks.erase(sender_id)
	if _pending_peer_acks.is_empty():
		_ack_wait_started_ms = 0
		ownership_ready.emit()

func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_pending_peer_acks.erase(peer_id)
	if not assignments.has(peer_id):
		return
	var released_name := String(assignments[peer_id])
	var released_player := _players_by_name.get(released_name) as Footballer
	if not is_instance_valid(released_player):
		_refresh_player_index()
		released_player = _players_by_name.get(released_name) as Footballer
	if is_instance_valid(released_player):
		# Remove stale remote input immediately; the footballer returns to local AI.
		released_player.network_input_enabled = false
		released_player.network_input_vector = Vector2.ZERO
		released_player.network_sprinting = false
		released_player.is_user_controlled = false
	assignments.erase(peer_id)
	_broadcast_assignment_snapshot()


func _broadcast_assignment_snapshot() -> void:
	if not multiplayer.is_server():
		return
	_apply_assignments(assignments)
	_assignment_revision += 1
	_pending_peer_acks.clear()
	_ack_wait_started_ms = Time.get_ticks_msec()
	for connected_peer_id in multiplayer.get_peers():
		_pending_peer_acks[int(connected_peer_id)] = true
	_receive_assignments.rpc(assignments.duplicate(true), _assignment_revision)
	ownership_changed.emit(assignments.duplicate(true))
	if _pending_peer_acks.is_empty():
		_ack_wait_started_ms = 0
		ownership_ready.emit()
