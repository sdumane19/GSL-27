extends Node
class_name MatchdayController

## Connects the match clock, score display, goal sensors and squad spawner.
## Add this node to the match scene and assign the exported NodePaths in Inspector.

@export var squad_spawner_path: NodePath
@export var match_manager_path: NodePath
@export var ball_controller_path: NodePath
@export var home_goal_path: NodePath
@export var away_goal_path: NodePath
@export var clock_label_path: NodePath
@export var score_label_path: NodePath
@export var status_label_path: NodePath
@export var home_team_id := "PTA_CITY"
@export var away_team_id := "CAPE_HARBOR"
@export var auto_start := false

var squad_spawner: MatchSquadSpawner
var match_manager: MatchManager
var ball_controller: BallController
var clock_label: Label
var score_label: Label
var status_label: Label
var match_started := false

func _ready() -> void:
	squad_spawner = get_node_or_null(squad_spawner_path) as MatchSquadSpawner
	match_manager = get_node_or_null(match_manager_path) as MatchManager
	ball_controller = get_node_or_null(ball_controller_path) as BallController
	clock_label = get_node_or_null(clock_label_path) as Label
	score_label = get_node_or_null(score_label_path) as Label
	status_label = get_node_or_null(status_label_path) as Label

	if match_manager == null:
		push_error("MatchdayController: assign a MatchManager node.")
		return

	match_manager.home_team_id = home_team_id
	match_manager.away_team_id = away_team_id
	match_manager.score_changed.connect(_on_score_changed)
	match_manager.clock_updated.connect(_on_clock_updated)
	match_manager.goal_scored.connect(_on_goal_scored)
	match_manager.match_finished.connect(_on_match_finished)

	_connect_goal_sensor(home_goal_path, home_team_id)
	_connect_goal_sensor(away_goal_path, away_team_id)

	if squad_spawner != null:
		squad_spawner.spawn_match(home_team_id, away_team_id)
	_refresh_display()
	if status_label != null:
		status_label.text = "READY"
	if auto_start:
		start_match()

func start_match() -> void:
	if match_manager == null:
		return
	match_started = true
	match_manager.start_match()
	if status_label != null:
		status_label.text = "LIVE"

func pause_match() -> void:
	if match_manager == null:
		return
	match_manager.pause_match()
	if status_label != null:
		status_label.text = "PAUSED"

func reset_match() -> void:
	if match_manager == null:
		return
	match_manager.reset_match()
	match_started = false
	if status_label != null:
		status_label.text = "READY"
	_refresh_display()

func _connect_goal_sensor(path: NodePath, defending_team_id: String) -> void:
	var sensor := get_node_or_null(path) as GoalDetector
	if sensor == null:
		return
	if not sensor.goal_crossed.is_connected(_on_goal_crossed):
		sensor.goal_crossed.connect(_on_goal_crossed.bind(defending_team_id))

func _on_goal_crossed(defending_team_id: String) -> void:
	if not match_started or match_manager == null:
		return
	var scoring_team := away_team_id if defending_team_id == home_team_id else home_team_id
	var scorer := "Unknown"
	if ball_controller != null and ball_controller.last_touch_team == scoring_team:
		scorer = ball_controller.last_touch_player
	match_manager.register_goal(scoring_team, scorer)
	if status_label != null:
		status_label.text = "GOAL!"

func _on_score_changed(home_score: int, away_score: int) -> void:
	if score_label != null:
		score_label.text = "%s  %d - %d  %s" % [home_team_id, home_score, away_score, away_team_id]

func _on_clock_updated(seconds_remaining: float) -> void:
	if clock_label != null:
		clock_label.text = MatchManager.format_clock(seconds_remaining)

func _on_goal_scored(team_id: String, scorer_name: String) -> void:
	if status_label != null:
		status_label.text = "GOAL - %s (%s)" % [scorer_name, team_id]

func _on_match_finished(home_score: int, away_score: int) -> void:
	match_started = false
	if status_label != null:
		status_label.text = "FULL TIME"

func _refresh_display() -> void:
	if match_manager == null:
		return
	_on_score_changed(match_manager.home_score, match_manager.away_score)
	_on_clock_updated(match_manager.seconds_remaining)
