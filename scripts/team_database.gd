extends RefCounted
class_name TeamDatabase

# Fictional starter data. Licensed club names, badges and player likenesses
# can be added when the project has the required permissions.
const TEAMS := {
	"PTA_CITY": {
		"name": "Pretoria City",
		"short_name": "PTC",
		"primary": Color("#D4AF37"),
		"secondary": Color("#101014"),
		"formation": "4-3-3",
		"players": [
			{"name": "K. Mokoena", "number": 1, "role": "GK", "pace": 48, "shooting": 12, "passing": 55, "defending": 20, "overall": 64},
			{"name": "T. Ndlovu", "number": 2, "role": "RB", "pace": 76, "shooting": 38, "passing": 66, "defending": 65, "overall": 67},
			{"name": "S. Dlamini", "number": 4, "role": "CB", "pace": 61, "shooting": 25, "passing": 59, "defending": 73, "overall": 68},
			{"name": "B. Khumalo", "number": 5, "role": "CB", "pace": 63, "shooting": 28, "passing": 61, "defending": 75, "overall": 70},
			{"name": "L. Maseko", "number": 3, "role": "LB", "pace": 75, "shooting": 35, "passing": 68, "defending": 66, "overall": 67},
			{"name": "A. Zulu", "number": 6, "role": "CM", "pace": 69, "shooting": 55, "passing": 76, "defending": 65, "overall": 71},
			{"name": "P. Molefe", "number": 8, "role": "CM", "pace": 72, "shooting": 62, "passing": 73, "defending": 61, "overall": 70},
			{"name": "N. Mokoena", "number": 10, "role": "CAM", "pace": 78, "shooting": 74, "passing": 79, "defending": 38, "overall": 75},
			{"name": "R. Sithole", "number": 7, "role": "RW", "pace": 86, "shooting": 72, "passing": 68, "defending": 34, "overall": 73},
			{"name": "K. Nkosi", "number": 9, "role": "ST", "pace": 80, "shooting": 79, "passing": 57, "defending": 25, "overall": 74},
			{"name": "M. Mthembu", "number": 11, "role": "LW", "pace": 88, "shooting": 70, "passing": 66, "defending": 30, "overall": 72}
		]
	},
	"CAPE_HARBOR": {
		"name": "Cape Harbor FC",
		"short_name": "CHF",
		"primary": Color("#00A6A6"),
		"secondary": Color("#F5F5F7"),
		"formation": "4-2-3-1",
		"players": [
			{"name": "D. Jacobs", "number": 1, "role": "GK", "pace": 45, "shooting": 10, "passing": 54, "defending": 22, "overall": 63},
			{"name": "E. Petersen", "number": 2, "role": "RB", "pace": 73, "shooting": 40, "passing": 65, "defending": 67, "overall": 67},
			{"name": "J. Adams", "number": 4, "role": "CB", "pace": 59, "shooting": 24, "passing": 58, "defending": 74, "overall": 68},
			{"name": "C. Daniels", "number": 5, "role": "CB", "pace": 62, "shooting": 26, "passing": 60, "defending": 72, "overall": 68},
			{"name": "A. Williams", "number": 3, "role": "LB", "pace": 74, "shooting": 36, "passing": 67, "defending": 65, "overall": 67},
			{"name": "S. Fortuin", "number": 6, "role": "CDM", "pace": 65, "shooting": 43, "passing": 69, "defending": 72, "overall": 69},
			{"name": "M. September", "number": 8, "role": "CM", "pace": 70, "shooting": 58, "passing": 75, "defending": 62, "overall": 70},
			{"name": "L. October", "number": 10, "role": "CAM", "pace": 76, "shooting": 71, "passing": 77, "defending": 40, "overall": 73},
			{"name": "T. February", "number": 7, "role": "RW", "pace": 83, "shooting": 69, "passing": 67, "defending": 35, "overall": 71},
			{"name": "R. April", "number": 9, "role": "ST", "pace": 78, "shooting": 76, "passing": 55, "defending": 26, "overall": 72},
			{"name": "B. June", "number": 11, "role": "LW", "pace": 85, "shooting": 68, "passing": 65, "defending": 32, "overall": 71}
		]
	}
}

static func get_team(team_id: String) -> Dictionary:
	return TEAMS.get(team_id, {}).duplicate(true)

static func get_team_ids() -> Array:
	return TEAMS.keys()

static func get_starting_eleven(team_id: String) -> Array:
	var team: Dictionary = get_team(team_id)
	return team.get("players", []).duplicate(true)
