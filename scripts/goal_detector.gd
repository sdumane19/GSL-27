extends Area3D
class_name GoalDetector

signal goal_crossed(team_id: String)

@export var defending_team_id := "PTA_CITY"
@export var ball_group := "football"

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(ball_group):
		goal_crossed.emit(defending_team_id)
