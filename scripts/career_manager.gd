extends Node
class_name CareerManager

signal career_updated
signal transfer_completed(player_id: String, from_team: String, to_team: String)

var career: Dictionary = {}

func start_new_career(manager_name: String, club_id: String = "PTA_CITY") -> void:
	career = {
		"manager_name": manager_name,
		"club_id": club_id,
		"season": 2027,
		"week": 1,
		"league_points": 0,
		"matches_played": 0,
		"wins": 0,
		"draws": 0,
		"losses": 0,
		"club_budget": 2500000,
		"squad": [],
		"transfers": [],
		"season_history": []
	}
	career_updated.emit()

func record_result(result: String, goals_for: int, goals_against: int) -> void:
	if career.is_empty():
		return
	career["matches_played"] += 1
	if goals_for > goals_against:
		career["wins"] += 1
		career["league_points"] += 3
	elif goals_for == goals_against:
		career["draws"] += 1
		career["league_points"] += 1
	else:
		career["losses"] += 1
	career_updated.emit()

func offer_transfer(player_id: String, from_team: String, to_team: String, fee: int, is_loan: bool = false) -> bool:
	if career.is_empty() or fee < 0:
		return false
	if not is_loan and fee > int(career.get("club_budget", 0)):
		return false
	if not is_loan:
		career["club_budget"] = int(career["club_budget"]) - fee
	var transfer := {
		"player_id": player_id,
		"from_team": from_team,
		"to_team": to_team,
		"fee": fee,
		"loan": is_loan,
		"season": career.get("season", 2027)
	}
	career["transfers"].append(transfer)
	transfer_completed.emit(player_id, from_team, to_team)
	career_updated.emit()
	return true

func advance_week() -> void:
	if career.is_empty():
		return
	career["week"] = int(career.get("week", 1)) + 1
	if int(career["week"]) > 38:
		_finish_season()
	career_updated.emit()

func _finish_season() -> void:
	career["season_history"].append({
		"season": career["season"],
		"points": career["league_points"],
		"played": career["matches_played"],
		"wins": career["wins"],
		"draws": career["draws"],
		"losses": career["losses"]
	})
	career["season"] = int(career["season"]) + 1
	career["week"] = 1
	career["league_points"] = 0
	career["matches_played"] = 0
	career["wins"] = 0
	career["draws"] = 0
	career["losses"] = 0
