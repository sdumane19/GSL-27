extends Node3D

const FIELD_WIDTH := 30.0
const FIELD_LENGTH := 48.0
const HOME_TEAM := "PTA_CITY"
const AWAY_TEAM := "CAPE_HARBOR"

var active_camera: Camera3D
var hud: Label
var match_status_label: Label
var matchday: MatchdayController
var squad_spawner: MatchSquadSpawner
var input_controller: MatchInputController
var network_session: GSLNetworkSession
var lobby_manager: GSLLobbyManager
var ownership_manager: GSLPlayerOwnershipManager
var match_replication: GSLMatchReplication
var network_input_bridge: GSLNetworkInputBridge
var lobby_ui: GSLMultiplayerLobbyUI
var online_match_requested := false

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_pitch()
	_build_ball()
	_build_goals()
	_build_match_systems()
	_build_camera()
	_build_hud()
	_build_multiplayer_systems()
	# Wait for Offline Play or the host's synchronized online start.

func _process(delta: float) -> void:
	var tracked := _get_tracked_player()
	if is_instance_valid(tracked) and is_instance_valid(active_camera):
		var target := tracked.global_position + Vector3(0.0, 1.0, 0.0)
		var desired := tracked.global_position + Vector3(0.0, 11.0, 13.0)
		active_camera.global_position = active_camera.global_position.lerp(desired, minf(1.0, delta * 4.0))
		active_camera.look_at(target, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if not matchday.match_started:
		return
	var online := network_session != null and network_session.is_host()
	var in_online_session := multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	if in_online_session and not multiplayer.is_server():
		return
	if event.is_action_pressed("match_pause"):
		if in_online_session:
			var action := "resume" if not matchday.match_manager.is_running else "pause"
			lobby_manager.broadcast_match_control(action)
		elif matchday.match_manager.is_running:
			matchday.pause_match()
		else:
			matchday.start_match()
	elif event.is_action_pressed("match_reset"):
		if in_online_session:
			lobby_manager.broadcast_match_control("reset")
		else:
			matchday.reset_match()
			matchday.start_match()

func _on_match_control_received(action: String) -> void:
	match action:
		"pause":
			matchday.pause_match()
		"resume":
			matchday.start_match()
		"reset":
			matchday.reset_match()
			matchday.start_match()

func _setup_input() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_forward", KEY_UP)
	_add_key("move_back", KEY_S)
	_add_key("move_back", KEY_DOWN)
	_add_key("move_left", KEY_A)
	_add_key("move_left", KEY_LEFT)
	_add_key("move_right", KEY_D)
	_add_key("move_right", KEY_RIGHT)
	_add_key("sprint", KEY_SHIFT)
	_add_key("switch_player", KEY_Q)
	_add_key("pass_ball", KEY_E)
	_add_key("shoot_ball", KEY_SPACE)
	_add_key("match_pause", KEY_P)
	_add_key("match_reset", KEY_R)

func _add_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0A0A0C")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.76, 0.82)
	environment.ambient_light_energy = 0.75
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -25.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _build_pitch() -> void:
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(FIELD_WIDTH + 12.0, 0.2, FIELD_LENGTH + 12.0)
	ground.mesh = ground_mesh
	ground.position.y = -0.18
	ground.material_override = _material(Color("#18351F"))
	add_child(ground)

	var floor_body := StaticBody3D.new()
	floor_body.name = "PitchCollision"
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(FIELD_WIDTH + 12.0, 0.2, FIELD_LENGTH + 12.0)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.1
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	for stripe_index in range(10):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(FIELD_WIDTH, 0.025, FIELD_LENGTH / 10.0)
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(0.0, -0.045, -FIELD_LENGTH / 2.0 + (stripe_index + 0.5) * FIELD_LENGTH / 10.0)
		stripe.material_override = _material(Color("#26743B") if stripe_index % 2 == 0 else Color("#226A35"))
		add_child(stripe)

	var white := _material(Color("#E9E9DF"))
	_add_line(Vector3(-15, 0.0, -24), Vector3(15, 0.0, -24), white)
	_add_line(Vector3(-15, 0.0, 24), Vector3(15, 0.0, 24), white)
	_add_line(Vector3(-15, 0.0, -24), Vector3(-15, 0.0, 24), white)
	_add_line(Vector3(15, 0.0, -24), Vector3(15, 0.0, 24), white)
	_add_line(Vector3(-15, 0.0, 0), Vector3(15, 0.0, 0), white)
	var center_circle := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 4.85
	ring.outer_radius = 4.95
	center_circle.mesh = ring
	center_circle.rotation_degrees.x = 90.0
	center_circle.position.y = 0.015
	center_circle.material_override = white
	add_child(center_circle)
	_add_line(Vector3(-7, 0.0, -24), Vector3(7, 0.0, -24), white)
	_add_line(Vector3(-7, 0.0, 24), Vector3(7, 0.0, 24), white)
	_add_line(Vector3(-7, 0.0, -24), Vector3(-7, 0.0, -17), white)
	_add_line(Vector3(7, 0.0, -24), Vector3(7, 0.0, -17), white)
	_add_line(Vector3(-7, 0.0, 24), Vector3(-7, 0.0, 17), white)
	_add_line(Vector3(7, 0.0, 24), Vector3(7, 0.0, 17), white)

func _add_line(start: Vector3, finish: Vector3, material: Material) -> void:
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var length := start.distance_to(finish)
	mesh.size = Vector3(length, 0.035, 0.075) if absf(start.x - finish.x) > 0.01 else Vector3(0.075, 0.035, length)
	line.mesh = mesh
	line.material_override = material
	line.position = (start + finish) * 0.5
	add_child(line)

func _build_ball() -> void:
	var ball := RigidBody3D.new()
	ball.name = "Ball"
	ball.position = Vector3(0.0, 0.55, 0.0)
	ball.mass = 0.43
	ball.linear_damp = 0.3
	ball.angular_damp = 0.25
	ball.add_to_group("football")
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.32
	collision.shape = shape
	ball.add_child(collision)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64
	visual.mesh = sphere
	visual.material_override = _material(Color("#F4F3E9"))
	ball.add_child(visual)
	add_child(ball)

func _build_goals() -> void:
	_create_goal("HomeGoal", 24.3, HOME_TEAM)
	_create_goal("AwayGoal", -24.3, AWAY_TEAM)

func _create_goal(node_name: String, z_position: float, defending_team: String) -> void:
	var goal := GoalDetector.new()
	goal.name = node_name
	goal.defending_team_id = defending_team
	goal.position.z = z_position
	var sensor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.4, 2.5, 1.2)
	sensor_shape.shape = box
	sensor_shape.position.y = 1.15
	goal.add_child(sensor_shape)
	add_child(goal)

	var frame_material := _material(Color("#F1F1E8"))
	for post_x in [-3.6, 3.6]:
		_add_goal_box(Vector3(0.16, 2.3, 0.16), Vector3(post_x, 1.15, z_position), frame_material)
	_add_goal_box(Vector3(7.2, 0.16, 0.16), Vector3(0.0, 2.3, z_position), frame_material)

