extends CanvasLayer
class_name GSLMultiplayerLobbyUI

signal offline_match_requested

## Reusable host/join lobby overlay. Add beside GSLNetworkSession and GSLLobbyManager.
## Connects profiles only after a client has actually connected to the host.

@export var session_path: NodePath
@export var lobby_path: NodePath

var session: GSLNetworkSession
var lobby: GSLLobbyManager
var name_input: LineEdit
var address_input: LineEdit
var team_select: OptionButton
var roster_label: Label
var status_label: Label
var start_button: Button

func _ready() -> void:
	session = get_node_or_null(session_path) as GSLNetworkSession
	lobby = get_node_or_null(lobby_path) as GSLLobbyManager
	if session == null or lobby == null:
		push_error("GSLMultiplayerLobbyUI requires valid session_path and lobby_path.")
		return
	_build_ui()
	session.session_status_changed.connect(_set_status)
	lobby.lobby_message_changed.connect(_set_status)
	lobby.roster_changed.connect(_refresh_roster)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	_refresh_roster(lobby.get_roster())
	_set_status("Host a lobby or enter a host address to join.")

func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.035, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -300
	panel.offset_top = -235
	panel.offset_right = 300
	panel.offset_bottom = 235
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var heading := Label.new()
	heading.text = "GSL 27  |  MULTIPLAYER LOBBY"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("#D4AF37"))
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)

	name_input = LineEdit.new()
	name_input.placeholder_text = "Player name"
	name_input.text = "Player"
	column.add_child(name_input)

	team_select = OptionButton.new()
	team_select.add_item("PTA CITY", 0)
	team_select.add_item("CAPE HARBOR", 1)
	column.add_child(team_select)

	address_input = LineEdit.new()
	address_input.placeholder_text = "Host IP / address (for Join)"
	column.add_child(address_input)

	var actions := HBoxContainer.new()
	column.add_child(actions)
	var host_button := Button.new()
	host_button.text = "HOST"
	host_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_button.pressed.connect(_on_host_pressed)
	actions.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "JOIN"
	join_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_button.pressed.connect(_on_join_pressed)
	actions.add_child(join_button)

	var roster_title := Label.new()
	roster_title.text = "PLAYERS"
	roster_title.add_theme_color_override("font_color", Color("#D4AF37"))
	column.add_child(roster_title)

	roster_label = Label.new()
	roster_label.text = "No players connected."
	roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roster_label.custom_minimum_size.y = 82
	column.add_child(roster_label)

	status_label = Label.new()
	status_label.text = "Waiting..."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	start_button = Button.new()
	start_button.text = "START MATCH  (HOST)"
	start_button.disabled = true
	start_button.pressed.connect(_on_start_pressed)
	column.add_child(start_button)

	var offline_button := Button.new()
	offline_button.text = "PLAY OFFLINE"
	offline_button.pressed.connect(func() -> void: offline_match_requested.emit())
	column.add_child(offline_button)

func _on_host_pressed() -> void:
	var result := session.host_game(27015)
	if result == OK:
		lobby.set_local_profile(name_input.text, _selected_team_id())
		_set_status("Lobby hosted. Share your IP address with the other players.")

func _on_join_pressed() -> void:
	var address := address_input.text.strip_edges()
	if address.is_empty():
		_set_status("Enter the host IP address first.")
		return
	var result := session.join_game(address, 27015)
	if result != OK:
		_set_status("Could not begin connection. Check the address and try again.")

func _on_connected_to_server() -> void:
	lobby.set_local_profile(name_input.text, _selected_team_id())
	_set_status("Connected. Your lobby profile was sent to the host.")

func _on_start_pressed() -> void:
	lobby.request_start_match()

func _selected_team_id() -> String:
	return "CAPE_HARBOR" if team_select.selected == 1 else "PTA_CITY"

func _refresh_roster(players: Array) -> void:
	if not is_instance_valid(roster_label):
		return
	if players.is_empty():
		roster_label.text = "No players connected."
	else:
		var lines: PackedStringArray = []
		for player in players:
			if player is Dictionary:
				lines.append("%s  —  %s" % [str(player.get("display_name", "Player")), str(player.get("team_id", "PTA_CITY"))])
		roster_label.text = "\n".join(lines)
	start_button.disabled = not session.is_host() or players.size() < 2

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
