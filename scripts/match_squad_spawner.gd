extends Node3D
class_name MatchSquadSpawner

## Builds a lightweight eleven-player squad from the fictional starter database.
## Attach this node beneath the match root and call spawn_match() after the pitch
## and ball have been created.

@export var ball_path: NodePath
@export var player_height := 1.8
@export var player_radius := 0.38
@export var user_player_index := 9
@export var create_debug_labels := false

var spawned_players: Array[Footballer] = []

func spawn_match(home_team_id: String = "PTA_CITY", away_team_id: String = "CAPE_HARBOR") -> Dictionary:
	clear_squads()
	var home := _spawn_team(home_team_id, 1, true)
	var away := _spawn_team(away_team_id, -1, false)
	return {"home": home, "away": away}

func clear_squads() -> void:
	for player in spawned_players:
		if is_instance_valid(player):
			player.queue_free()
	spawned_players.clear()

func _spawn_team(team_id: String, direction: int, is_home: bool) -> Array[Footballer]:
	var team := TeamDatabase.get_team(team_id)
	if team.is_empty():
		push_warning("MatchSquadSpawner: unknown team id: " + team_id)
		return []

	var players: Array = team.get("players", [])
	var formation := String(team.get("formation", "4-3-3"))
	var slots := FormationManager.get_positions(formation, direction)
	var result: Array[Footballer] = []
	var team_color: Color = team.get("primary", Color.WHITE)
	var ball := get_node_or_null(ball_path) as RigidBody3D

	for index in range(mini(players.size(), slots.size())):
		var player_data: Dictionary = players[index]
		var slot: Dictionary = slots[index]
		var footballer := Footballer.new()
		footballer.name = "%s_%02d" % [team_id, index + 1]
		footballer.player_name = String(player_data.get("name", "Player"))
		footballer.team_id = team_id
		footballer.shirt_number = int(player_data.get("number", index + 1))
		footballer.player_role = String(player_data.get("role", "CM"))
		footballer.home_position = slot["position"]
		# Footballer nodes are children of this spawner, so the ball is two levels up.\n\t\tfootballer.ball_path = NodePath("../../Ball") if not ball_path.is_empty() else NodePath()
		footballer.is_user_controlled = is_home and index == clampi(user_player_index, 0, players.size() - 1)

		var collision := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = player_radius
		capsule.height = player_height
		collision.shape = capsule
		collision.position.y = player_height * 0.5
		footballer.add_child(collision)

		var visual := MeshInstance3D.new()
		var capsule_mesh := CapsuleMesh.new()
		capsule_mesh.radius = player_radius
		capsule_mesh.height = player_height
		visual.mesh = capsule_mesh
		visual.position.y = player_height * 0.5
		var material := StandardMaterial3D.new()
		material.albedo_color = team_color
		material.roughness = 0.78
		visual.material_override = material
		footballer.add_child(visual)

		footballer.position = slot["position"]
		add_child(footballer)
		footballer.add_to_group("footballers")
		footballer.add_to_group("team_" + team_id.to_lower())
		spawned_players.append(footballer)
		result.append(footballer)

	return result

func get_user_player() -> Footballer:
	for player in spawned_players:
		if player.is_user_controlled:
			return player
	return null

func get_team_players(team_id: String) -> Array[Footballer]:
	var result: Array[Footballer] = []
	for player in spawned_players:
		if player.team_id == team_id:
			result.append(player)
	return result