func _add_goal_box(size: Vector3, location: Vector3, material: Material) -> void:
	var post := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	post.mesh = mesh
	post.position = location
	post.material_override = material
	add_child(post)

func _build_match_systems() -> void:
	squad_spawner = MatchSquadSpawner.new()
	squad_spawner.name = "SquadSpawner"
	squad_spawner.ball_path = NodePath("../Ball")
	add_child(squad_spawner)

	var ball_system := BallController.new()
	ball_system.name = "BallController"
	ball_system.ball_path = NodePath("../Ball")
	add_child(ball_system)

	var manager := MatchManager.new()
	manager.name = "MatchManager"
	manager.match_duration_seconds = 480.0
	add_child(manager)

	matchday = MatchdayController.new()
	matchday.name = "MatchdayController"
	matchday.squad_spawner_path = NodePath("../SquadSpawner")
	matchday.match_manager_path = NodePath("../MatchManager")
	matchday.ball_controller_path = NodePath("../BallController")
	matchday.home_goal_path = NodePath("../HomeGoal")
	matchday.away_goal_path = NodePath("../AwayGoal")
	matchday.home_team_id = HOME_TEAM
	matchday.away_team_id = AWAY_TEAM
	add_child(matchday)

	input_controller = MatchInputController.new()
	input_controller.name = "MatchInputController"
	input_controller.squad_spawner_path = NodePath("../SquadSpawner")
	input_controller.ball_controller_path = NodePath("../BallController")
	add_child(input_controller)

