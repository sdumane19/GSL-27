extends Node
class_name GSLNetworkSession

## Lightweight connection manager for the future GSL 27 multiplayer mode.
## Add this node to the match scene before wiring lobby and match replication.

signal session_status_changed(message: String)
signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)

@export_range(1, 32, 1) var max_players := 8

var enet_peer: ENetMultiplayerPeer

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int = 27015) -> Error:
	if max_players < 2:
		max_players = 2
	close_session()
	enet_peer = ENetMultiplayerPeer.new()
	var result := enet_peer.create_server(port, max_players - 1)
	if result != OK:
		enet_peer = null
		session_status_changed.emit("Could not create multiplayer session.")
		return result
	multiplayer.multiplayer_peer = enet_peer
	session_status_changed.emit("Host session ready. Waiting for players.")
	return OK

func join_game(address: String, port: int = 27015) -> Error:
	if address.strip_edges().is_empty():
		return ERR_INVALID_PARAMETER
	close_session()
	enet_peer = ENetMultiplayerPeer.new()
	var result := enet_peer.create_client(address.strip_edges(), port)
	if result != OK:
		enet_peer = null
		session_status_changed.emit("Could not start connection.")
		return result
	multiplayer.multiplayer_peer = enet_peer
	session_status_changed.emit("Connecting to host...")
	return OK

func close_session() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	enet_peer = null
	session_status_changed.emit("Multiplayer session closed.")

func is_host() -> bool:
	return multiplayer.is_server() and multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)

func _on_peer_connected(peer_id: int) -> void:
	player_connected.emit(peer_id)
	session_status_changed.emit("Player connected: %d" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	player_disconnected.emit(peer_id)
	session_status_changed.emit("Player disconnected: %d" % peer_id)

func _on_connected_to_server() -> void:
	session_status_changed.emit("Connected to GSL 27 host.")

func _on_connection_failed() -> void:
	session_status_changed.emit("Connection failed.")
	close_session()

func _on_server_disconnected() -> void:
	session_status_changed.emit("Host disconnected.")
	close_session()
