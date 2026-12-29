# Matchday Controller

`scripts/matchday_controller.gd` is the orchestration layer for the first match-scene integration.

## Scene setup
Create these nodes in the match scene:
- A `MatchSquadSpawner` node using `scripts/match_squad_spawner.gd`.
- A `MatchManager` node using `scripts/match_manager.gd`.
- A `BallController` node using `scripts/ball_controller.gd`.
- Two `Area3D` goal sensors using `scripts/goal_detector.gd`, one in each goal.
- Three `Label` nodes for clock, score and match status.
- A `MatchdayController` node using `scripts/matchday_controller.gd`.

Assign the exported NodePaths in the Inspector. Set each goal sensor's `defending_team_id` to the team defending that goal. Set the ball's group to `football`. Assign the ball NodePath on the squad spawner and BallController.

## Runtime behaviour
- On scene ready, the controller spawns both starting elevens.
- Score and clock labels are updated from MatchManager signals.
- A goal sensor awards a goal to the opposing team when the ball enters.
- The match can be started, paused and reset through the controller methods.
- The clock starts paused unless `auto_start` is enabled.

## Not yet complete
This controller does not create the pitch, ball, goal collision shapes, HUD layout or camera. It also does not implement kick/pass input, throw-ins, corners, fouls, offside, goalkeeper logic, substitutions, replays or full-time match flow beyond the clock and score. The script is committed but has not yet been parsed or run in Godot. Verify all NodePaths and test both goal sensors in the editor before treating the match as playable.