func _build_multiplayer_systems() -> void:
	network_session = GSLNetworkSession.new()
	network_session.name = "NetworkSession"
	add_child(network_session)
	network_session.session_status_changed.connect(_on_network_status_changed)

	lobby_manager = GSLLobbyManager.new()
	lobby_manager.name = "LobbyManager"
	add_child(lobby_manager)
	lobby_manager.match_start_requested.connect(_on_online_match_start_requested)
	lobby_manager.match_control_received.connect(_on_match_control_received)

	ownership_manager = GSLPlayerOwnershipManager.new()
	ownership_manager.name = "PlayerOwnershipManager"
	add_child(ownership_manager)
	ownership_manager.ownership_ready.connect(_on_ownership_ready)
	ownership_manager.ownership_sync_timed_out.connect(_on_ownership_sync_timed_out)

	match_replication = GSLMatchReplication.new()
	match_replication.name = "MatchReplication"
	match_replication.ball_path = NodePath("../Ball")
	match_replication.match_manager_path = NodePath("../MatchManager")
	add_child(match_replication)
	match_replication.replication_health_changed.connect(_on_replication_health_changed)

	network_input_bridge = GSLNetworkInputBridge.new()
	network_input_bridge.name = "NetworkInputBridge"
	network_input_bridge.ownership_manager_path = NodePath("../PlayerOwnershipManager")
	network_input_bridge.ball_controller_path = NodePath("../BallController")
	add_child(network_input_bridge)

	lobby_ui = GSLMultiplayerLobbyUI.new()
	lobby_ui.name = "MultiplayerLobbyUI"
	lobby_ui.session_path = NodePath("../NetworkSession")
	lobby_ui.lobby_path = NodePath("../LobbyManager")
	add_child(lobby_ui)
	lobby_ui.offline_match_requested.connect(_on_offline_match_requested)



func _on_replication_health_changed(healthy: bool, message: String) -> void:
	if not is_instance_valid(match_status_label):
		return
	match_status_label.text = message
	if healthy:
		match_status_label.add_theme_color_override("font_color", Color("#00E676"))
	else:
		match_status_label.add_theme_color_override("font_color", Color("#FF1744"))

func _on_network_status_changed(message: String) -> void:
	if message != "Host disconnected.":
		return
	if not matchday.match_started:
		if is_instance_valid(match_status_label):
			match_status_label.text = "HOST LEFT  |  Return to the lobby and reconnect."
		return
	var previously_owned: Footballer
	if is_instance_valid(ownership_manager):
		# Capture the local peer's assigned footballer before NetworkSession switches offline.
		previously_owned = ownership_manager.get_local_owned_player()
	matchday.pause_match()
	for node in get_tree().get_nodes_in_group("footballers"):
		if node is Footballer:
			node.network_input_enabled = false
			node.network_input_vector = Vector2.ZERO
			node.network_sprinting = false
			node.is_user_controlled = false
	if is_instance_valid(input_controller):
		if is_instance_valid(previously_owned):
			input_controller.active_player = previously_owned
		else:
			input_controller.active_player = squad_spawner.get_user_player()
		if is_instance_valid(input_controller.active_player):
			input_controller.active_player.is_user_controlled = true
		input_controller.set_physics_process(true)
	if is_instance_valid(match_status_label):
		match_status_label.text = "HOST LEFT  |  Match paused. Press P to continue offline."

func _on_offline_match_requested() -> void:
	if network_session != null:
		network_session.close_session()
	if is_instance_valid(input_controller):
		input_controller.set_physics_process(true)
	matchday.start_match()
	if is_instance_valid(lobby_ui):
		lobby_ui.queue_free()

