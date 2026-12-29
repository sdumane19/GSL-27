extends RefCounted
class_name FormationManager

const FORMATIONS := {
	"4-3-3": [
		{"role": "GK", "x": 0.0, "z": 20.5},
		{"role": "RB", "x": 9.0, "z": 13.0},
		{"role": "CB", "x": 3.0, "z": 16.0},
		{"role": "CB", "x": -3.0, "z": 16.0},
		{"role": "LB", "x": -9.0, "z": 13.0},
		{"role": "CM", "x": 7.0, "z": 5.0},
		{"role": "CM", "x": 0.0, "z": 7.0},
		{"role": "CAM", "x": -7.0, "z": 5.0},
		{"role": "RW", "x": 10.0, "z": -5.0},
		{"role": "ST", "x": 0.0, "z": -10.0},
		{"role": "LW", "x": -10.0, "z": -5.0}
	],
	"4-2-3-1": [
		{"role": "GK", "x": 0.0, "z": 20.5},
		{"role": "RB", "x": 9.0, "z": 13.0},
		{"role": "CB", "x": 3.0, "z": 16.0},
		{"role": "CB", "x": -3.0, "z": 16.0},
		{"role": "LB", "x": -9.0, "z": 13.0},
		{"role": "CDM", "x": 5.0, "z": 8.0},
		{"role": "CM", "x": -5.0, "z": 8.0},
		{"role": "RW", "x": 10.0, "z": -2.0},
		{"role": "CAM", "x": 0.0, "z": -3.0},
		{"role": "LW", "x": -10.0, "z": -2.0},
		{"role": "ST", "x": 0.0, "z": -11.0}
	]
}

static func get_positions(formation: String, team_direction: int = 1) -> Array:
	var selected: Array = FORMATIONS.get(formation, FORMATIONS["4-3-3"])
	var positions: Array = []
	for slot in selected:
		positions.append({
			"role": slot["role"],
			"position": Vector3(float(slot["x"]), 0.95, float(slot["z"]) * float(team_direction))
		})
	return positions

static func get_supported_formations() -> Array:
	return FORMATIONS.keys()
