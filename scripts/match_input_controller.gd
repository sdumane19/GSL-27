extends Node
class_name MatchInputController

## Lightweight keyboard input bridge for the first playable match prototype.
## Assign the MatchSquadSpawner, BallController and target goal direction in Inspector.

@export var squad_spawner_path: NodePath
@export var ball_controller_path: NodePath
@export var opponent_goal_position := Vector3(0.0, 0.0, -25.0)
@export var pass_target_distance := 9.0
@export var switch_radius := 18.0

var squad_spawner: MatchSquadSpawner
var ball_controller: BallController
var active_player: Footballer

func _ready() -> void:
	squad_spawner = get_node_or_null(squad_spawner_path) as MatchSquadSpawner
	ball_controller = get_node_or_null(ball_controller_path) as BallController
	if squad_spawner == null:
		push_error("MatchInputController: assign a MatchSquadSpawner.")
		return
	if ball_controller == null:
		push_error("MatchInputController: assign a BallController.")
		return
	active_player = squad_spawner.get_user_player()
	_ensure_input_actions()

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(active_player) or squad_spawner == null:
		return
	if Input.is_action_just_pressed("switch_player"):
		switch_to_nearest_player()
	if Input.is_action_just_pressed("pass_ball"):
		_try_pass()
	if Input.is_action_just_pressed("shoot_ball"):
		_try_shoot()

func switch_to_nearest_player() -> void:
	var ball := ball_controller.ball
	if not is_instance_valid(ball):
		return
	var candidates := squad_spawner.get_team_players(active_player.team_id if is_instance_valid(active_player) else "PTA_CITY")
	var best_player: Footballer
	var best_distance := switch_radius
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate == active_player:
			continue
		var distance := candidate.global_position.distance_to(ball.global_position)
		if distance < best_distance:
			best_distance = distance
			best_player = candidate
	if best_player != null:
		if is_instance_valid(active_player):
			active_player.is_user_controlled = false
		active_player = best_player
		active_player.is_user_controlled = true

func _try_pass() -> void:
	if not is_instance_valid(active_player) or not ball_controller.can_control(active_player):
		return
	var teammates := squad_spawner.get_team_players(active_player.team_id)
	var best_target: Footballer
	var best_distance := INF
	var forward := -1.0 if active_player.team_id == "PTA_CITY" else 1.0
	for teammate in teammates:
		if not is_instance_valid(teammate) or teammate == active_player:
			continue
		var offset := teammate.global_position - active_player.global_position
		if offset.z * forward < -1.0:
			continue
		var distance := offset.length()
		if distance < best_distance and distance <= pass_target_distance * 2.5:
			best_distance = distance
			best_target = teammate
	if best_target != null:
		ball_controller.pass_ball(active_player, best_target, active_player.team_id, active_player.player_name)

func _try_shoot() -> void:
	if not is_instance_valid(active_player):
		return
	var target := opponent_goal_position
	if active_player.team_id != "PTA_CITY":
		target.z = -target.z
	ball_controller.shoot_ball(active_player, target, active_player.team_id, active_player.player_name)

func _ensure_input_actions() -> void:
	_add_key_action("switch_player", KEY_Q)
	_add_key_action("pass_ball", KEY_E)
	_add_key_action("shoot_ball", KEY_SPACE)

func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	var already_bound := false
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			already_bound = true
			break
	if not already_bound:
		InputMap.action_add_event(action_name, event)