func _on_online_match_start_requested() -> void:
	if network_session == null or online_match_requested:
		return
	if not network_session.is_host():
		# Clients only receive this event after the host has received all ownership acknowledgements.
		_start_online_match_locally()
		return
	online_match_requested = true
	ownership_manager.assign_match_owners(lobby_manager.get_roster())

func _on_ownership_sync_timed_out(peer_ids: Array) -> void:
	var peer_names := PackedStringArray()
	for peer_id in peer_ids:
		peer_names.append(str(peer_id))
	if is_instance_valid(match_status_label):
		match_status_label.text = "SYNC TIMEOUT  |  Waiting for players: %s" % ", ".join(peer_names)
		match_status_label.add_theme_color_override("font_color", Color("#FF1744"))

func _on_ownership_ready() -> void:
	if network_session == null or not network_session.is_host() or not online_match_requested:
		return
	lobby_manager.broadcast_match_start()
	_start_online_match_locally()

func _start_online_match_locally() -> void:
	if is_instance_valid(input_controller):
		input_controller.set_physics_process(false)
	matchday.start_match()
	if is_instance_valid(lobby_ui):
		lobby_ui.queue_free()

func _build_camera() -> void:
	active_camera = Camera3D.new()
	active_camera.name = "MatchCamera"
	active_camera.fov = 62.0
	active_camera.position = Vector3(0.0, 12.0, 14.0)
	active_camera.current = true
	add_child(active_camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(700, 92)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "GSL 27  |  MATCHDAY"
	title.add_theme_color_override("font_color", Color("#D4AF37"))
	title.add_theme_font_size_override("font_size", 17)
	column.add_child(title)
	var score := Label.new()
	score.name = "Score"
	score.add_theme_font_size_override("font_size", 21)
	column.add_child(score)
	var clock := Label.new()
	clock.name = "Clock"
	column.add_child(clock)
	var status := Label.new()
	status.name = "Status"
	status.text = "LIVE  |  WASD MOVE  •  SHIFT SPRINT  •  Q SWITCH  •  E PASS  •  SPACE SHOOT  •  P PAUSE  •  R RESET"
	match_status_label = status
	status.add_theme_font_size_override("font_size", 12)
	column.add_child(status)
	var updater := MatchHudUpdater.new()
	updater.name = "HudUpdater"
	updater.score_label = score
	updater.clock_label = clock
	updater.status_label = status
	updater.match_manager = get_node("MatchManager") as MatchManager
	add_child(updater)

func _get_tracked_player() -> Footballer:
	if is_instance_valid(input_controller) and is_instance_valid(input_controller.active_player):
		return input_controller.active_player
	if is_instance_valid(squad_spawner):
		return squad_spawner.get_user_player()
	return null

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.85
	return result


class MatchHudUpdater:
	extends Node
	var score_label: Label
	var clock_label: Label
	var status_label: Label
	var match_manager: MatchManager

	func _ready() -> void:
		if is_instance_valid(match_manager):
			match_manager.score_changed.connect(_on_score)
			match_manager.clock_updated.connect(_on_clock)
			match_manager.goal_scored.connect(_on_goal)
			match_manager.match_finished.connect(_on_finished)
			_on_score(match_manager.home_score, match_manager.away_score)
			_on_clock(match_manager.seconds_remaining)

	func _on_score(home: int, away: int) -> void:
		if is_instance_valid(score_label):
			score_label.text = "PTA CITY     %d  -  %d     CAPE HARBOR" % [home, away]

	func _on_clock(seconds: float) -> void:
		if is_instance_valid(clock_label):
			clock_label.text = "MATCH CLOCK  %s" % MatchManager.format_clock(seconds)

	func _on_goal(team_id: String, scorer: String) -> void:
		if is_instance_valid(status_label):
			status_label.text = "GOAL!  %s  •  %s" % [team_id, scorer]

	func _on_finished(_home: int, _away: int) -> void:
		if is_instance_valid(status_label):
			status_label.text = "FULL TIME  |  Press R to restart"
