extends Node
class_name MatchManager

signal clock_updated(seconds_remaining: float)
signal score_changed(home_score: int, away_score: int)
signal goal_scored(team_id: String, scorer_name: String)
signal match_finished(home_score: int, away_score: int)

@export_range(60.0, 1800.0, 30.0) var match_duration_seconds := 480.0
@export var clock_scale := 1.0

var seconds_remaining := 480.0
var home_score := 0
var away_score := 0
var is_running := false
var is_finished := false
var home_team_id := "PTA_CITY"
var away_team_id := "CAPE_HARBOR"

func _ready() -> void:
	seconds_remaining = match_duration_seconds

func start_match() -> void:
	if is_finished:
		reset_match()
	is_running = true

func pause_match() -> void:
	is_running = false

func reset_match() -> void:
	seconds_remaining = match_duration_seconds
	home_score = 0
	away_score = 0
	is_finished = false
	is_running = false
	score_changed.emit(home_score, away_score)
	clock_updated.emit(seconds_remaining)

func register_goal(team_id: String, scorer_name: String = "Unknown") -> void:
	if is_finished:
		return
	if team_id == home_team_id:
		home_score += 1
	elif team_id == away_team_id:
		away_score += 1
	else:
		push_warning("Goal ignored: unknown team ID %s" % team_id)
		return
	score_changed.emit(home_score, away_score)
	goal_scored.emit(team_id, scorer_name)

func _process(delta: float) -> void:
	if not is_running or is_finished:
		return
	seconds_remaining = maxf(0.0, seconds_remaining - delta * clock_scale)
	clock_updated.emit(seconds_remaining)
	if is_zero_approx(seconds_remaining):
		is_running = false
		is_finished = true
		match_finished.emit(home_score, away_score)

static func format_clock(seconds: float) -> String:
	var total_seconds := maxi(0, int(ceil(seconds)))
	var minutes := total_seconds / 60
	var remainder := total_seconds % 60
	return "%02d:%02d" % [minutes, remainder]
