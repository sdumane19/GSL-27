extends Node
class_name GSLLobbyManager

## Server-owned lobby roster. Add beside GSLNetworkSession in the multiplayer scene.
## This is a gameplay foundation; it does not provide matchmaking or public relay servers.

signal roster_changed(players: Array)
signal lobby_message_changed(message: String)
signal match_start_requested
signal match_control_received(action: String)

const ALLOWED_TEAMS := ["PTA_CITY", "CAPE_HARBOR"]
const MAX_NAME_LENGTH := 18

var players: Dictionary = {}
var local_display_name := "Player"
var local_team_id := "PTA_CITY"

func _ready() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func set_local_profile(display_name: String, team_id: String) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		lobby_message_changed.emit("Connect to a multiplayer session before setting a lobby profile.")
		return
	local_display_name = _clean_name(display_name)
	local_team_id = team_id if team_id in ALLOWED_TEAMS else ALLOWED_TEAMS[0]
	if multiplayer.is_server():
		_register_profile(1, local_display_name, local_team_id)
	else:
		_submit_profile.rpc_id(1, local_display_name, local_team_id)

func request_start_match() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		lobby_message_changed.emit("Host or join a multiplayer session first.")
		return
	if not multiplayer.is_server():
		lobby_message_changed.emit("Only the host can start the match.")
		return
	if players.size() < 2:
		lobby_message_changed.emit("At least two players are required.")
		return
	match_start_requested.emit()

func broadcast_match_start() -> void:
	if not multiplayer.is_server() or players.size() < 2:
		return
	_notify_match_start.rpc()

func broadcast_match_control(action: String) -> void:
	if not multiplayer.is_server() or not (action in ["pause", "resume", "reset"]):
		return
	match_control_received.emit(action)
	_receive_match_control.rpc(action)

@rpc("authority", "call_remote", "reliable")
func _receive_match_control(action: String) -> void:
	if multiplayer.is_server() or not (action in ["pause", "resume", "reset"]):
		return
	match_control_received.emit(action)

@rpc("authority", "call_remote", "reliable")
func _notify_match_start() -> void:
	if multiplayer.is_server():
		return
	match_start_requested.emit()

@rpc("any_peer", "call_remote", "reliable")
func _submit_profile(display_name: String, team_id: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1:
		return
	var safe_name := _clean_name(display_name)
	var safe_team := team_id if team_id in ALLOWED_TEAMS else ALLOWED_TEAMS[1]
	_register_profile(sender_id, safe_name, safe_team)

func _register_profile(peer_id: int, display_name: String, team_id: String) -> void:
	players[peer_id] = {"peer_id": peer_id, "display_name": display_name, "team_id": team_id}
	_broadcast_roster()

func _broadcast_roster() -> void:
	var snapshot: Array = []
	for peer_id in players:
		snapshot.append(players[peer_id].duplicate(true))
	if multiplayer.is_server():
		_receive_roster.rpc(snapshot)
		_apply_roster(snapshot)

@rpc("authority", "call_remote", "reliable")
func _receive_roster(snapshot: Array) -> void:
	_apply_roster(snapshot)

func _apply_roster(snapshot: Array) -> void:
	players.clear()
	for entry in snapshot:
		if entry is Dictionary and int(entry.get("peer_id", 0)) > 0:
			players[int(entry["peer_id"])] = entry.duplicate(true)
	roster_changed.emit(get_roster())

func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_send_roster_to_peer(peer_id)
		lobby_message_changed.emit("Player %d joined. Choose a team." % peer_id)

func _send_roster_to_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or peer_id <= 1:
		return
	var snapshot: Array = []
	for existing_peer_id in players:
		snapshot.append(players[existing_peer_id].duplicate(true))
	_receive_roster.rpc_id(peer_id, snapshot)

func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		players.erase(peer_id)
		_broadcast_roster()
		lobby_message_changed.emit("Player %d left the lobby." % peer_id)

func get_roster() -> Array:
	var result: Array = []
	for peer_id in players:
		result.append(players[peer_id].duplicate(true))
	return result

func _clean_name(value: String) -> String:
	var cleaned := value.strip_edges()
	if cleaned.is_empty():
		cleaned = "Player"
	return cleaned.left(MAX_NAME_LENGTH)
